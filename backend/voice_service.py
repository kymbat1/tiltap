import os
import mimetypes
import httpx
from dotenv import load_dotenv

load_dotenv()

async def generate_tts(text: str, output_path: str, voice: str = "kk-KZ-AigulNeural") -> bool:
    """
    Generates a Kazakh audio file from text using edge-tts.
    Default voice: kk-KZ-AigulNeural (Female). Alternative: kk-KZ-DauletNeural (Male).
    """
    try:
        # Import edge_tts inside function so it only errors if called and not installed
        import edge_tts
        communicate = edge_tts.Communicate(text, voice)
        await communicate.save(output_path)
        print(f"TTS: Generated audio for '{text}' at {output_path}")
        return True
    except Exception as e:
        print(f"TTS ERROR: Failed to generate TTS for '{text}': {e}")
        return False

async def transcribe_audio(file_path: str) -> str:
    """
    Transcribes audio using Groq Whisper API.
    """
    GROQ_API_KEY = os.getenv("GROQ_API_KEY")
    if not GROQ_API_KEY or GROQ_API_KEY == "your-groq-api-key" or len(GROQ_API_KEY) < 20:
        raise RuntimeError("GROQ_API_KEY is not configured")

    try:
        async with httpx.AsyncClient() as client:
            headers = {
                "Authorization": f"Bearer {GROQ_API_KEY}"
            }
            # Open file in binary mode
            with open(file_path, "rb") as f:
                content_type = mimetypes.guess_type(file_path)[0] or "application/octet-stream"
                files = {
                    "file": (os.path.basename(file_path), f, content_type),
                    "model": (None, "whisper-large-v3"),
                    "language": (None, "kk")  # Force Kazakh language transcription
                }
                response = await client.post(
                    "https://api.groq.com/openai/v1/audio/transcriptions",
                    headers=headers,
                    files=files,
                    timeout=30.0
                )
                
            if response.status_code == 200:
                result = response.json()
                text = result.get("text", "").strip()
                print(f"STT: Successfully transcribed audio: '{text}'")
                return text
            else:
                print(f"STT API ERROR ({response.status_code}): {response.text}")
                raise RuntimeError(f"Speech-to-text API error: {response.status_code}")
    except Exception as e:
        print(f"STT EXCEPTION: Failed to transcribe {file_path}: {e}")
        raise

def calculate_pronunciation_similarity(spoken: str, expected: str) -> float:
    """
    Calculates similarity between spoken and expected text using a normalized Levenshtein distance.
    Returns a score between 0.0 and 100.0.
    """
    import unicodedata
    
    def clean_text(text: str) -> str:
        # Lowercase, strip punctuation and normalize unicode characters
        text = text.lower().strip()
        punctuation = '.,!?:;-_"\'()[]{}«»*\/@#$%'
        for p in punctuation:
            text = text.replace(p, "")
        return "".join(c for c in unicodedata.normalize('NFD', text) if unicodedata.category(c) != 'Mn')

    s_clean = clean_text(spoken)
    e_clean = clean_text(expected)

    if not s_clean or not e_clean:
        return 0.0

    if s_clean == e_clean:
        return 100.0

    # Basic Levenshtein distance implementation
    rows = len(s_clean) + 1
    cols = len(e_clean) + 1
    dist = [[0 for _ in range(cols)] for _ in range(rows)]

    for i in range(1, rows):
        dist[i][0] = i
    for j in range(1, cols):
        dist[0][j] = j

    for col in range(1, cols):
        for row in range(1, rows):
            if s_clean[row-1] == e_clean[col-1]:
                cost = 0
            else:
                cost = 1
            dist[row][col] = min(dist[row-1][col] + 1,
                                 dist[row][col-1] + 1,
                                 dist[row-1][col-1] + cost)

    lev_dist = dist[rows-1][cols-1]
    max_len = max(len(s_clean), len(e_clean))
    
    similarity = (1 - (lev_dist / max_len)) * 100.0
    return round(similarity, 1)
