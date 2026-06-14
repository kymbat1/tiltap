import os
import sqlite3
import random
import uuid
import bcrypt
import smtplib
import json
import httpx
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from typing import Optional, List
from fastapi import FastAPI, HTTPException, status, BackgroundTasks, UploadFile, File, Form, Depends, Header
from fastapi.responses import FileResponse
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, EmailStr
from dotenv import load_dotenv

# Import voice services
from voice_service import generate_tts, transcribe_audio, calculate_pronunciation_similarity

load_dotenv()

from fastapi import Request

OPENAI_API_KEY = os.getenv("OPENAI_API_KEY")
ADMIN_PASSWORD = os.getenv("ADMIN_PASSWORD", "admin123")

async def verify_admin(request: Request):
    pwd = request.headers.get("X-Admin-Password")
    if not pwd or pwd != ADMIN_PASSWORD:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid admin password")

app = FastAPI(title="Tilio Auth Backend", version="1.0.0")

# Enable CORS for Flutter calls (web, mobile, desktop)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Setup static files directory
STATIC_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "static")
AUDIO_DIR = os.path.join(STATIC_DIR, "audio")
os.makedirs(AUDIO_DIR, exist_ok=True)

app.mount("/static", StaticFiles(directory=STATIC_DIR), name="static")

ASSETS_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")
if os.path.exists(ASSETS_DIR):
    app.mount("/assets", StaticFiles(directory=ASSETS_DIR), name="assets")


SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_KEY = os.getenv("SUPABASE_KEY")

SMTP_SERVER = "smtp.gmail.com"
SMTP_PORT = 587
SMTP_USERNAME = os.getenv("SMTP_USERNAME")
SMTP_PASSWORD = os.getenv("SMTP_PASSWORD")

use_supabase = bool(SUPABASE_URL and SUPABASE_KEY)
supabase_client = None

if use_supabase:
    try:
        from supabase import create_client
        supabase_client = create_client(SUPABASE_URL, SUPABASE_KEY)
        print("DATABASE: Connected to Supabase!")
    except Exception as e:
        print(f"DATABASE: Failed to connect to Supabase: {e}. Falling back to SQLite.")
        use_supabase = False

DB_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "users_local.db")

# Always ensure SQLite database and fallback/backup tables exist
def init_sqlite_db():
    print(f"DATABASE: Initializing local SQLite database schema at {DB_PATH}")
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    
    # Drop static tables to re-seed curriculum on every startup
    cursor.execute("DROP TABLE IF EXISTS lesson_questions")
    cursor.execute("DROP TABLE IF EXISTS lesson_contents")
    cursor.execute("DROP TABLE IF EXISTS lessons")
    
    # Existing users table
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS users (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            age INTEGER NOT NULL,
            email TEXT UNIQUE NOT NULL,
            password_hash TEXT NOT NULL,
            is_verified BOOLEAN DEFAULT FALSE,
            verification_code TEXT,
            avatar_url TEXT DEFAULT 'assets/mascot_waving.png',
            xp INTEGER DEFAULT 0,
            streak INTEGER DEFAULT 0,
            last_active_date TEXT,
            completed_sections INTEGER DEFAULT 0,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    """)
    
    # 2. Lessons table (new)
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS lessons (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            description TEXT,
            level TEXT NOT NULL,
            category TEXT UNIQUE NOT NULL,
            icon_name TEXT,
            position INTEGER NOT NULL
        )
    """)
    
    # Schema migration for older local databases
    cursor.execute("PRAGMA table_info(lessons)")
    lesson_columns = [row[1] for row in cursor.fetchall()]
    if "category" not in lesson_columns:
        cursor.execute("ALTER TABLE lessons ADD COLUMN category TEXT DEFAULT ''")
    if "icon_name" not in lesson_columns:
        cursor.execute("ALTER TABLE lessons ADD COLUMN icon_name TEXT")
    if "position" not in lesson_columns:
        cursor.execute("ALTER TABLE lessons ADD COLUMN position INTEGER DEFAULT 0")
    
    # 3. Lesson Contents table (new)
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS lesson_contents (
            lesson_id TEXT PRIMARY KEY,
            theory_html TEXT NOT NULL,
            video_url TEXT,
            audio_url TEXT,
            FOREIGN KEY(lesson_id) REFERENCES lessons(id)
        )
    """)
    
    # 4. Lesson Questions table (new)
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS lesson_questions (
            id TEXT PRIMARY KEY,
            lesson_id TEXT NOT NULL,
            step_number INTEGER NOT NULL,
            type TEXT NOT NULL,
            question_text TEXT NOT NULL,
            options TEXT,
            correct_answer TEXT,
            expected_text TEXT,
            audio_prompt_url TEXT,
            FOREIGN KEY(lesson_id) REFERENCES lessons(id)
        )
    """)
    cursor.execute("PRAGMA table_info(lesson_questions)")
    question_columns = [row[1] for row in cursor.fetchall()]
    if "options" not in question_columns:
        cursor.execute("ALTER TABLE lesson_questions ADD COLUMN options TEXT")
    if "correct_answer" not in question_columns:
        cursor.execute("ALTER TABLE lesson_questions ADD COLUMN correct_answer TEXT")
    if "expected_text" not in question_columns:
        cursor.execute("ALTER TABLE lesson_questions ADD COLUMN expected_text TEXT")
    if "audio_prompt_url" not in question_columns:
        cursor.execute("ALTER TABLE lesson_questions ADD COLUMN audio_prompt_url TEXT")
    
    # 5. User Progress table (new)
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS user_progress (
            id TEXT PRIMARY KEY,
            user_email TEXT NOT NULL,
            lesson_id TEXT NOT NULL,
            completed BOOLEAN DEFAULT FALSE,
            completed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY(lesson_id) REFERENCES lessons(id)
        )
    """)
    
    # Existing user_activity & user_achievements
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS user_activity (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_email TEXT NOT NULL,
            activity_date TEXT NOT NULL,
            UNIQUE(user_email, activity_date)
        )
    """)
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS user_achievements (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_email TEXT NOT NULL,
            achievement_key TEXT NOT NULL,
            progress REAL DEFAULT 0.0,
            UNIQUE(user_email, achievement_key)
        )
    """)
    
    # Add columns for activity & achievements (fallback migration helper)
    for col, col_type in [
        ("avatar_url", "TEXT DEFAULT 'assets/mascot_waving.png'"),
        ("xp", "INTEGER DEFAULT 0"),
        ("streak", "INTEGER DEFAULT 0"),
        ("last_active_date", "TEXT"),
        ("completed_sections", "INTEGER DEFAULT 0")
    ]:
        try:
            cursor.execute(f"ALTER TABLE users ADD COLUMN {col} {col_type}")
        except sqlite3.OperationalError:
            pass
            
    conn.commit()
    
    # Let's seed data if empty
    cursor.execute("SELECT COUNT(*) FROM lessons")
    if cursor.fetchone()[0] == 0:
        print("DATABASE: Seeding Kazakh language curriculum (A1, A2, B1)...")
        # Seeding data
        lessons_data = [
            # A1
            ("a1_1", "Приветствия и вежливость", "Формы вежливости и базовые фразы", "A1", "Cafe", "waving_hand_rounded", 1),
            ("a1_2", "Моя семья", "Рассказать о себе и близких", "A1", "Friends", "face_retouching_natural_rounded", 2),
            ("a1_3", "Числа и цвета", "Счет от 1 до 10 и основные цвета", "A1", "Numbers", "pin_rounded", 3),
            ("a1_4", "Еда и напитки", "Казахские национальные блюда и повседневная еда", "A1", "Food", "restaurant_rounded", 4),
            ("a1_5", "Погода и дни", "Описание погоды и планирование дней", "A1", "Daily", "cloud_rounded", 5),
            ("a1_6", "Финальный тест A1", "Закрепление уровня A1", "A1", "QuizA1", "emoji_events_rounded", 6),
            # A2
            ("a2_1", "Жол жүру (Транспорт)", "Поездки по городу и такси", "A2", "Taxi", "local_taxi_rounded", 1),
            ("a2_2", "Университет", "Учеба и новые друзья", "A2", "University", "school_rounded", 2),
            ("a2_3", "Тест A2", "Закрепление уровня A2", "A2", "QuizA2", "emoji_events_rounded", 3),
            # B1
            ("b1_1", "Саяхат (Путешествие)", "Путешествия по горам и степям", "B1", "Travel", "landscape_rounded", 1),
            ("b1_2", "Жаргон (Сленг)", "Молодежный сленг и разговорный язык", "B1", "Slang", "bolt_rounded", 2),
            ("b1_3", "Финал B1", "Супер Тест уровня B1", "B1", "QuizB1", "military_tech_rounded", 3),
            
            # B2
            ("b2_1", "Бизнес", "Деловое общение", "B2", "Business", "business_center_rounded", 1),
            ("b2_2", "Технологии", "IT и Инновации", "B2", "Tech", "computer_rounded", 2),
            ("b2_3", "Финал B2", "Супер Тест уровня B2", "B2", "QuizB2", "stars_rounded", 3),
        ]
        cursor.executemany("INSERT INTO lessons VALUES (?, ?, ?, ?, ?, ?, ?)", lessons_data)
        
        # Lesson Contents (Theory)
        contents_data = [
            # A1
            ("a1_1", "<h2>Приветствия и Вежливость в казахском языке</h2><p>Казахский этикет уделяет особое внимание вежливости. Обращение зависит от возраста и близости собеседника:</p><ul><li><b>Сәлем</b> — Привет (для друзей и ровесников)</li><li><b>Сәлеметсіз бе</b> — Здравствуйте (вежливая официальная форма)</li><li><b>Рахмет</b> — Спасибо</li><li><b>Сау болыңыз</b> — До свидания</li></ul><p>Суффикс <b>-сіз</b> указывает на уважительное отношение.</p>", "https://www.youtube.com/watch?v=Tuk3MkZ-890", "/static/audio/a1_1_theory.mp3"),
            ("a1_2", "<h2>Менің отбасым (Моя семья)</h2><p>Чтобы рассказать о семье, мы используем притяжательные окончания:</p><ul><li><b>Әке</b> (Отец) -> <b>Менің әкем</b> (Мой отец)</li><li><b>Ана</b> (Мать) -> <b>Менің анам</b> (Моя мама)</li><li><b>Аға</b> (Старший брат) -> <b>Сенің ағаң</b> (Твой брат)</li><li><b>Қарындас</b> (Сестра для мужчины) / <b>Әпке</b> (Старшая сестра)</li></ul>", "https://www.youtube.com/watch?v=CEed8MCZZ1M", "/static/audio/a1_2_theory.mp3"),
            ("a1_3", "<h2>Сандар мен Түстер (Числа и цвета)</h2><p>Давайте научимся считать до пяти и узнаем основные цвета на казахском языке:</p><ul><li><b>Бір</b> — 1, <b>Екі</b> — 2, <b>Үш</b> — 3, <b>Төрт</b> — 4, <b>Бес</b> — 5</li><li><b>Қызыл</b> — Красный (например, <i>қызыл алма</i> — красное яблоко)</li><li><b>Көк</b> — Синий / Голубой</li><li><b>Ақ</b> — Белый, <b>Қара</b> — Черный</li></ul>", "https://www.youtube.com/watch?v=5Mf9iamhfoQ", "/static/audio/a1_3_theory.mp3"),
            ("a1_4", "<h2>Тағамдар мен Сусындар (Еда и напитки)</h2><p>Казахская кухня богата мясными и молочными блюдами. Вот ключевые слова:</p><ul><li><b>Нан</b> — Хлеб</li><li><b>Ет</b> — Мясо (также часто означает Бешбармак)</li><li><b>Су</b> — Вода, <b>Шай</b> — Чай</li><li><b>Бауырсақ</b> — Традиционный жареный хлеб</li></ul>", "https://www.youtube.com/watch?v=rkvUpJgMhZY", "/static/audio/a1_4_theory.mp3"),
            ("a1_5", "<h2>Ауа райы (Погода и дни недели)</h2><p>Давайте научимся описывать погоду и планировать свой день:</p><ul><li><b>Күн ыстық</b> — Погода жаркая / Жаркий день</li><li><b>Жаңбыр жауып тұр</b> — Идет дождь</li><li><b>Қар</b> — Снег, <b>Жел</b> — Ветер</li><li><b>Дүйсенбі</b> — Понедельник (первый день недели)</li></ul>", "https://www.youtube.com/watch?v=PHSU6qAJEaU", "/static/audio/a1_5_theory.mp3"),
            ("a1_6", "<h2>Финальный тест уровня А1</h2><p>Этот тест поможет закрепить знания по всем темам уровня A1: приветствия, семья, числа, еда и погода. Желаем удачи!</p>", "https://www.youtube.com/watch?v=Tuk3MkZ-890", None),
            
            # A2
            ("a2_1", "<h2>Жол жүру (Транспорт и такси)</h2><p>Основные выражения для поездки в городе:</p><ul><li><b>Қайда барасыз?</b> — Куда вы едете?</li><li><b>Оңға бұрылыңыз</b> — Поверните направо</li><li><b>Солға бұрылыңыз</b> — Поверните налево</li><li><b>Осында тоқтаңызшы</b> — Остановитесь здесь, пожалуйста</li></ul>", "https://www.youtube.com/watch?v=KRDMUKISO0A", "/static/audio/a2_1_theory.mp3"),
            ("a2_2", "<h2>Университет және оқу</h2><p>Лексика про учебу:</p><ul><li><b>Университет</b> — Университет</li><li><b>Студент</b> — Студент</li><li><b>Сабақ</b> — Урок / Лекция</li><li><b>Кітапхана</b> — Библиотека</li></ul>", "https://www.youtube.com/watch?v=h5LWDEJopUA", "/static/audio/a2_2_theory.mp3"),
            ("a2_3", "<h2>Тест A2</h2><p>Закрепление тем: транспорт, такси, учеба.</p>", "https://www.youtube.com/watch?v=KRDMUKISO0A", None),
            
            # B1
            ("b1_1", "<h2>Саяхат (Путешествия)</h2><p>Казахстан славится своей природой. Разберем ключевые слова:</p><ul><li><b>Саяхат</b> — Путешествие</li><li><b>Тау</b> — Гора (Медеу, Алатау)</li><li><b>Шатқал</b> — Каньон (Шарын)</li><li><b>Көл</b> — Озеро (Көлсай, Қайыңды)</li></ul>", "https://www.youtube.com/watch?v=hQ0ydLzmOoU", "/static/audio/b1_1_theory.mp3"),
            ("b1_2", "<h2>Заманауи сленг пен разговорный язык</h2><p>Популярные молодежные слова:</p><ul><li><b>Күшті / Керемет</b> — Круто / Превосходно</li><li><b>Жынды</b> — Сумасшедший (в хорошем смысле: очень крутой!)</li><li><b>Базар жоқ</b> — Без базара / Полностью согласен</li><li><b>Қалай кетті?</b> — Как дела? / Как поживаешь?</li></ul>", "https://www.youtube.com/watch?v=5QRWkfhREc8", "/static/audio/b1_2_theory.mp3"),
            ("b1_3", "<h2>Финал B1</h2><p>Супер тест для проверки разговорных навыков, культурного контекста и сленга.</p>", "https://www.youtube.com/watch?v=hQ0ydLzmOoU", None),
            
            # B2
            ("b2_1", "<h2>Бизнес және кәсіп (Бизнес и профессия)</h2><p>Официально-деловой казахский:</p><ul><li><b>Келісімшарт</b> — Договор</li><li><b>Жоба</b> — Проект</li><li><b>Кәсіпкер</b> — Предприниматель</li><li><b>Жиналыс</b> — Собрание</li></ul>", "https://www.youtube.com/watch?v=5QRWkfhREc8", None),
            ("b2_2", "<h2>Технологиялар (Технологии)</h2><p>IT-термины на казахском:</p><ul><li><b>Ғаламтор</b> — Интернет</li><li><b>Бағдарлама</b> — Программа</li><li><b>Қосымша</b> — Приложение</li><li><b>Жасанды интеллект</b> — Искусственный интеллект</li></ul>", "https://www.youtube.com/watch?v=h5LWDEJopUA", None),
            ("b2_3", "<h2>Финал B2</h2><p>Высший уровень. Проверка деловой лексики и IT-терминов.</p>", "https://www.youtube.com/watch?v=5QRWkfhREc8", None),
        ]
        cursor.executemany("INSERT INTO lesson_contents VALUES (?, ?, ?, ?)", contents_data)
        
        # Lesson Questions (Steps)
        questions_data = [
            # A1_1 Steps (Приветствие)
            ("q_a1_1_1", "a1_1", 0, "explanation", "Тема: Приветствие и Вежливость в казахском языке.", None, None, None, None),
            ("q_a1_1_2", "a1_1", 1, "video", "Видео-урок: Приветствия в Казахском", None, None, None, None),
            ("q_a1_1_3", "a1_1", 2, "audio", "Прослушайте правильное произношение: Сәлеметсіз бе (Здравствуйте)", None, None, "Сәлеметсіз бе", "/static/audio/a1_1_greeting_formal.mp3"),
            ("q_a1_1_4", "a1_1", 3, "mcq", "Выберите перевод для слова «Привет»", json.dumps(["Сәлем", "Рахмет", "Сау бол", "Қалайсың"]), "Сәлем", None, None),
            ("q_a1_1_5", "a1_1", 4, "listening", "Прослушайте и выберите правильный вариант", json.dumps(["Сәлем", "Сәлеметсіз бе", "Қайырлы таң"]), "Сәлеметсіз бе", None, "/static/audio/a1_1_greeting_formal.mp3"),
            ("q_a1_1_6", "a1_1", 5, "matching", "Сопоставьте казахские и русские слова", json.dumps([{"kz": "Сәлем", "ru": "Привет"}, {"kz": "Рахмет", "ru": "Спасибо"}, {"kz": "Иә", "ru": "Да"}]), None, None, None),
            ("q_a1_1_7", "a1_1", 6, "speaking", "Произнесите слово «Рахмет» (Спасибо)", None, None, "Рахмет", "/static/audio/a1_1_thanks.mp3"),

            # A1_2 Steps (Моя семья)
            ("q_a1_2_1", "a1_2", 0, "explanation", "Тема: Менің отбасым (Моя семья). Узнаем, как называть родственников.", None, None, None, None),
            ("q_a1_2_2", "a1_2", 1, "audio", "Прослушайте членов семьи: Әке (Отец), Ана (Мать)", None, None, "Әке, Ана", "/static/audio/a1_2_family.mp3"),
            ("q_a1_2_3", "a1_2", 2, "mcq", "Как сказать «Моя мама» на казахском?", json.dumps(["Менің анам", "Менің әкем", "Сенің ағаң", "Сенің әпкең"]), "Менің анам", None, None),
            ("q_a1_2_4", "a1_2", 3, "matching", "Сопоставьте пары членов семьи", json.dumps([{"kz": "Әке", "ru": "Отец"}, {"kz": "Ана", "ru": "Мать"}, {"kz": "Аға", "ru": "Брат"}, {"kz": "Қарындас", "ru": "Сестра"}]), None, None, None),
            ("q_a1_2_5", "a1_2", 4, "speaking", "Произнесите слово «Әке» (Отец)", None, None, "Әке", "/static/audio/a1_2_father.mp3"),
            ("q_a1_2_6", "a1_2", 5, "mcq", "Как сказать «Твой брат»?", json.dumps(["Сенің ағаң", "Сенің әкең", "Менің ағам", "Оның ағасы"]), "Сенің ағаң", None, None),
            ("q_a1_2_7", "a1_2", 6, "speaking", "Произнесите «Ана» (Мать)", None, None, "Ана", "/static/audio/a1_2_mother.mp3"),

            # A1_3 Steps (Числа и цвета)
            ("q_a1_3_1", "a1_3", 0, "explanation", "Тема: Сандар мен Түстер (Числа и цвета). Разберем счет от 1 до 5 и цвета.", None, None, None, None),
            ("q_a1_3_2", "a1_3", 1, "audio", "Прослушайте счет: Бір (1), Екі (2), Үш (3)", None, None, "Бір, Екі, Үш", "/static/audio/a1_3_numbers.mp3"),
            ("q_a1_3_3", "a1_3", 2, "mcq", "Какое число означает «Үш»?", json.dumps(["1", "2", "3", "5"]), "3", None, None),
            ("q_a1_3_4", "a1_3", 3, "mcq", "Как сказать «Красное яблоко»? (Яблоко = Алма)", json.dumps(["Қызыл алма", "Көк алма", "Ақ алма", "Қара алма"]), "Қызыл алма", None, None),
            ("q_a1_3_5", "a1_3", 4, "matching", "Сопоставьте числа", json.dumps([{"kz": "Бір", "ru": "Один"}, {"kz": "Екі", "ru": "Два"}, {"kz": "Үш", "ru": "Три"}]), None, None, None),
            ("q_a1_3_6", "a1_3", 5, "speaking", "Произнесите слово «Қызыл» (Красный)", None, None, "Қызыл", "/static/audio/a1_3_red.mp3"),
            ("q_a1_3_7", "a1_3", 6, "mcq", "Какой цвет означает «Көк»?", json.dumps(["Синий", "Белый", "Желтый", "Красный"]), "Синий", None, None),

            # A1_4 Steps (Еда и напитки)
            ("q_a1_4_1", "a1_4", 0, "explanation", "Тема: Тағамдар мен Сусындар (Еда и напитки). Познакомимся с национальной кухней.", None, None, None, None),
            ("q_a1_4_2", "a1_4", 1, "audio", "Прослушайте название популярного казахского блюда: Бауырсақ", None, None, "Бауырсақ", "/static/audio/a1_4_baursak.mp3"),
            ("q_a1_4_3", "a1_4", 2, "mcq", "Что такое «Нан» в казахском языке?", json.dumps(["Хлеб", "Вода", "Мясо", "Чай"]), "Хлеб", None, None),
            ("q_a1_4_4", "a1_4", 3, "listening", "Прослушайте и выберите слово", json.dumps(["Бешбармақ", "Бауырсақ", "Қымыз"]), "Бауырсақ", None, "/static/audio/a1_4_baursak.mp3"),
            ("q_a1_4_5", "a1_4", 4, "matching", "Сопоставьте блюда и переводы", json.dumps([{"kz": "Нан", "ru": "Хлеб"}, {"kz": "Ет", "ru": "Мясо"}, {"kz": "Су", "ru": "Вода"}]), None, None, None),
            ("q_a1_4_6", "a1_4", 5, "speaking", "Произнесите слово «Су» (Вода)", None, None, "Су", "/static/audio/a1_4_water.mp3"),
            ("q_a1_4_7", "a1_4", 6, "mcq", "Что означает слово «Шай»?", json.dumps(["Чай", "Кофе", "Молоко", "Сок"]), "Чай", None, None),

            # A1_5 Steps (Погода и дни)
            ("q_a1_5_1", "a1_5", 0, "explanation", "Тема: Ауа райы және Күндер (Погода и дни недели). Будем описывать погоду.", None, None, None, None),
            ("q_a1_5_2", "a1_5", 1, "audio", "Прослушайте фразу: Күн ыстық (Погода жаркая)", None, None, "Күн ыстық", "/static/audio/a1_5_hot.mp3"),
            ("q_a1_5_3", "a1_5", 2, "mcq", "Как переводится «Күн» в контексте погоды?", json.dumps(["Солнце / День", "Луна", "Дождь", "Ветер"]), "Солнце / День", None, None),
            ("q_a1_5_4", "a1_5", 3, "mcq", "Какой сегодня день? Как переводится «Дүйсенбі»?", json.dumps(["Понедельник", "Вторник", "Среда", "Пятница"]), "Понедельник", None, None),
            ("q_a1_5_5", "a1_5", 4, "matching", "Сопоставьте погодные явления", json.dumps([{"kz": "Жаңбыр", "ru": "Дождь"}, {"kz": "Қар", "ru": "Снег"}, {"kz": "Жел", "ru": "Ветер"}]), None, None, None),
            ("q_a1_5_6", "a1_5", 5, "speaking", "Произнесите слово «Жаңбыр» (Дождь)", None, None, "Жаңбыр", "/static/audio/a1_5_rain.mp3"),
            ("q_a1_5_7", "a1_5", 6, "mcq", "Как переводится слово «Қар»?", json.dumps(["Снег", "Лед", "Туман", "Солнце"]), "Снег", None, None),

            # A1_6 Steps (Финальный тест A1)
            ("q_a1_6_1", "a1_6", 0, "explanation", "Тест уровня A1: Проверка знаний по всем пройденным темам от приветствий до погоды!", None, None, None, None),
            ("q_a1_6_2", "a1_6", 1, "mcq", "Как переводится фраза «Рахмет, сау болыңыз!»?", json.dumps(["Спасибо, до свидания!", "Привет, как дела?", "Пожалуйста, входите", "Доброе утро!"]), "Спасибо, до свидания!", None, None),
            ("q_a1_6_3", "a1_6", 2, "mcq", "Переведите фразу «Моя семья»", json.dumps(["Менің отбасым", "Сенің отбасың", "Оның отбасы", "Біздің отбасы"]), "Менің отбасым", None, None),
            ("q_a1_6_4", "a1_6", 3, "mcq", "Выберите верный перевод для словосочетания «Красное яблоко»", json.dumps(["Қызыл алма", "Көк алма", "Жасыл алма", "Сары алма"]), "Қызыл алма", None, None),
            ("q_a1_6_5", "a1_6", 4, "mcq", "Что означает «Нан»?", json.dumps(["Хлеб", "Мясо", "Молоко", "Масло"]), "Хлеб", None, None),
            ("q_a1_6_6", "a1_6", 5, "mcq", "Как переводится слово «Жаңбыр»?", json.dumps(["Дождь", "Снег", "Солнце", "Туман"]), "Дождь", None, None),
            ("q_a1_6_7", "a1_6", 6, "mcq", "Выберите правильный перевод для «Бір»", json.dumps(["Один", "Два", "Три", "Четыре"]), "Один", None, None),

            # A2_1 Steps (Транспорт и ориентирование)
            ("q_a2_1_1", "a2_1", 0, "explanation", "Тема: Жол жүру мен көлік (Транспорт и такси)", None, None, None, None),
            ("q_a2_1_2", "a2_1", 1, "video", "Видео-урок: Как ориентироваться в городе на казахском", None, None, None, None),
            ("q_a2_1_3", "a2_1", 2, "audio", "Прослушайте указания направления", None, None, "Оңға бұрылыңыз. Солға бұрылыңыз. Осында тоқтаңызшы.", "/static/audio/a2_1_directions.mp3"),
            ("q_a2_1_4", "a2_1", 3, "mcq", "Как сказать таксисту «Поверните направо»?", json.dumps(["Солға бұрылыңыз", "Оңға бұрылыңыз", "Тоқтаңыз", "Тіке жүріңіз"]), "Оңға бұрылыңыз", None, None),
            ("q_a2_1_5", "a2_1", 4, "matching", "Сопоставьте направления", json.dumps([{"kz": "Оңға", "ru": "Направо"}, {"kz": "Солға", "ru": "Налево"}, {"kz": "Тоқтаңыз", "ru": "Остановитесь"}]), None, None, None),
            ("q_a2_1_6", "a2_1", 5, "speaking", "Произнесите вежливо «Осында тоқтаңызшы» (Остановитесь здесь, пожалуйста)", None, None, "Осында тоқтаңызшы", "/static/audio/a2_1_stop.mp3"),
            ("q_a2_1_7", "a2_1", 6, "mcq", "Как переводится «Тіке жүріңіз»?", json.dumps(["Езжайте прямо", "Поверните назад", "Остановитесь", "Поверните направо"]), "Езжайте прямо", None, None),

            # B1_1 Steps (Путешествие)
            ("q_b1_1_1", "b1_1", 0, "explanation", "Тема: Саяхат (Путешествие по Казахстану)", None, None, None, None),
            ("q_b1_1_2", "b1_1", 1, "audio", "Слушайте про красоты Чарына", None, None, "Шарын шатқалы өте әдемі.", "/static/audio/b1_1_charyn.mp3"),
            ("q_b1_1_3", "b1_1", 2, "mcq", "Как переводится слово «Тау»?", json.dumps(["Озеро", "Река", "Гора", "Лес"]), "Гора", None, None),
            ("q_b1_1_4", "b1_1", 3, "speaking", "Произнесите слово «Саяхат» (Путешествие)", None, None, "Саяхат", "/static/audio/b1_1_travel.mp3"),
            ("q_b1_1_5", "b1_1", 4, "mcq", "Какое озеро самое знаменитое в Казахстане?", json.dumps(["Көлсай", "Байкал", "Виктория", "Мичиган"]), "Көлсай", None, None),
            ("q_b1_1_6", "b1_1", 5, "speaking", "Произнесите «Көл» (Озеро)", None, None, "Көл", "/static/audio/b1_1_lake.mp3"),
            ("q_b1_1_7", "b1_1", 6, "matching", "Сопоставьте природные объекты", json.dumps([{"kz": "Тау", "ru": "Гора"}, {"kz": "Шатқал", "ru": "Каньон"}, {"kz": "Көл", "ru": "Озеро"}]), None, None, None),

            # A2_2 Steps (Университет и учеба)
            ("q_a2_2_1", "a2_2", 0, "explanation", "Тема: Университет және оқу (Университет и учеба)", None, None, None, None),
            ("q_a2_2_2", "a2_2", 1, "video", "Видео-урок: Учеба в Казахстане", None, None, None, None),
            ("q_a2_2_3", "a2_2", 2, "mcq", "Как переводится «Кітапхана»?", json.dumps(["Библиотека", "Университет", "Студент", "Общежитие"]), "Библиотека", None, None),
            ("q_a2_2_4", "a2_2", 3, "matching", "Сопоставьте термины", json.dumps([{"kz": "Сабақ", "ru": "Урок"}, {"kz": "Мұғалім", "ru": "Учитель"}, {"kz": "Студент", "ru": "Студент"}]), None, None, None),
            ("q_a2_2_5", "a2_2", 4, "speaking", "Произнесите «Кітапхана»", None, None, "Кітапхана", "/static/audio/a2_2_library.mp3"),
            ("q_a2_2_6", "a2_2", 5, "mcq", "Как переводится «Урок начался»?", json.dumps(["Сабақ басталды", "Университет жабық", "Мен студентпін", "Сабақ аяқталды"]), "Сабақ басталды", None, None),
            ("q_a2_2_7", "a2_2", 6, "speaking", "Произнесите слово «Сабақ»", None, None, "Сабақ", "/static/audio/a2_2_lesson.mp3"),

            # A2_3 Steps (Тест A2)
            ("q_a2_3_1", "a2_3", 0, "explanation", "Тест уровня A2: Транспорт и Учеба.", None, None, None, None),
            ("q_a2_3_2", "a2_3", 1, "mcq", "Как сказать «Остановитесь здесь»?", json.dumps(["Осында тоқтаңызшы", "Оңға бұрылыңыз", "Тіке жүріңіз", "Сабақ басталды"]), "Осында тоқтаңызшы", None, None),
            ("q_a2_3_3", "a2_3", 2, "mcq", "Где студенты читают книги?", json.dumps(["Кітапханада", "Университетте", "Тауда", "Көшеде"]), "Кітапханада", None, None),
            ("q_a2_3_4", "a2_3", 3, "mcq", "Как сказать «Урок начался»?", json.dumps(["Сабақ басталды", "Мен студентпін", "Кітап оқы", "Үйге бар"]), "Сабақ басталды", None, None),
            ("q_a2_3_5", "a2_3", 4, "matching", "Повторение слов A2", json.dumps([{"kz": "Университет", "ru": "Университет"}, {"kz": "Кітапхана", "ru": "Библиотека"}, {"kz": "Солға", "ru": "Налево"}]), None, None, None),
            ("q_a2_3_6", "a2_3", 5, "mcq", "Выберите правильный перевод для «Мұғалім»", json.dumps(["Учитель", "Студент", "Врач", "Полицейский"]), "Учитель", None, None),
            ("q_a2_3_7", "a2_3", 6, "speaking", "Произнесите фразу «Оңға бұрылыңыз» (Поверните направо)", None, None, "Оңға бұрылыңыз", "/static/audio/a2_3_turn_right.mp3"),

            # B1_2 Steps (Сленг)
            ("q_b1_2_1", "b1_2", 0, "explanation", "Тема: Сленг (Жаргон)", None, None, None, None),
            ("q_b1_2_2", "b1_2", 1, "video", "Видео-урок: Казахский молодежный сленг", None, None, None, None),
            ("q_b1_2_3", "b1_2", 2, "mcq", "Что означает слово «Жынды» в молодежном сленге?", json.dumps(["Сумасшедше круто", "Очень плохо", "Жарко", "Скучно"]), "Сумасшедше круто", None, None),
            ("q_b1_2_4", "b1_2", 3, "speaking", "Произнесите «Базар жоқ» (Без базара / Согласен)", None, None, "Базар жоқ", "/static/audio/b1_2_bazaryoq.mp3"),
            ("q_b1_2_5", "b1_2", 4, "mcq", "Что значит «Керемет»?", json.dumps(["Превосходно / Круто", "Ужасно", "Скучно", "Нормально"]), "Превосходно / Круто", None, None),
            ("q_b1_2_6", "b1_2", 5, "matching", "Сопоставьте сленг с литературным переводом", json.dumps([{"kz": "Жынды", "ru": "Сумасшедше круто"}, {"kz": "Базар жоқ", "ru": "Без сомнений / Согласен"}, {"kz": "Қалай кетті?", "ru": "Как поживаешь?"}]), None, None, None),
            ("q_b1_2_7", "b1_2", 6, "speaking", "Спросите друга: «Қалай кетті?»", None, None, "Қалай кетті", "/static/audio/b1_2_how_are_you.mp3"),

            # B1_3 Steps (Финал B1)
            ("q_b1_3_1", "b1_3", 0, "explanation", "Финальный тест уровня B1: Путешествия и Сленг", None, None, None, None),
            ("q_b1_3_2", "b1_3", 1, "mcq", "Вы увидели красивое место. Как отреагировать?", json.dumps(["Керемет!", "Жаман", "Тоқтаңыз", "Рахмет"]), "Керемет!", None, None),
            ("q_b1_3_3", "b1_3", 2, "mcq", "Как называется знаменитый каньон?", json.dumps(["Шарын", "Медеу", "Алатау", "Көлсай"]), "Шарын", None, None),
            ("q_b1_3_4", "b1_3", 3, "mcq", "Слово, означающее «Круто, без сомнений» в сленге:", json.dumps(["Базар жоқ", "Сау бол", "Сәлем", "Рахмет"]), "Базар жоқ", None, None),
            ("q_b1_3_5", "b1_3", 4, "mcq", "Где находится Медеу?", json.dumps(["В горах", "В пустыне", "В степи", "В лесу"]), "В горах", None, None),
            ("q_b1_3_6", "b1_3", 5, "matching", "Вспомните все слова", json.dumps([{"kz": "Саяхат", "ru": "Путешествие"}, {"kz": "Көл", "ru": "Озеро"}, {"kz": "Жынды", "ru": "Супер / Круто"}]), None, None, None),
            ("q_b1_3_7", "b1_3", 6, "speaking", "Скажите: «Қазақстан керемет!» (Казахстан прекрасен!)", None, None, "Қазақстан керемет", "/static/audio/b1_3_kz_great.mp3"),
            
            # B2_1 (Бизнес)
            ("q_b2_1_1", "b2_1", 0, "explanation", "Тема: Деловое общение и Бизнес.", None, None, None, None),
            ("q_b2_1_2", "b2_1", 1, "mcq", "Как сказать «Предприниматель»?", json.dumps(["Кәсіпкер", "Студент", "Жоба", "Бағдарлама"]), "Кәсіпкер", None, None),
            ("q_b2_1_3", "b2_1", 2, "mcq", "Что такое «Келісімшарт»?", json.dumps(["Договор", "Деньги", "Работа", "Офис"]), "Договор", None, None),
            ("q_b2_1_4", "b2_1", 3, "audio", "Прослушайте фразу: Жобаны дайындау керек (Нужно подготовить проект)", None, None, "Жобаны дайындау керек", "/static/audio/b2_1_project.mp3"),
            ("q_b2_1_5", "b2_1", 4, "matching", "Сопоставьте бизнес-термины", json.dumps([{"kz": "Кәсіпкер", "ru": "Предприниматель"}, {"kz": "Жоба", "ru": "Проект"}, {"kz": "Жиналыс", "ru": "Собрание"}]), None, None, None),
            ("q_b2_1_6", "b2_1", 5, "speaking", "Произнесите: «Келісімшартқа қол қою» (Подписать договор)", None, None, "Келісімшартқа қол қою", "/static/audio/b2_1_contract.mp3"),

            # B2_2 (Технологии)
            ("q_b2_2_1", "b2_2", 0, "explanation", "Тема: IT и Инновации.", None, None, None, None),
            ("q_b2_2_2", "b2_2", 1, "mcq", "Как сказать «Искусственный интеллект»?", json.dumps(["Жасанды интеллект", "Бағдарлама", "Ғаламтор", "Технология"]), "Жасанды интеллект", None, None),
            ("q_b2_2_3", "b2_2", 2, "mcq", "Что означает «Қосымша»?", json.dumps(["Приложение", "Интернет", "Компьютер", "Игра"]), "Приложение", None, None),
            ("q_b2_2_4", "b2_2", 3, "audio", "Прослушайте словосочетание: Ғаламтор желісі (Сеть интернет)", None, None, "Ғаламтор желісі", "/static/audio/b2_2_internet.mp3"),
            ("q_b2_2_5", "b2_2", 4, "matching", "Сопоставьте IT-термины", json.dumps([{"kz": "Бағдарлама", "ru": "Программа"}, {"kz": "Қосымша", "ru": "Приложение"}, {"kz": "Ғаламтор", "ru": "Интернет"}]), None, None, None),
            ("q_b2_2_6", "b2_2", 5, "speaking", "Произнесите термин: «Жасанды интеллект»", None, None, "Жасанды интеллект", "/static/audio/b2_2_ai.mp3"),

            # B2_3 (Финал B2)
            ("q_b2_3_1", "b2_3", 0, "explanation", "Тест уровня B2: Бизнес и IT.", None, None, None, None),
            ("q_b2_3_2", "b2_3", 1, "mcq", "Деловой договор - это:", json.dumps(["Келісімшарт", "Қосымша", "Жиналыс", "Жоба"]), "Келісімшарт", None, None),
            ("q_b2_3_3", "b2_3", 2, "mcq", "Интернет на казахском:", json.dumps(["Ғаламтор", "Жүйе", "Байланыс", "Жасанды интеллект"]), "Ғаламтор", None, None),
            ("q_b2_3_4", "b2_3", 3, "mcq", "Что означает слово «Жиналыс»?", json.dumps(["Собрание", "Предприниматель", "Договор", "Приложение"]), "Собрание", None, None),
            ("q_b2_3_5", "b2_3", 4, "matching", "Вспомните все слова", json.dumps([{"kz": "Жоба", "ru": "Проект"}, {"kz": "Бағдарлама", "ru": "Программа"}, {"kz": "Кәсіпкер", "ru": "Предприниматель"}]), None, None, None),
            ("q_b2_3_6", "b2_3", 5, "speaking", "Скажите: «Кәсіпкер жобаны ұсынды» (Предприниматель предложил проект)", None, None, "Кәсіпкер жобаны ұсынды", "/static/audio/b2_3_project.mp3"),
        ]
        cursor.executemany("INSERT INTO lesson_questions VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)", questions_data)
        
    conn.commit()
    conn.close()

# Initialize DB structure
init_sqlite_db()

if use_supabase:
    print("DATABASE: Primary storage is Supabase. SQLite will act as local sync/backup.")
else:
    print("DATABASE: Primary storage is local SQLite (fallback mode).")

# Password utility functions
def hash_password(password: str) -> str:
    pwd_bytes = password.encode('utf-8')
    salt = bcrypt.gensalt()
    return bcrypt.hashpw(pwd_bytes, salt).decode('utf-8')

def verify_password(password: str, hashed_password: str) -> bool:
    pwd_bytes = password.encode('utf-8')
    hashed_bytes = hashed_password.encode('utf-8')
    return bcrypt.checkpw(pwd_bytes, hashed_bytes)

# Email dispatcher helper
def send_smtp_email(to_email: str, subject: str, code: str, is_reset: bool = False):
    if not SMTP_USERNAME or not SMTP_PASSWORD:
        print("EMAIL: SMTP_USERNAME or SMTP_PASSWORD not configured. Skipping real email dispatch.")
        return

    try:
        msg = MIMEMultipart()
        # Set From header. Google requires authenticated sender.
        msg['From'] = f"Tilio <{SMTP_USERNAME}>"
        msg['To'] = to_email
        msg['Subject'] = subject
        
        title_text = "Подтверждение почты" if not is_reset else "Сброс пароля"
        desc_text = (
            "Используйте следующий 4-значный код для подтверждения вашего аккаунта в приложении Tilio:"
            if not is_reset else
            "Мы получили запрос на восстановление пароля для вашего аккаунта Tilio. Введите этот 4-значный код в приложении:"
        )

        html = f"""
        <!DOCTYPE html>
        <html>
        <head>
            <meta charset="utf-8">
            <link href="https://fonts.googleapis.com/css2?family=Nunito:wght@700;900&family=Outfit:wght@800;900&display=swap" rel="stylesheet">
        </head>
        <body style="font-family: 'Nunito', 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; background-color: #F8FAFC; margin: 0; padding: 40px 20px; color: #1E293B;">
            <div style="max-width: 480px; margin: 0 auto; background-color: #FFFFFF; border: 1px solid #E2E8F0; border-top: 6px solid #5AA703; border-radius: 24px; padding: 40px 32px; text-align: center; box-shadow: 0 10px 15px -3px rgba(0, 0, 0, 0.05);">
                <!-- Styled brand text logo -->
                <div style="font-family: 'Outfit', 'Nunito', sans-serif; font-size: 34px; font-weight: 900; color: #5AA703; letter-spacing: -1.5px; margin-bottom: 24px; display: inline-block;">
                    Tilio
                </div>
                
                <h2 style="font-family: 'Outfit', 'Nunito', sans-serif; font-size: 22px; font-weight: 900; color: #0F172A; margin: 0 0 12px 0;">
                    {title_text}
                </h2>
                
                <p style="font-size: 15px; line-height: 1.6; color: #64748B; margin: 0 0 24px 0; font-weight: 600;">
                    {desc_text}
                </p>
                
                <div style="display: inline-block; background-color: #F0F9EB; border: 2px dashed #5AA703; border-radius: 16px; padding: 16px 40px; font-family: 'Outfit', 'Nunito', sans-serif; font-size: 38px; font-weight: 900; color: #5AA703; letter-spacing: 12px; margin: 12px 0 24px 0; text-indent: 12px;">
                    {code}
                </div>
                
                <p style="font-size: 13px; line-height: 1.5; color: #94A3B8; margin: 0; font-weight: 500;">
                    Если вы не отправляли этот запрос, просто проигнорируйте это письмо.
                </p>
                
                <hr style="border: 0; border-top: 1px solid #E2E8F0; margin: 32px 0 20px 0;">
                
                <p style="font-size: 12px; color: #94A3B8; margin: 0; font-weight: 600; letter-spacing: 0.5px;">
                    Команда Tilio © 2026
                </p>
            </div>
        </body>
        </html>
        """
        msg.attach(MIMEText(html, 'html', 'utf-8'))
        
        server = smtplib.SMTP(SMTP_SERVER, SMTP_PORT)
        server.starttls()
        server.login(SMTP_USERNAME, SMTP_PASSWORD)
        server.sendmail(SMTP_USERNAME, to_email, msg.as_string())
        server.quit()
        print(f"EMAIL: Successfully sent code {code} to {to_email}")
    except Exception as e:
        print(f"EMAIL ERROR: Failed to send email to {to_email}: {e}")

# Database helper functions
def get_sqlite_user_by_email(email: str):
    email = email.strip().lower()
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    cursor.execute("SELECT * FROM users WHERE email = ?", (email,))
    row = cursor.fetchone()
    conn.close()
    return dict(row) if row else None

def create_sqlite_user(id_str: str, name: str, age: int, email: str, password_hash: str, code: str):
    email = email.strip().lower()
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute(
        "INSERT INTO users (id, name, age, email, password_hash, is_verified, verification_code) VALUES (?, ?, ?, ?, ?, 0, ?)",
        (id_str, name, age, email, password_hash, code)
    )
    conn.commit()
    conn.close()

def delete_sqlite_user(email: str):
    email = email.strip().lower()
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute("DELETE FROM users WHERE email = ?", (email,))
    conn.commit()
    conn.close()

def update_sqlite_user_verification(email: str, is_verified: bool):
    email = email.strip().lower()
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute(
        "UPDATE users SET is_verified = ?, verification_code = NULL WHERE email = ?",
        (1 if is_verified else 0, email)
    )
    conn.commit()
    conn.close()

def update_sqlite_verification_code(email: str, code: str):
    email = email.strip().lower()
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute("UPDATE users SET verification_code = ? WHERE email = ?", (code, email))
    conn.commit()
    conn.close()

def update_sqlite_password(email: str, password_hash: str):
    email = email.strip().lower()
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute(
        "UPDATE users SET password_hash = ?, verification_code = NULL WHERE email = ?",
        (password_hash, email)
    )
    conn.commit()
    conn.close()

def get_user_by_email(email: str):
    email = email.strip().lower()
    if use_supabase:
        try:
            res = supabase_client.table("users").select("*").eq("email", email).execute()
            if res.data and len(res.data) > 0:
                return res.data[0]
        except Exception as e:
            print(f"Supabase get_user error, falling back to SQLite: {e}")
            return get_sqlite_user_by_email(email)
        return None
    else:
        return get_sqlite_user_by_email(email)

def create_user(id_str: str, name: str, age: int, email: str, password_hash: str, code: str):
    email = email.strip().lower()
    if use_supabase:
        data = {
            "id": id_str,
            "name": name,
            "age": age,
            "email": email,
            "password_hash": password_hash,
            "is_verified": False,
            "verification_code": code
        }
        try:
            res = supabase_client.table("users").insert(data).execute()
            return res.data
        except Exception as e:
            print(f"Supabase create_user error, falling back to SQLite: {e}")
            return create_sqlite_user(id_str, name, age, email, password_hash, code)
    else:
        return create_sqlite_user(id_str, name, age, email, password_hash, code)

def delete_user(email: str):
    email = email.strip().lower()
    if use_supabase:
        try:
            supabase_client.table("users").delete().eq("email", email).execute()
        except Exception as e:
            print(f"Supabase delete error, falling back to SQLite: {e}")
            delete_sqlite_user(email)
    else:
        delete_sqlite_user(email)

def update_user_verification(email: str, is_verified: bool):
    email = email.strip().lower()
    if use_supabase:
        try:
            supabase_client.table("users").update({"is_verified": is_verified, "verification_code": None}).eq("email", email).execute()
        except Exception as e:
            print(f"Supabase verification update error, falling back to SQLite: {e}")
            update_sqlite_user_verification(email, is_verified)
    else:
        update_sqlite_user_verification(email, is_verified)

def update_verification_code(email: str, code: str):
    email = email.strip().lower()
    if use_supabase:
        try:
            supabase_client.table("users").update({"verification_code": code}).eq("email", email).execute()
        except Exception as e:
            print(f"Supabase code update error, falling back to SQLite: {e}")
            update_sqlite_verification_code(email, code)
    else:
        update_sqlite_verification_code(email, code)

def update_user_password(email: str, password_hash: str):
    email = email.strip().lower()
    if use_supabase:
        try:
            supabase_client.table("users").update({"password_hash": password_hash, "verification_code": None}).eq("email", email).execute()
        except Exception as e:
            print(f"Supabase password update error, falling back to SQLite: {e}")
            update_sqlite_password(email, password_hash)
    else:
        update_sqlite_password(email, password_hash)

# Pydantic Schemas for Requests
class RegisterRequest(BaseModel):
    name: str
    age: int
    email: EmailStr
    password: str

class LoginRequest(BaseModel):
    email: EmailStr
    password: str

class VerifyRequest(BaseModel):
    email: EmailStr
    code: str

class ForgotPasswordRequest(BaseModel):
    email: EmailStr

class ResetPasswordRequest(BaseModel):
    email: EmailStr
    code: str
    new_password: str

class AiExplainRequest(BaseModel):
    question_text: str
    question_type: str
    expected_text: Optional[str] = ""
    selected_answer: Optional[str] = ""
    correct_answer: Optional[str] = ""

# API Endpoints
@app.get("/")
def read_root():
    return {
        "status": "online",
        "message": "Tilio Auth Backend is running!",
        "database": "Supabase" if use_supabase else "SQLite (Local Fallback)"
    }

@app.post("/api/auth/register")
def register(req: RegisterRequest, background_tasks: BackgroundTasks):
    # Check if user already exists
    existing = get_user_by_email(req.email)
    if existing:
        is_verified = existing.get("is_verified")
        if is_verified is True or is_verified == 1:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Пользователь с такой почтой уже зарегистрирован"
            )
        else:
            # Overwrite unverified user by deleting the stale record first
            print(f"REGISTER: Overwriting unverified existing user {req.email}")
            delete_user(req.email)
    
    # Hash password & generate 4 digit verification code
    pass_hash = hash_password(req.password)
    code = f"{random.randint(1000, 9999)}"
    
    # Create user
    user_id = str(uuid.uuid4())
    create_user(user_id, req.name, req.age, req.email, pass_hash, code)
    
    # Queue email dispatch in background task so API responds instantly
    background_tasks.add_task(
        send_smtp_email, 
        req.email, 
        "Код подтверждения регистрации Tilio 🦉", 
        code, 
        False
    )
    
    print(f"\n==============================================")
    print(f"VERIFICATION CODE FOR {req.email}: {code}")
    print(f"==============================================\n")
    
    return {
        "message": "Регистрация успешна. Код подтверждения отправлен на почту.",
        "email": req.email,
        "debug_code": code
    }

@app.post("/api/auth/verify")
def verify(req: VerifyRequest):
    user = get_user_by_email(req.email)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Пользователь не найден"
        )
    
    saved_code = user.get("verification_code")
    if not saved_code or saved_code != req.code.strip():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Неверный код подтверждения"
        )
    
    update_user_verification(req.email, True)
    return {
        "message": "Почта успешно подтверждена",
        "email": req.email
    }

@app.post("/api/auth/login")
def login(req: LoginRequest):
    user = get_user_by_email(req.email)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверный email или пароль"
        )
    
    # Check if verified
    is_verified = user.get("is_verified")
    if is_verified is False or is_verified == 0:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Пожалуйста, подтвердите вашу почту перед входом"
        )
    
    # Check password
    pwd_hash = user.get("password_hash")
    if not pwd_hash or not verify_password(req.password, pwd_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Неверный email или пароль"
        )
    
    return {
        "message": "Вход выполнен успешно",
        "user": {
            "id": user.get("id"),
            "name": user.get("name"),
            "age": user.get("age"),
            "email": user.get("email")
        }
    }

@app.post("/api/auth/forgot-password")
def forgot_password(req: ForgotPasswordRequest, background_tasks: BackgroundTasks):
    user = get_user_by_email(req.email)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Пользователь с такой почтой не найден"
        )
    
    # Generate new code
    code = f"{random.randint(1000, 9999)}"
    update_verification_code(req.email, code)
    
    # Queue email dispatch
    background_tasks.add_task(
        send_smtp_email, 
        req.email, 
        "Сброс пароля Tilio 🔑", 
        code, 
        True
    )
    
    print(f"\n==============================================")
    print(f"RESET CODE FOR {req.email}: {code}")
    print(f"==============================================\n")
    
    return {
        "message": "Инструкции по сбросу пароля отправлены на почту",
        "email": req.email,
        "debug_code": code
    }

@app.post("/api/auth/reset-password")
def reset_password(req: ResetPasswordRequest):
    user = get_user_by_email(req.email)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Пользователь не найден"
        )
    
    saved_code = user.get("verification_code")
    if not saved_code or saved_code != req.code.strip():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Неверный код сброса пароля"
        )
    
    # Hash new password
    pass_hash = hash_password(req.new_password)
    
    # Update password and clear verification code
    update_user_password(req.email, pass_hash)
        
    return {
        "message": "Пароль успешно изменен"
    }

# Profile Request Schemas
class UpdateProfileRequest(BaseModel):
    email: EmailStr
    name: str
    age: int
    avatar_url: str

class LogActivityRequest(BaseModel):
    email: EmailStr
    date: str

class AddXpRequest(BaseModel):
    email: EmailStr
    xp: int

# Database Profile Helpers
def get_sqlite_profile(email: str):
    email = email.strip().lower()
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    cursor.execute("SELECT name, age, email, avatar_url, xp, streak, completed_sections FROM users WHERE email = ?", (email,))
    user = cursor.fetchone()
    if not user:
        conn.close()
        return None
    user_dict = dict(user)
    
    # Get activity dates
    cursor.execute("SELECT activity_date FROM user_activity WHERE user_email = ?", (email,))
    activity_dates = [row['activity_date'] for row in cursor.fetchall()]
    
    # Get achievements
    cursor.execute("SELECT achievement_key, progress FROM user_achievements WHERE user_email = ?", (email,))
    ach_rows = cursor.fetchall()
    achievements = {row['achievement_key']: row['progress'] for row in ach_rows}
    
    conn.close()
    return {
        "user": user_dict,
        "activity_dates": activity_dates,
        "achievements": achievements
    }

def get_profile_data(email: str):
    email = email.strip().lower()
    if use_supabase:
        try:
            user_res = supabase_client.table("users").select("name, age, email, avatar_url, xp, streak, completed_sections").eq("email", email).execute()
            if not user_res.data or len(user_res.data) == 0:
                return get_sqlite_profile(email)
            user_dict = user_res.data[0]
            
            # Select activity
            try:
                activity_res = supabase_client.table("user_activity").select("activity_date").eq("user_email", email).execute()
                activity_dates = [row['activity_date'] for row in activity_res.data] if activity_res.data else []
            except Exception:
                activity_dates = []
                
            # Select achievements
            try:
                ach_res = supabase_client.table("user_achievements").select("achievement_key, progress").eq("user_email", email).execute()
                ach_dict = {row['achievement_key']: row['progress'] for row in ach_res.data} if ach_res.data else {}
            except Exception:
                ach_dict = {}
                
            return {
                "user": user_dict,
                "activity_dates": activity_dates,
                "achievements": ach_dict
            }
        except Exception as e:
            print(f"Supabase profile error: {e}. Falling back to SQLite.")
            return get_sqlite_profile(email)
    else:
        return get_sqlite_profile(email)

@app.get("/api/user/profile")
def get_profile(email: str):
    profile = get_profile_data(email)
    if not profile:
        raise HTTPException(status_code=404, detail="Профиль не найден")
    return profile

@app.post("/api/user/profile/update")
def update_profile(req: UpdateProfileRequest):
    email = req.email.strip().lower()
    if use_supabase:
        try:
            supabase_client.table("users").update({
                "name": req.name,
                "age": req.age,
                "avatar_url": req.avatar_url
            }).eq("email", email).execute()
        except Exception as e:
            print(f"Supabase update profile error: {e}")
            
    # Always update SQLite as local fallback
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute(
        "UPDATE users SET name = ?, age = ?, avatar_url = ? WHERE email = ?",
        (req.name, req.age, req.avatar_url, email)
    )
    conn.commit()
    conn.close()
    return {"message": "Профиль успешно обновлен"}

@app.post("/api/user/profile/activity")
def log_activity(req: LogActivityRequest):
    email = req.email.strip().lower()
    if use_supabase:
        try:
            supabase_client.table("user_activity").insert({
                "user_email": email,
                "activity_date": req.date
            }).execute()
        except Exception as e:
            print(f"Supabase log activity error: {e}")
            
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        cursor.execute(
            "INSERT OR IGNORE INTO user_activity (user_email, activity_date) VALUES (?, ?)",
            (email, req.date)
        )
        conn.commit()
    except Exception as e:
        print(f"SQLite log activity error: {e}")
    finally:
        conn.close()
    return {"message": "Активность зафиксирована"}

@app.post("/api/user/profile/add-xp")
def add_xp(req: AddXpRequest):
    email = req.email.strip().lower()
    profile = get_profile_data(email)
    if not profile:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
        
    current_xp = profile['user'].get('xp', 0) or 0
    current_streak = profile['user'].get('streak', 0) or 0
    completed_sections = profile['user'].get('completed_sections', 0) or 0
    
    new_xp = current_xp + req.xp
    
    # Calculate streak (simple simulator: increase if not active today)
    from datetime import datetime
    today_str = datetime.now().strftime("%Y-%m-%d")
    
    # Log activity for today
    log_activity(LogActivityRequest(email=email, date=today_str))
    
    # Calculate completed sections (simple progression based on XP milestones)
    new_completed = new_xp // 100
    if new_completed > 10:
        new_completed = 10
        
    new_streak = current_streak
    # If no activity logged today yet, increment streak (simulate)
    if today_str not in profile.get('activity_dates', []):
        new_streak += 1

    # Calculate achievements progress
    explorer_progress = min(1.0, new_completed / 3.0)
    speaker_progress = min(1.0, new_xp / 300.0)

    # Update database
    if use_supabase:
        try:
            supabase_client.table("users").update({
                "xp": new_xp,
                "streak": new_streak,
                "completed_sections": new_completed,
                "last_active_date": today_str
            }).eq("email", email).execute()
            
            # Upsert achievements to Supabase
            supabase_client.table("user_achievements").upsert({
                "user_email": email,
                "achievement_key": "explorer",
                "progress": explorer_progress
            }, on_conflict="user_email,achievement_key").execute()
            
            supabase_client.table("user_achievements").upsert({
                "user_email": email,
                "achievement_key": "speaker",
                "progress": speaker_progress
            }, on_conflict="user_email,achievement_key").execute()
            
        except Exception as e:
            print(f"Supabase add-xp / achievements error: {e}")
            
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    cursor.execute(
        "UPDATE users SET xp = ?, streak = ?, completed_sections = ?, last_active_date = ? WHERE email = ?",
        (new_xp, new_streak, new_completed, today_str, email)
    )
    
    # Update achievements progress
    cursor.execute(
        "INSERT OR REPLACE INTO user_achievements (user_email, achievement_key, progress) VALUES (?, 'explorer', ?)",
        (email, explorer_progress)
    )
    
    cursor.execute(
        "INSERT OR REPLACE INTO user_achievements (user_email, achievement_key, progress) VALUES (?, 'speaker', ?)",
        (email, speaker_progress)
    )
    
    conn.commit()
    conn.close()
    
    return {
        "message": "XP успешно добавлен",
        "xp": new_xp,
        "streak": new_streak,
        "completed_sections": new_completed
    }

class CompleteLessonRequest(BaseModel):
    email: EmailStr
    lesson_id: str

@app.post("/api/user/progress/complete")
def complete_lesson(req: CompleteLessonRequest):
    email = req.email.strip().lower()
    lesson_id = req.lesson_id.strip()
    
    # 1. Sync to Supabase if enabled
    if use_supabase:
        try:
            prog_id = f"{email}_{lesson_id}"
            supabase_client.table("user_progress").upsert({
                "id": prog_id,
                "user_email": email,
                "lesson_id": lesson_id,
                "completed": True
            }).execute()
        except Exception as e:
            print(f"Supabase complete lesson error: {e}")
            
    # 2. Always record in local SQLite database
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    prog_id = f"{email}_{lesson_id}"
    cursor.execute(
        "INSERT OR REPLACE INTO user_progress (id, user_email, lesson_id, completed) VALUES (?, ?, ?, ?)",
        (prog_id, email, lesson_id, True)
    )
    conn.commit()
    conn.close()
    
    return {"message": "Урок успешно отмечен как пройденный", "lesson_id": lesson_id}

@app.get("/api/user/progress")
def get_user_progress(email: str):
    email = email.strip().lower()
    completed_set = set()
    
    # 1. Try to fetch from Supabase if enabled
    if use_supabase:
        try:
            res = supabase_client.table("user_progress").select("lesson_id").eq("user_email", email).eq("completed", True).execute()
            if res.data:
                for row in res.data:
                    if row.get('lesson_id'):
                        completed_set.add(row['lesson_id'].strip().lower())
        except Exception as e:
            print(f"Supabase get progress error: {e}. Falling back to SQLite.")
            
    # 2. Always fetch/merge from SQLite as well, to ensure extreme robustness (hybrid model)
    try:
        conn = sqlite3.connect(DB_PATH)
        cursor = conn.cursor()
        cursor.execute("SELECT lesson_id FROM user_progress WHERE user_email = ? AND completed = 1", (email,))
        rows = cursor.fetchall()
        for row in rows:
            if row[0]:
                completed_set.add(row[0].strip().lower())
        conn.close()
    except Exception as e:
        print(f"SQLite get progress error: {e}")
    
    return {"email": email, "completed_lessons": list(completed_set)}

# --- NEW LESSONS & AUDIO/VIDEO ENDPOINTS ---

@app.get("/api/lessons")
def get_lessons(level: Optional[str] = None):
    """
    Returns the list of lessons, optionally filtered by level (A1, A2, B1)
    """
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    
    if level:
        cursor.execute("SELECT * FROM lessons WHERE level = ? ORDER BY position ASC", (level.strip().upper(),))
    else:
        cursor.execute("SELECT * FROM lessons ORDER BY level, position ASC")
        
    rows = cursor.fetchall()
    conn.close()
    return [dict(row) for row in rows]

@app.get("/api/lessons/{category}/content")
def get_lesson_content(category: str, background_tasks: BackgroundTasks):
    """
    Returns the theory HTML and media URLs for a specific lesson by category slug (e.g. Cafe, Friends) or by lesson ID (e.g. a1_1)
    Also triggers dynamic TTS generation if the theory audio doesn't exist locally!
    """
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    
    cursor.execute("""
        SELECT l.id, l.title, l.description, l.level, l.category, c.theory_html, c.video_url, c.audio_url 
        FROM lessons l 
        JOIN lesson_contents c ON l.id = c.lesson_id 
        WHERE l.category = ? OR l.id = ?
    """, (category.strip(), category.strip()))
    
    row = cursor.fetchone()
    conn.close()
    
    if not row:
        raise HTTPException(status_code=404, detail="Содержание урока не найдено")
        
    res = dict(row)
    
    # Dynamic TTS for theory header
    audio_url = res['audio_url']
    if audio_url and audio_url.startswith("/static/audio/"):
        filename = audio_url.replace("/static/audio/", "")
        file_path = os.path.join(AUDIO_DIR, filename)
        if not os.path.exists(file_path):
            text_to_speak = f"Сабақтың тақырыбы: {res['title']}. Бұл уроқта біз оқимыз: {res['description']}"
            background_tasks.add_task(generate_tts, text_to_speak, file_path)
            
    return res

@app.get("/api/lessons/{category}/questions")
def get_lesson_questions(category: str, background_tasks: BackgroundTasks):
    """
    Returns the quiz steps & interactive tasks for a specific lesson by category slug or by lesson ID.
    Triggers dynamic TTS audio generation in the background if audio prompts do not exist.
    """
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    
    cursor.execute("SELECT id FROM lessons WHERE category = ? OR id = ?", (category.strip(), category.strip()))
    row = cursor.fetchone()
    if not row:
        conn.close()
        raise HTTPException(status_code=404, detail="Урок не найден")
        
    lesson_id = row['id']
    cursor.execute("SELECT * FROM lesson_questions WHERE lesson_id = ? ORDER BY step_number ASC", (lesson_id,))
    questions = [dict(q) for q in cursor.fetchall()]
    cursor.execute("SELECT video_url FROM lesson_contents WHERE lesson_id = ?", (lesson_id,))
    content_row = cursor.fetchone()
    video_url = content_row["video_url"] if content_row else None
    conn.close()

    if video_url and not any(q.get("type") == "video" for q in questions):
        questions.insert(
            1 if questions else 0,
            {
                "id": f"video_{lesson_id}",
                "lesson_id": lesson_id,
                "step_number": 1,
                "type": "video",
                "question_text": "Видео-урок по теме",
                "options": None,
                "correct_answer": None,
                "expected_text": None,
                "audio_prompt_url": None,
            },
        )
    
    # Process options JSON and dynamic TTS generation
    for q in questions:
        if q['options']:
            try:
                q['options'] = json.loads(q['options'])
            except Exception:
                pass
                
        # Generate TTS audio prompt if defined and missing
        audio_url = q['audio_prompt_url']
        expected_text = q['expected_text']
        correct_answer = q['correct_answer']
        
        if audio_url and audio_url.startswith("/static/audio/"):
            filename = audio_url.replace("/static/audio/", "")
            file_path = os.path.join(AUDIO_DIR, filename)
            
            if not os.path.exists(file_path):
                # Synthesize text (use expected_text for speaking tasks, or correct_answer for listening)
                text_to_speak = expected_text or correct_answer or "Сәлем"
                background_tasks.add_task(generate_tts, text_to_speak, file_path)
                
    return questions

@app.post("/api/voice/verify")
async def verify_voice(
    file: UploadFile = File(...),
    expected_text: str = Form(...)
):
    """
    Accepts user spoken audio, transcribes it using Whisper,
    and returns a similarity grade score (0-100) compared to the expected text.
    """
    temp_filename = f"temp_{uuid.uuid4().hex}_{file.filename}"
    temp_path = os.path.join(STATIC_DIR, temp_filename)
    
    try:
        # Save upload to a temp file
        with open(temp_path, "wb") as f:
            f.write(await file.read())
            
        # Transcribe using Whisper
        spoken_text = await transcribe_audio(temp_path)
        
        if not spoken_text:
            score = 0.0
        else:
            score = calculate_pronunciation_similarity(spoken_text, expected_text)
            
        return {
            "success": score >= 80.0,
            "spoken_text": spoken_text,
            "expected_text": expected_text,
            "score": score
        }
        
    except Exception as e:
        print(f"VOICE VERIFY ERROR: {e}")
        raise HTTPException(status_code=500, detail=f"Ошибка обработки голоса: {str(e)}")
        
    finally:
        # Cleanup
        if os.path.exists(temp_path):
            try:
                os.remove(temp_path)
            except Exception:
                pass

@app.post("/api/admin/lessons")
def create_lesson(
    id: str,
    title: str,
    description: str,
    level: str,
    category: str,
    icon_name: str,
    position: int,
    theory_html: str,
    video_url: Optional[str] = None,
    _: None = Depends(verify_admin)
):
    """
    Admin tool: Adds a new lesson and content, automatically queuing TTS generation for audio guides
    """
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    
    try:
        cursor.execute(
            "INSERT INTO lessons (id, title, description, level, category, icon_name, position) VALUES (?, ?, ?, ?, ?, ?, ?)",
            (id, title, description, level, category, icon_name, position)
        )
        
        # Insert base content
        audio_url = f"/static/audio/{id}_theory.mp3"
        cursor.execute(
            "INSERT INTO lesson_contents (lesson_id, theory_html, video_url, audio_url) VALUES (?, ?, ?, ?)",
            (id, theory_html, video_url, audio_url)
        )
        
        conn.commit()
        return {"status": "success", "message": f"Урок {title} создан в SQLite!"}
    except sqlite3.IntegrityError as e:
        conn.rollback()
        raise HTTPException(status_code=400, detail=f"Урок с такой категорией/ID уже существует: {e}")
    finally:
        conn.close()

class LessonQuestionUpdate(BaseModel):
    id: Optional[str] = None
    step_number: int
    type: str
    question_text: str
    options: Optional[str] = None
    correct_answer: Optional[str] = None
    expected_text: Optional[str] = None
    audio_prompt_url: Optional[str] = None

class LessonQuestionsRequest(BaseModel):
    questions: List[LessonQuestionUpdate]

@app.put("/api/admin/lessons/{lesson_id}")
def update_lesson(
    lesson_id: str,
    title: str,
    description: str,
    level: str,
    category: str,
    icon_name: str,
    position: int,
    theory_html: str,
    video_url: Optional[str] = None,
    _: None = Depends(verify_admin)
):
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        cursor.execute(
            "UPDATE lessons SET title=?, description=?, level=?, category=?, icon_name=?, position=? WHERE id=?",
            (title, description, level, category, icon_name, position, lesson_id)
        )
        cursor.execute(
            "UPDATE lesson_contents SET theory_html=?, video_url=? WHERE lesson_id=?",
            (theory_html, video_url, lesson_id)
        )
        conn.commit()
        return {"status": "success"}
    finally:
        conn.close()

@app.get("/api/admin/lessons/{lesson_id}/questions")
def get_admin_lesson_questions(lesson_id: str, _: None = Depends(verify_admin)):
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    cursor = conn.cursor()
    try:
        cursor.execute("SELECT * FROM lesson_questions WHERE lesson_id = ? ORDER BY step_number ASC", (lesson_id,))
        rows = cursor.fetchall()
        return [dict(r) for r in rows]
    finally:
        conn.close()

@app.post("/api/admin/lessons/{lesson_id}/questions")
def update_admin_lesson_questions(lesson_id: str, payload: LessonQuestionsRequest, _: None = Depends(verify_admin)):
    if len(payload.questions) != 7:
        raise HTTPException(status_code=400, detail="Урок должен содержать ровно 7 вопросов/заданий.")
    
    types = set(q.type for q in payload.questions)
    if len(types) < 2:
        raise HTTPException(status_code=400, detail="Задания должны быть как минимум двух разных типов.")

    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        cursor.execute("DELETE FROM lesson_questions WHERE lesson_id = ?", (lesson_id,))
        for q in payload.questions:
            q_id = q.id if q.id else str(uuid.uuid4())
            cursor.execute(
                "INSERT INTO lesson_questions (id, lesson_id, step_number, type, question_text, options, correct_answer, expected_text, audio_prompt_url) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
                (q_id, lesson_id, q.step_number, q.type, q.question_text, q.options, q.correct_answer, q.expected_text, q.audio_prompt_url)
            )
        conn.commit()
        return {"status": "success"}
    except Exception as e:
        conn.rollback()
        raise HTTPException(status_code=500, detail=str(e))
    finally:
        conn.close()

OFFLINE_EXPLANATIONS = {
    # a1_1
    "сәлем": "Слово «Сәлем» — это дружеское, неофициальное приветствие в казахском языке. Оно переводится как «Привет» и используется при общении с друзьями, сверстниками или близкими людьми. Не забывай произносить мягкий звук 'ә'!",
    "сәлеметсіз бе": "«Сәлеметсіз бе» — это вежливая, официальная форма приветствия, означающая «Здравствуйте». Окончание «-сіз» выражает уважение к собеседнику (обращение на «Вы»). Это лучшее приветствие для общения со старшими или незнакомыми людьми!",
    "рахмет": "«Рахмет» — это теплое слово благодарности в казахском языке, означающее «Спасибо». В казахской культуре благодарность всегда ценится высоко! Произноси звук 'х' мягко, придыхательно.",
    # a1_2
    "менің анам": "«Менің анам» переводится как «Моя мама». Здесь «менің» означает «моя», а к корню «ана» (мама) добавляется притяжательное окончание первого лица «-м». Это классическое правило притяжательности!",
    "әке": "Слово «Әке» переводится как «Отец». Чтобы сказать «Мой отец», добавь притяжательный суффикс «-м», и получится «Менің әкем» (звук 'е' смягчается на 'е/і' по закону сингармонизма). Произноси мягкую букву 'ә'!",
    # a1_3
    "үш": "«Үш» переводится как число «3». В казахском языке числительные просты в изучении: бір (1), екі (2), үш (3), төрт (4), бес (5). Обрати внимание на мягкий гласный звук 'ү'!",
    "қызыл алма": "«Қызыл алма» переводится как «Красное яблоко». В казахском языке определение (цвет «қызыл») всегда ставится перед определяемым словом («алма») и не меняет форму по родам, так как в казахском языке грамматического рода нет!",
    "қызыл": "«Қызыл» означает «Красный». Это один из основных цветов. Буква 'қ' произносится глубоко в горле, а твердая гласная 'ы' придает слову плотное, уверенное звучание.",
    # a1_4
    "нан": "Слово «Нан» означает «Хлеб». В казахской культуре хлеб — это сакральный продукт, к которому относятся с величайшим уважением. Никогда не клади хлеб обратной стороной!",
    "бауырсақ": "«Бауырсақ» — это традиционные пышные кусочки дрожжевого теста, жаренные во фритюре. Они являются символом казахского гостеприимства и готовятся на все праздники! Буква 'ы' произносится кратко.",
    "су": "Слово «Су» переводится как «Вода». В казахском языке это короткое слово произносится мягко и плавно. Вода — символ жизни и чистоты в степных традициях!",
    # a1_5
    "күн": "«Күн» переводится как «День» или «Солнце». В контексте погоды слово «күн» часто означает общие погодные условия в течение дня (например, «күн ыстық» — погода жаркая). Буква 'ү' произносится мягко.",
    "дүйсенбі": "«Дүйсенбі» — это первый день недели, «Понедельник». Происходит от персидских корней. Понедельник в казахской культуре традиционно считается благословенным днем для новых начинаний!",
    "жаңбыр": "Слово «Жаңбыр» означает «Дождь». Звук 'ң' — это носовой сонорный звук (как 'ng' в английском). Произноси его свободно через нос. «Жаңбыр жауып тұр» означает «Идет дождь»!",
    # a1_6 (quiz)
    "рахмет, сау болыңыз!": "Фраза «Рахмет, сау болыңыз!» переводится как «Спасибо, до свидания!». Это исключительно вежливая формула завершения разговора. Выражает благодарность и пожелание здоровья!",
    "менің отбасым": "«Менің отбасым» означает «Моя семья». Корень «отбасы» буквально переводится как «глава очага» или «очаг дома», что отражает глубокие семейные ценности казахского народа!",
    # a2_1
    "оңға бұрылыңыз": "Фраза «Оңға бұрылыңыз» означает «Поверните направо». Окончание «-ға» обозначает направление движения (дательно-направительный падеж), а суффикс «-ңыз» выражает уважительное обращение на «Вы».",
    "осында тоқтаңызшы": "«Осында тоқтаңызшы» переводится как «Остановитесь здесь, пожалуйста». Частица «-шы» в конце глагола смягчает просьбу, делая ее очень вежливой и дружелюбной. Отличная фраза для такси!",
    # b1_1
    "саяхат": "Слово «Саяхат» означает «Путешествие». В казахском языке это красивое слово вдохновляет на исследование живописных каньонов, гор и бескрайних степей Казахстана. Путешествуй с удовольствием!",
}

def get_offline_explanation(req: AiExplainRequest) -> str:
    cleaned_correct = (req.correct_answer or req.expected_text or "").strip().lower().rstrip("?!.")
    cleaned_question = (req.question_text or "").strip().lower().rstrip("?!.")
    
    explanation = None
    # 1. Try exact matches on offline explanations dictionary
    for key, val in OFFLINE_EXPLANATIONS.items():
        if key == cleaned_correct or key == cleaned_question:
            explanation = val
            break
            
    # 2. Try substring matches if exact matches failed
    if not explanation:
        for key, val in OFFLINE_EXPLANATIONS.items():
            if key in cleaned_correct or key in cleaned_question or cleaned_correct in key or cleaned_question in key:
                explanation = val
                break
                
    # 3. Fallback based on question types
    if not explanation:
        if req.question_type == "speaking":
            explanation = f"Прекрасная попытка! Фраза «{req.expected_text or req.correct_answer or 'Казахский язык'}» произнесена отлично. Помни о мягком произношении казахских специфических звуков (таких как ә, і, ң, ғ, ү, ұ, қ, ө, һ). Ты на правильном пути, продолжай практиковаться!"
        elif req.question_type == "mcq":
            correct_val = req.correct_answer or req.expected_text or "выбранный ответ"
            explanation = f"Верный ответ: «{correct_val}». Отличный выбор! В казахском языке это слово или выражение идеально подходит под контекст предложения. Обращай внимание на окончания и гармонию гласных!"
        elif req.question_type == "matching":
            explanation = "Отличное сопоставление пар! Это упражнение прекрасно тренирует визуальную память и помогает быстро запоминать лексические и грамматические связи между казахским и русским языками. Молодчина!"
        elif req.question_type == "listening":
            correct_val = req.correct_answer or req.expected_text or "произнесенное слово"
            explanation = f"Замечательный слух! На слух фраза «{correct_val}» была воспринята абсолютно верно. Слуховое восприятие — важнейший ключ к освоению беглой казахской речи! Так держать!"
        else:
            correct_val = req.correct_answer or req.selected_answer or req.expected_text or "выбранный вариант"
            explanation = f"Отличный ответ! Вариант «{correct_val}» абсолютно верен. Ты великолепно справляешься с изучением казахского языка на уровне A1. Tilio гордится твоим успехом!"
            
    return explanation

@app.post("/api/ai/explain")
async def get_ai_explanation(req: AiExplainRequest):
    """
    Uses OpenAI GPT-4o-mini to generate a detailed, friendly, and helpful explanation 
    of the current question, correct answer, and common errors or pronunciation tips.
    Falls back gracefully to high-quality local offline explanations if API quotas are exceeded.
    """
    GROQ_API_KEY = os.getenv("GROQ_API_KEY")
    if not GROQ_API_KEY or GROQ_API_KEY == "your-groq-api-key" or len(GROQ_API_KEY) < 20:
        print("AI API: API Key not configured. Using high-quality offline fallback.")
        return {"explanation": get_offline_explanation(req)}
        
    prompt = f"""
Ты — Tilio, интерактивный ИИ-помощник и репетитор казахского языка.
Твоя задача — помочь ученику понять текущее задание и грамматические или лексические особенности.

Информация о задании:
- Тип задания: {req.question_type}
- Текст вопроса: {req.question_text}
- Ожидаемый правильный ответ: {req.correct_answer or req.expected_text}
- Выбранный учеником ответ: {req.selected_answer}

Напиши короткое, дружелюбное и понятное объяснение на русском языке. 
Разъясни грамматику, правила или перевод, дай советы по произношению, если это speaking-задание. 
Обращайся к ученику на "ты", будь воодушевляющим как сова-маскот!
Длина объяснения должна быть не более 3-4 предложений.
"""
    try:
        async with httpx.AsyncClient() as client:
            headers = {
                "Authorization": f"Bearer {GROQ_API_KEY}",
                "Content-Type": "application/json"
            }
            body = {
                "model": "llama-3.3-70b-versatile",
                "messages": [
                    {"role": "system", "content": "Ты профессиональный репетитор казахского языка и дружелюбный маскот по имени Tilio."},
                    {"role": "user", "content": prompt}
                ],
                "max_tokens": 200,
                "temperature": 0.7
            }
            response = await client.post(
                "https://api.groq.com/openai/v1/chat/completions",
                headers=headers,
                json=body,
                timeout=15.0
            )
            
        if response.status_code == 200:
            result = response.json()
            explanation = result["choices"][0]["message"]["content"].strip()
            return {"explanation": explanation}
        elif response.status_code == 429:
            print(f"AI API QUOTA ERROR (429): Exceeded current quota. Falling back to local offline explanation.")
            return {"explanation": get_offline_explanation(req)}
        else:
            print(f"AI API ERROR ({response.status_code}): {response.text}. Falling back to local offline explanation.")
            return {"explanation": get_offline_explanation(req)}
    except Exception as e:
        print(f"AI EXCEPTION: {e}. Falling back to local offline explanation.")
        return {"explanation": get_offline_explanation(req)}


# --- ADMIN UI AND ENDPOINTS ---

@app.get("/admin")
def serve_admin_panel():
    return FileResponse(os.path.join(STATIC_DIR, "admin", "index.html"))

@app.get("/api/admin/stats")
def get_admin_stats(_: None = Depends(verify_admin)):
    if use_supabase:
        try:
            total_users = 0
            total_completions = 0
            total_xp = 0
            
            users_res = supabase_client.table("users").select("xp", count="exact").execute()
            if users_res.count is not None:
                total_users = users_res.count
            if users_res.data:
                total_xp = sum(u.get("xp", 0) for u in users_res.data)
                
            prog_res = supabase_client.table("user_progress").select("id", count="exact").eq("completed", True).execute()
            if prog_res.count is not None:
                total_completions = prog_res.count
                
            return {
                "total_users": total_users,
                "total_completions": total_completions,
                "total_xp": total_xp
            }
        except Exception as e:
            print(f"Supabase stats error: {e}")
            
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        # Total users
        cursor.execute("SELECT COUNT(*) FROM users")
        total_users = cursor.fetchone()[0]
        
        # Total completions
        cursor.execute("SELECT COUNT(*) FROM user_progress WHERE completed=1")
        total_completions = cursor.fetchone()[0]
        
        # Total XP Earned
        cursor.execute("SELECT SUM(xp) FROM users")
        total_xp_row = cursor.fetchone()
        total_xp = total_xp_row[0] if total_xp_row[0] is not None else 0
        
        return {
            "total_users": total_users,
            "total_completions": total_completions,
            "total_xp": total_xp
        }
    finally:
        conn.close()

@app.get("/api/admin/lessons")
def get_admin_lessons(_: None = Depends(verify_admin)):
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        cursor.execute("SELECT id, title, description, level, category, position FROM lessons ORDER BY position")
        rows = cursor.fetchall()
        lessons = [
            {"id": r[0], "title": r[1], "description": r[2], "level": r[3], "category": r[4], "position": r[5]}
            for r in rows
        ]
        return lessons
    finally:
        conn.close()

@app.delete("/api/admin/lessons/{lesson_id}")
def delete_admin_lesson(lesson_id: str, _: None = Depends(verify_admin)):
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        cursor.execute("DELETE FROM lesson_questions WHERE lesson_id = ?", (lesson_id,))
        cursor.execute("DELETE FROM lessons WHERE id = ?", (lesson_id,))
        conn.commit()
        return {"success": True}
    finally:
        conn.close()

@app.get("/api/admin/users")
def get_admin_users(_: None = Depends(verify_admin)):
    if use_supabase:
        try:
            res = supabase_client.table("users").select("id, name, email, age, xp, streak, is_verified, created_at").order("created_at", desc=True).execute()
            if res.data is not None:
                return res.data
            return []
        except Exception as e:
            print(f"Admin Supabase get users error: {e}")
            
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        cursor.execute("SELECT id, name, email, age, xp, streak, is_verified, created_at FROM users ORDER BY created_at DESC")
        rows = cursor.fetchall()
        users = [
            {
                "id": r[0], "name": r[1], "email": r[2], "age": r[3],
                "xp": r[4], "streak": r[5], "is_verified": bool(r[6]), "created_at": r[7]
            }
            for r in rows
        ]
        return users
    finally:
        conn.close()

@app.delete("/api/admin/users/{email}")
def delete_admin_user(email: str, _: None = Depends(verify_admin)):
    email = email.strip().lower()
    
    # Supabase cleanup
    if use_supabase:
        try:
            supabase_client.table("user_achievements").delete().eq("user_email", email).execute()
            supabase_client.table("user_activity").delete().eq("user_email", email).execute()
            supabase_client.table("user_progress").delete().eq("user_email", email).execute()
            supabase_client.table("users").delete().eq("email", email).execute()
        except Exception as e:
            print(f"Admin Supabase delete user error: {e}")
            
    # SQLite cleanup
    conn = sqlite3.connect(DB_PATH)
    cursor = conn.cursor()
    try:
        cursor.execute("DELETE FROM user_achievements WHERE user_email = ?", (email,))
        cursor.execute("DELETE FROM user_activity WHERE user_email = ?", (email,))
        cursor.execute("DELETE FROM user_progress WHERE user_email = ?", (email,))
        cursor.execute("DELETE FROM users WHERE email = ?", (email,))
        conn.commit()
        return {"success": True}
    finally:
        conn.close()

@app.get("/api/tts")
async def get_tts(text: str):
    import hashlib
    filename = hashlib.md5(text.encode('utf-8')).hexdigest() + ".mp3"
    file_path = os.path.join(AUDIO_DIR, "dict_" + filename)
    
    if not os.path.exists(file_path):
        success = await generate_tts(text, file_path)
        if not success:
            raise HTTPException(status_code=500, detail="Failed to generate TTS")
    
    return FileResponse(file_path, media_type="audio/mpeg")
