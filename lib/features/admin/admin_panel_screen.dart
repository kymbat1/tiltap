import 'package:flutter/material.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Mock database lists that admins can manipulate
  final List<Map<String, dynamic>> _adminLessons = [
    {'id': '1', 'title': 'Раздел 1: Сәлемдесу', 'desc': 'Приветствия и базовые фразы', 'order': 1, 'videoUrl': 'https://www.youtube.com/watch?v=dQw4w9WgXcQ', 'audioCount': 3, 'quizCount': 4},
    {'id': '2', 'title': 'Раздел 2: Знакомство', 'desc': 'Расскажи о себе и семье', 'order': 2, 'videoUrl': '', 'audioCount': 2, 'quizCount': 3},
    {'id': '3', 'title': 'Раздел 3: Жол жүру', 'desc': 'Поездки по городу', 'order': 3, 'videoUrl': 'https://www.youtube.com/watch?v=5qap5aO4i9A', 'audioCount': 1, 'quizCount': 4},
  ];

  final List<Map<String, dynamic>> _adminAudios = [
    {'id': 'a1', 'filename': 'greeting_male.mp3', 'url': 'supabase://storage/audio/greeting_male.mp3', 'size': '1.2 MB', 'lesson': 'Сәлемдесу'},
    {'id': 'a2', 'filename': 'family_female.mp3', 'url': 'supabase://storage/audio/family_female.mp3', 'size': '920 KB', 'lesson': 'Знакомство'},
  ];

  final List<Map<String, dynamic>> _adminQuizzes = [
    {'id': 'q1', 'question': 'Сәлем', 'type': 'Перевод (MCQ)', 'correct': 'Привет', 'lesson': 'Сәлемдесу'},
    {'id': 'q2', 'question': 'Рахмет', 'type': 'Произношение', 'correct': 'Спасибо', 'lesson': 'Сәлемдесу'},
    {'id': 'q3', 'question': 'Иә / Жоқ', 'type': 'Сопоставление', 'correct': 'Да / Нет', 'lesson': 'Знакомство'},
  ];

  final List<Map<String, dynamic>> _adminUsers = [
    {'name': 'Амина Казаньбасова', 'email': 'amina@tiliotap.kz', 'xp': 420, 'streak': 12, 'completed': 3, 'role': 'Admin'},
    {'name': 'Мади Бексултан', 'email': 'madi@tiliotap.kz', 'xp': 180, 'streak': 4, 'completed': 1, 'role': 'User'},
    {'name': 'Алия Серик', 'email': 'aliya@tiliotap.kz', 'xp': 90, 'streak': 2, 'completed': 0, 'role': 'User'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Action methods to simulate database mutations
  void _addNewLesson() {
    TextEditingController titleController = TextEditingController();
    TextEditingController descController = TextEditingController();
    TextEditingController videoController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Создать Урок', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Название урока', hintText: 'Раздел X: Название'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Описание', hintText: 'О чем данный раздел...'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: videoController,
                decoration: const InputDecoration(labelText: 'YouTube ссылка (если есть)', hintText: 'https://youtube.com/...'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5AA703), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              if (titleController.text.isNotEmpty) {
                setState(() {
                  _adminLessons.add({
                    'id': DateTime.now().toString(),
                    'title': titleController.text,
                    'desc': descController.text,
                    'order': _adminLessons.length + 1,
                    'videoUrl': videoController.text,
                    'audioCount': 0,
                    'quizCount': 0,
                  });
                });
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Урок успешно добавлен! 📝'), backgroundColor: Color(0xFF5AA703)));
              }
            },
            child: const Text('Создать', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _addNewAudio() {
    TextEditingController fileController = TextEditingController();
    String selectedLesson = _adminLessons.first['title'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Загрузить Аудио 🎧', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: fileController,
                decoration: const InputDecoration(labelText: 'Имя файла MP3', hintText: 'phrase_hello.mp3'),
              ),
              const SizedBox(height: 16),
              const Text('Привязать к уроку:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              DropdownButton<String>(
                value: selectedLesson,
                isExpanded: true,
                items: _adminLessons.map((l) {
                  return DropdownMenuItem<String>(
                    value: l['title'] as String,
                    child: Text(l['title'] as String, style: const TextStyle(fontSize: 14)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedLesson = val);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5AA703), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                if (fileController.text.isNotEmpty) {
                  setState(() {
                    _adminAudios.add({
                      'id': DateTime.now().toString(),
                      'filename': fileController.text,
                      'url': 'supabase://storage/audio/${fileController.text}',
                      'size': '420 KB (Supabase Storage)',
                      'lesson': selectedLesson,
                    });
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Файл загружен в Supabase Storage! 🎧'), backgroundColor: Color(0xFF5AA703)));
                }
              },
              child: const Text('Загрузить', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _addNewQuiz() {
    TextEditingController questionController = TextEditingController();
    TextEditingController answerController = TextEditingController();
    String selectedType = 'Перевод (MCQ)';
    String selectedLesson = _adminLessons.first['title'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Конструктор тестов 🧠', style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: questionController,
                  decoration: const InputDecoration(labelText: 'Вопрос / Фраза', hintText: 'Сәлемдесу'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: answerController,
                  decoration: const InputDecoration(labelText: 'Правильный ответ', hintText: 'Привет'),
                ),
                const SizedBox(height: 16),
                DropdownButton<String>(
                  value: selectedType,
                  isExpanded: true,
                  items: ['Перевод (MCQ)', 'Произношение', 'Сопоставление', 'Заполнение пропусков'].map((t) {
                    return DropdownMenuItem<String>(value: t, child: Text(t));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => selectedType = val);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена', style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5AA703), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                if (questionController.text.isNotEmpty && answerController.text.isNotEmpty) {
                  setState(() {
                    _adminQuizzes.add({
                      'id': DateTime.now().toString(),
                      'question': questionController.text,
                      'type': selectedType,
                      'correct': answerController.text,
                      'lesson': selectedLesson,
                    });
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Вопрос успешно добавлен! 🧠'), backgroundColor: Color(0xFF5AA703)));
                }
              },
              child: const Text('Создать', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFC),
      appBar: AppBar(
        title: const Text(
          'Панель администратора',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 22, color: Colors.white),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E293B),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: const Color(0xFF5AA703),
          unselectedLabelColor: Colors.white70,
          indicatorColor: const Color(0xFF5AA703),
          indicatorWeight: 4,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard_rounded), text: 'Дашборд'),
            Tab(icon: Icon(Icons.import_contacts_rounded), text: 'Уроки'),
            Tab(icon: Icon(Icons.audiotrack_rounded), text: 'Аудио'),
            Tab(icon: Icon(Icons.psychology_rounded), text: 'Тесты'),
            Tab(icon: Icon(Icons.people_alt_rounded), text: 'Пользователи'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDashboardTab(),
          _buildLessonsTab(),
          _buildAudiosTab(),
          _buildQuizzesTab(),
          _buildUsersTab(),
        ],
      ),
    );
  }

  // --- 1. DASHBOARD TAB ---
  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Статистика платформы',
            style: TextStyle(fontFamily: 'Nunito', fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 16),
          
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.3,
            children: [
              _buildStatCard('Пользователи', '${_adminUsers.length}', Icons.people_rounded, const Color(0xFF3A86FF)),
              _buildStatCard('Всего уроков', '${_adminLessons.length}', Icons.library_books_rounded, const Color(0xFF5AA703)),
              _buildStatCard('Аудиозаписи', '${_adminAudios.length}', Icons.volume_up_rounded, const Color(0xFFFF9600)),
              _buildStatCard('Вопросы тестов', '${_adminQuizzes.length}', Icons.help_outline_rounded, const Color(0xFF6C63FF)),
            ],
          ),
          
          const SizedBox(height: 24),
          const Text(
            'Активность загрузок (Supabase / Web)',
            style: TextStyle(fontFamily: 'Nunito', fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(Icons.cloud_done_rounded, size: 40, color: Color(0xFF5AA703)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text('Supabase Storage: Подключено', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                      SizedBox(height: 4),
                      Text('Хранилище медиафайлов работает стабильно.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String val, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
              Icon(icon, color: color, size: 24),
            ],
          ),
          Text(
            val,
            style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 28, color: Color(0xFF1E293B)),
          ),
        ],
      ),
    );
  }

  // --- 2. LESSONS TAB ---
  Widget _buildLessonsTab() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF5AA703),
        onPressed: _addNewLesson,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _adminLessons.length,
        itemBuilder: (context, index) {
          final lesson = _adminLessons[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFF5AA703).withOpacity(0.1),
                  child: Text('${lesson['order']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF5AA703))),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lesson['title'] as String, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1E293B))),
                      const SizedBox(height: 4),
                      Text(lesson['desc'] as String, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                      if (lesson['videoUrl'] != '') ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.ondemand_video_rounded, color: Colors.red, size: 16),
                            const SizedBox(width: 4),
                            const Text('YouTube видео привязано', style: TextStyle(color: Colors.red, fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    setState(() => _adminLessons.removeAt(index));
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- 3. AUDIOS TAB ---
  Widget _buildAudiosTab() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF5AA703),
        onPressed: _addNewAudio,
        child: const Icon(Icons.library_music_rounded, color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _adminAudios.length,
        itemBuilder: (context, index) {
          final audio = _adminAudios[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
            ),
            child: Row(
              children: [
                const Icon(Icons.audiotrack_rounded, color: Color(0xFFFF9600), size: 30),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(audio['filename'] as String, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1E293B))),
                      const SizedBox(height: 4),
                      Text('Раздел: ${audio['lesson']}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(audio['size'] as String, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.play_circle_fill_rounded, color: Color(0xFF5AA703), size: 32),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('Воспроизведение: ${audio['filename']} 🔊'),
                      backgroundColor: const Color(0xFF5AA703),
                    ));
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- 4. QUIZZES TAB ---
  Widget _buildQuizzesTab() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF5AA703),
        onPressed: _addNewQuiz,
        child: const Icon(Icons.add_task_rounded, color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _adminQuizzes.length,
        itemBuilder: (context, index) {
          final quiz = _adminQuizzes[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFF6C63FF).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(quiz['type'] as String, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF6C63FF))),
                      ),
                      const SizedBox(height: 8),
                      Text(quiz['question'] as String, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF1E293B))),
                      const SizedBox(height: 4),
                      Text('Ответ: ${quiz['correct']}', style: const TextStyle(color: Color(0xFF5AA703), fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () {
                    setState(() => _adminQuizzes.removeAt(index));
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- 5. USERS TAB ---
  Widget _buildUsersTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _adminUsers.length,
      itemBuilder: (context, index) {
        final user = _adminUsers[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFF3A86FF).withOpacity(0.1),
                child: const Icon(Icons.person, color: Color(0xFF3A86FF)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(user['name'] as String, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF1E293B))),
                        const SizedBox(width: 8),
                        if (user['role'] == 'Admin')
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFF5AA703), borderRadius: BorderRadius.circular(6)),
                            child: const Text('Admin', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(user['email'] as String, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.bolt, color: Color(0xFFFF9600), size: 14),
                        Text(' ${user['xp']} XP', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 12),
                        const Icon(Icons.local_fire_department_rounded, color: Colors.orange, size: 14),
                        Text(' ${user['streak']} дней', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
