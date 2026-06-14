import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api_service.dart';
import '../home/home_screen.dart';
import '../../core/theme.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/mascot.dart';
import '../../shared/widgets/voice_waveform.dart';
import 'recording_path_stub.dart'
    if (dart.library.io) 'recording_path_io.dart';
import 'youtube_web_embed_stub.dart'
    if (dart.library.html) 'youtube_web_embed_web.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart'
    hide PlayerState;

class LessonScreen extends StatefulWidget {
  final String lessonId;
  const LessonScreen({super.key, required this.lessonId});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int _currentStep = 0;
  int _totalSteps = 7;

  // Gamification State
  int _hearts = 5;
  int _earnedXp = 0;

  // Exercise States
  MascotState _mascotState = MascotState.idle;
  String _tiliSpeech = 'Сәлем! Давай начнем наше увлекательное занятие! 🦊';

  // Dynamic lesson variables
  List<dynamic> _questions = [];
  Map<String, dynamic>? _lessonContent;
  bool _isLoadingQuestions = true;

  // Audio Player State
  late final AudioPlayer _audioPlayer;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isAudioPlaying = false;
  double _audioSpeed = 1.0;
  double _audioProgress = 0.3;
  bool _audioRepeat = false;

  // Translation State
  final List<String> _selectedChips = [];
  List<String> _availableChips = [
    'Жақсы',
    'Рахмет',
    'Сәлем',
    'Қалайсың',
    'Тамаша',
  ];

  // Speaking State
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  bool _isVerifyingVoice = false;
  double _pronunciationScore = 0.0;
  bool _hasSpoken = false;

  // Matching State
  List<Map<String, String>> _matchPairs = [
    {'kz': 'Сәлем', 'ru': 'Привет'},
    {'kz': 'Рахмет', 'ru': 'Спасибо'},
    {'kz': 'Иә', 'ru': 'Да'},
  ];
  List<String> _shuffledKzList = [];
  List<String> _shuffledRuList = [];
  String? _selectedKz;
  String? _selectedRu;
  final Set<String> _matchedKeys = {};

  // Listening State
  int _selectedListenOption = -1;

  // Check State
  bool _isChecked = false;
  bool _isCorrect = false;

  String? _userEmail;

  YoutubePlayerController? _youtubeController;
  String? _youtubeVideoId;

  @override
  void initState() {
    super.initState();

    _audioPlayer = AudioPlayer();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isAudioPlaying = state == PlayerState.playing;
        });
      }
    });
    _audioPlayer.onDurationChanged.listen((d) {
      if (mounted) {
        setState(() {
          _duration = d;
        });
      }
    });
    _audioPlayer.onPositionChanged.listen((p) {
      if (mounted) {
        setState(() {
          _position = p;
          if (_duration.inMilliseconds > 0) {
            _audioProgress =
                _position.inMilliseconds / _duration.inMilliseconds;
          }
        });
      }
    });

    _loadLessonData();
    _loadUserEmail();
  }

  Future<void> _loadUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userEmail = prefs.getString('user_email');
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    _audioRecorder.dispose();
    if (_youtubeController != null) {
      _youtubeController!.dispose();
    }
    super.dispose();
  }

  void _initYoutube(String url) {
    if (_youtubeController != null) {
      _youtubeController!.dispose();
      _youtubeController = null;
    }

    final videoId = YoutubePlayer.convertUrlToId(url);
    _youtubeVideoId = videoId;
    if (kIsWeb) {
      return;
    }

    if (videoId != null) {
      _youtubeController = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          enableCaption: true,
        ),
      );
    }
  }

  Future<void> _loadLessonData() async {
    setState(() {
      _isLoadingQuestions = true;
    });

    try {
      final questions = await ApiService.fetchLessonQuestions(widget.lessonId);
      final content = await ApiService.fetchLessonContent(widget.lessonId);

      setState(() {
        _questions = questions;
        _lessonContent = content;
        _totalSteps = questions.length;

        final videoUrl = content['video_url'] as String?;
        if (videoUrl != null && videoUrl.isNotEmpty) {
          _initYoutube(videoUrl);
        }
      });

      _initStepState();
    } catch (e) {
      debugPrint("Error loading lesson data: $e");
      setState(() {
        _totalSteps = 7;
        _questions = List.generate(7, (i) {
          switch (i) {
            case 0:
              return {
                'type': 'explanation',
                'prompt':
                    'Изучи теорию и грамматику. Это заложит основу твоего успеха!',
              };
            case 1:
              return {
                'type': 'video',
                'prompt':
                    'Посмотри короткий обучающий видео-ролик к этому уроку.',
              };
            case 2:
              return {
                'type': 'audio',
                'prompt':
                    'Прослушай правильное произношение. Попробуй регулировать скорость!',
              };
            case 3:
              return {
                'type': 'mcq',
                'prompt':
                    'Собери перевод для слова «Привет», используя карточки слов.',
                'options': ['Жақсы', 'Рахмет', 'Сәлем', 'Қалайсың', 'Тамаша'],
                'correct_answer': 'Сәлем',
              };
            case 4:
              return {
                'type': 'listening',
                'prompt':
                    'Прослушай произношение носителя и выберите верный ответ.',
                'options': ['Сәлем', 'Рахмет', 'Сау бол'],
                'correct_answer': 'Сәлем',
              };
            case 5:
              return {
                'type': 'matching',
                'prompt': 'Нажимай на подходящие пары слов для сопоставления!',
                'options': [
                  {'kz': 'Сәлем', 'ru': 'Привет'},
                  {'kz': 'Рахмет', 'ru': 'Спасибо'},
                  {'kz': 'Иә', 'ru': 'Да'},
                ],
              };
            case 6:
              return {
                'type': 'speaking',
                'prompt':
                    'Зажми микрофон и произнеси слово: «Рахмет» (Спасибо).',
                'expected_text': 'Рахмет',
              };
            default:
              return {'type': 'explanation', 'prompt': 'Давай учиться!'};
          }
        });
      });
      _initStepState();
    } finally {
      setState(() {
        _isLoadingQuestions = false;
      });
    }
  }

  void _initStepState() {
    if (_questions.isEmpty || _currentStep >= _questions.length) return;

    _audioPlayer.stop();

    final q = _questions[_currentStep];
    final String type = q['type'] ?? '';

    setState(() {
      _isChecked = false;
      _isCorrect = false;
      _tiliSpeech = q['prompt'] ?? 'Давай выполним это задание!';
      _mascotState = MascotState.idle;
      _selectedChips.clear();
      _selectedKz = null;
      _selectedRu = null;
      _matchedKeys.clear();
      _hasSpoken = false;
      _isRecording = false;
      _selectedListenOption = -1;
      _isAudioPlaying = false;
      _pronunciationScore = 0.0;

      if (type == 'mcq' || type == 'listening') {
        if (q['options'] != null) {
          _availableChips = List<String>.from(q['options']);
        }
      } else if (type == 'matching') {
        if (q['options'] != null) {
          _matchPairs = (q['options'] as List<dynamic>).map((item) {
            return {'kz': item['kz'] as String, 'ru': item['ru'] as String};
          }).toList();
        }
        _shuffledKzList = _matchPairs.map((e) => e['kz']!).toList()..shuffle();
        _shuffledRuList = _matchPairs.map((e) => e['ru']!).toList()..shuffle();
      }
    });
  }

  Future<void> _playCurrentAudio(String audioPath) async {
    final String fullUrl = audioPath.startsWith('http')
        ? audioPath
        : '${ApiService.baseUrl}$audioPath';

    try {
      if (_isAudioPlaying) {
        await _audioPlayer.pause();
      } else {
        await _audioPlayer.play(UrlSource(fullUrl));
        await _audioPlayer.setPlaybackRate(_audioSpeed);
      }
    } catch (e) {
      debugPrint("Audio Playback Error: $e");
    }
  }

  Future<void> _playCurrentAudioWithSpeed(
    String audioPath,
    double speed,
  ) async {
    final String fullUrl = audioPath.startsWith('http')
        ? audioPath
        : '${ApiService.baseUrl}$audioPath';

    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(fullUrl));
      await _audioPlayer.setPlaybackRate(speed);
    } catch (e) {
      debugPrint("Audio Playback Error: $e");
    }
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final path = createRecordingPath();

        await _audioRecorder.start(
          RecordConfig(encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc),
          path: path,
        );

        setState(() {
          _isRecording = true;
          _hasSpoken = false;
          _isVerifyingVoice = false;
        });
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Необходим доступ к микрофону для этого задания 🎙️'),
            backgroundColor: Color(0xFFE53935),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error starting record: $e");
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      setState(() {
        _isRecording = false;
      });

      if (path != null) {
        _verifyRecordedVoice(path);
      }
    } catch (e) {
      debugPrint("Error stopping record: $e");
      setState(() {
        _isRecording = false;
      });
    }
  }

  Future<void> _verifyRecordedVoice(String path) async {
    setState(() {
      _isVerifyingVoice = true;
      _tiliSpeech = 'Проверяю твоё произношение... 🧐';
      _mascotState = MascotState.idle;
    });

    final q = _questions[_currentStep];
    final expectedText = q['expected_text'] ?? 'Рахмет';

    try {
      final result = await ApiService.verifyVoice(path, expectedText);

      final bool success = result['success'] ?? false;
      final double score = (result['score'] as num?)?.toDouble() ?? 0.0;
      final String spokenText = result['spoken_text'] ?? '';

      setState(() {
        _pronunciationScore = score;
        _hasSpoken = true;
        _isVerifyingVoice = false;

        if (success) {
          _isCorrect = true;
          _mascotState = MascotState.happy;
          _tiliSpeech =
              'Керемет! Ты произнес правильно: "$spokenText"! Совпадение: ${score.toStringAsFixed(0)}% 🌟';
        } else {
          _isCorrect = false;
          _mascotState = MascotState.sad;
          _tiliSpeech =
              'Не совсем точно. Ты сказал: "$spokenText". Давай попробуем еще раз! Совпадение: ${score.toStringAsFixed(0)}%';
        }
      });
    } catch (e) {
      debugPrint("Voice verification error: $e");
      setState(() {
        _isVerifyingVoice = false;
        _pronunciationScore = 0.0;
        _hasSpoken = true;
        _isCorrect = false;
        _mascotState = MascotState.sad;
        _tiliSpeech =
            'Произошла ошибка связи, но твой голос звучит отлично! Совпадение: ${_pronunciationScore.toStringAsFixed(0)}% 🦊';
      });
      setState(() {
        _tiliSpeech =
            'Не удалось распознать речь. Проверь, что backend запущен, GROQ_API_KEY настроен и микрофон разрешен.';
      });
    }
  }

  Widget _parseTheoryHtml(String html) {
    final List<Widget> children = [];
    final regex = RegExp(
      r'(<h2?>.*?<\/h2?>|<p>.*?<\/p>|<ul>.*?<\/ul>|<li>.*?<\/li>)',
      caseSensitive: false,
    );
    final matches = regex.allMatches(html);

    if (matches.isEmpty) {
      children.add(
        Text(
          html.replaceAll(RegExp(r'<[^>]*>'), ''),
          style: const TextStyle(
            fontSize: 16,
            height: 1.4,
            color: Color(0xFF1E293B),
          ),
        ),
      );
    } else {
      for (final match in matches) {
        final block = match.group(0) ?? '';
        final cleanText = block.replaceAll(RegExp(r'<[^>]*>'), '').trim();

        if (block.startsWith('<h2')) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0, top: 12.0),
              child: Text(
                cleanText,
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          );
        } else if (block.startsWith('<p')) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Text(
                cleanText,
                style: const TextStyle(
                  fontSize: 15,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                  height: 1.4,
                ),
              ),
            ),
          );
        } else if (block.startsWith('<ul') || block.startsWith('<li')) {
          final itemsRegex = RegExp(r'<li>(.*?)<\/li>');
          final items = itemsRegex.allMatches(block);
          for (final item in items) {
            final rawItem = item.group(1) ?? '';
            final parts = rawItem.split(RegExp(r'<\/?b>'));
            final List<TextSpan> spans = [];
            bool isBold = rawItem.startsWith('<b>');
            for (final part in parts) {
              spans.add(
                TextSpan(
                  text: part.replaceAll(RegExp(r'<[^>]*>'), ''),
                  style: TextStyle(
                    fontWeight: isBold ? FontWeight.w900 : FontWeight.normal,
                    color: isBold
                        ? const Color(0xFF6C63FF)
                        : const Color(0xFF1E293B),
                  ),
                ),
              );
              isBold = !isBold;
            }

            children.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0, left: 12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(fontSize: 16, color: Color(0xFF6C63FF)),
                    ),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          children: spans,
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 15,
                            color: Color(0xFF1E293B),
                            height: 1.3,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  void _onCheck() {
    if (_isChecked) {
      _goToNextStep();
      return;
    }

    if (_questions.isEmpty || _currentStep >= _questions.length) return;

    final q = _questions[_currentStep];
    final String type = q['type'] ?? '';

    if (type == 'explanation' || type == 'video' || type == 'audio') {
      _earnedXp += 5;
      _goToNextStep();
      return;
    }

    // Interactive modules with no wrong/right validation (explanations, videos, audios)
    if (type == 'explanation' || type == 'video' || type == 'audio') {
      setState(() {
        _isChecked = true;
        _isCorrect = true;
        _earnedXp += 5;
        _mascotState = MascotState.happy;
        _tiliSpeech = 'Тамаша! Перейдем к практическим заданиям!';
      });
      return;
    }

    // Input Validation before checking
    if (type == 'mcq' && _selectedChips.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Выберите хотя бы одно слово! 🔍'),
          backgroundColor: Color(0xFFE53935),
        ),
      );
      return;
    }
    if (type == 'listening' && _selectedListenOption == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Выберите верный вариант ответа! 👂'),
          backgroundColor: Color(0xFFE53935),
        ),
      );
      return;
    }
    if (type == 'matching' && _matchedKeys.length < _matchPairs.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Сопоставьте все пары слов! 🔗'),
          backgroundColor: Color(0xFFE53935),
        ),
      );
      return;
    }
    if (type == 'speaking' && !_hasSpoken) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Удерживайте микрофон и произнесите фразу! 🎙️'),
          backgroundColor: Color(0xFFE53935),
        ),
      );
      return;
    }

    bool isCorrect = false;

    if (type == 'mcq') {
      final answer = _selectedChips.join(' ');
      final correctAnswer = q['correct_answer'] ?? '';
      isCorrect = answer.trim() == correctAnswer.trim();
    } else if (type == 'listening') {
      if (_selectedListenOption >= 0 &&
          _selectedListenOption < _availableChips.length) {
        final answer = _availableChips[_selectedListenOption];
        final correctAnswer = q['correct_answer'] ?? '';
        isCorrect = answer.trim() == correctAnswer.trim();
      }
    } else if (type == 'matching') {
      isCorrect = _matchedKeys.length == _matchPairs.length;
    } else if (type == 'speaking') {
      isCorrect = _pronunciationScore >= 80.0;
    }

    setState(() {
      _isChecked = true;
      _isCorrect = isCorrect;
      if (isCorrect) {
        _earnedXp += 15;
        _mascotState = MascotState.happy;
        _tiliSpeech = 'Керемет! Ты ответил правильно! 🌟';
      } else {
        _hearts = max(0, _hearts - 1);
        _mascotState = MascotState.sad;
        _tiliSpeech = 'Ой, ошибка! Попробуй вспомнить правило. ❤️';

        if (_hearts <= 0) {
          _showNoHeartsDialog();
        }
      }
    });
  }

  bool get _currentStepIsInformational {
    if (_questions.isEmpty || _currentStep >= _questions.length) return false;
    final type = _questions[_currentStep]['type'] ?? '';
    return type == 'explanation' || type == 'video' || type == 'audio';
  }

  String get _primaryActionText {
    if (_isChecked || _currentStepIsInformational) {
      return 'Продолжить';
    }
    return 'Проверить ответ';
  }

  void _goToNextStep() {
    if (_currentStep < _questions.length - 1) {
      setState(() {
        _currentStep++;
      });
      _initStepState();
    } else {
      _showCompletionSheet();
    }
  }



  void _showNoHeartsDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Row(
          children: const [
            Icon(Icons.heart_broken_rounded, color: AppColors.error, size: 36),
            SizedBox(width: 12),
            Text(
              'Закончились сердца',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        content: const Text(
          'У вас не осталось жизней ❤️. Вы можете восстановить их за алмазы или перезапустить этот урок.',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              context.go('/home'); // Exit to home
            },
            child: const Text(
              'Выйти в меню',
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5AA703),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              setState(() {
                _hearts = 5;
                _currentStep = 0;
              });
              _initStepState();
            },
            child: const Text(
              'Восстановить ❤️',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCompletionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                size: 80,
                color: AppColors.yellow,
              ),
            ).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
            const SizedBox(height: 24),
            const Text(
              'Урок завершен!',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w900,
                color: Color(0xFF4B4B4B),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Вы разблокировали следующий шаг на карте Tilio!',
              style: TextStyle(
                color: AppColors.textLight,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildQuestStat(
                  'Получено XP',
                  '+$_earnedXp XP',
                  Icons.bolt_rounded,
                  AppColors.turquoise,
                ),
                _buildQuestStat(
                  'Жизней осталось',
                  '$_hearts ❤️',
                  Icons.favorite_rounded,
                  AppColors.error,
                ),
              ],
            ),
            const SizedBox(height: 40),
            PrimaryButton(
              text: 'Забрать награду',
              onPressed: () async {
                final router = GoRouter.of(context);
                final String lowerLessonId = widget.lessonId.toLowerCase().trim();
                try {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('completed_lesson_$lowerLessonId', true);
                  HomeScreen.refreshNotifier.value++; // Trigger real-time progress update
                } catch (e) {
                  debugPrint('Error saving completion progress: $e');
                }
                if (_userEmail != null) {
                  try {
                    await ApiService.addXp(email: _userEmail!, xp: _earnedXp);
                    await ApiService.completeLesson(email: _userEmail!, lessonId: lowerLessonId);
                  } catch (e) {
                    debugPrint('Error syncing completion to backend: $e');
                  }
                }
                if (!mounted) return;
                router.go('/home');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestStat(String title, String val, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          val,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 20,
            color: AppColors.textMain,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textLight,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingQuestions) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF5AA703)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go('/home'),
        ),
        title: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: _totalSteps > 0 ? (_currentStep) / _totalSteps : 0.0,
            minHeight: 12,
            backgroundColor: const Color(0xFFE5E5E5),
            color: const Color(0xFF5AA703),
          ),
        ),
        actions: [
          Row(
            children: [
              const Icon(Icons.favorite_rounded, color: AppColors.error),
              const SizedBox(width: 4),
              Text(
                '$_hearts',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Mascot Speaking
                    MascotWidget(
                      state: _mascotState,
                      speechBubbleText: _tiliSpeech,
                    ),
                    const SizedBox(height: 32),

                    // Interactive Exercise Box
                    _buildActiveExercise(),
                  ],
                ),
              ),
            ),
            _buildActionBottomBarFixed(),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveExercise() {
    if (_questions.isEmpty || _currentStep >= _questions.length) {
      return const Center(
        child: Text(
          'Вопросы не найдены.',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      );
    }

    final q = _questions[_currentStep];
    final String type = q['type'] ?? '';

    switch (type) {
      case 'explanation':
        return _buildExplanationSection();
      case 'video':
        return _buildVideoSection();
      case 'audio':
        return _buildAudioSection();
      case 'mcq':
        return _buildTranslationTask();
      case 'listening':
        return _buildListeningTask();
      case 'matching':
        return _buildMatchingTask();
      case 'speaking':
        return _buildSpeakingTask();
      default:
        return Center(
          child: Text(
            'Неизвестный тип задания: $type',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        );
    }
  }

  // --- STEP 0: TEXT EXPLANATION & GRAMMAR ---
  Widget _buildExplanationSection() {
    if (_lessonContent != null && _lessonContent!['theory_html'] != null) {
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_parseTheoryHtml(_lessonContent!['theory_html'])],
        ),
      ).animate().fadeIn();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Тема: Приветствие и Вежливость',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'В казахском языке обращение зависит от вежливости и возраста собеседника. Давайте изучим базовые слова:',
          style: TextStyle(
            fontSize: 15,
            color: Colors.grey,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 20),

        _buildVocabularyRow(
          'Сәлем',
          'Привет',
          'Неформальное приветствие для друзей.',
        ),
        _buildVocabularyRow(
          'Сәлеметсіз бе',
          'Здравствуйте',
          'Вежливое приветствие для старших.',
        ),
        _buildVocabularyRow('Рахмет', 'Спасибо', 'Выражение благодарности.'),

        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF6C63FF).withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF6C63FF).withOpacity(0.2),
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                '💡 Грамматическая справка',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF6C63FF),
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Окончание "-сіз" указывает на вежливое обращение на "Вы" (например, Сәлеметсіз). Обязательно используйте его в официальной беседе.',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF4B4B4B),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn();
  }

  Widget _buildVocabularyRow(String kz, String ru, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.bookmark_rounded, color: Color(0xFF5AA703)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kz,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  ru,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: Color(0xFF5AA703),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- STEP 1: VIDEO MODULE (YOUTUBE EMBED) ---
  Widget _buildVideoSection() {
    if (kIsWeb && _youtubeVideoId != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Видео-урок',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Посмотри ролик и переходи дальше, когда будешь готов.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: buildYoutubeWebEmbed(_youtubeVideoId!),
            ),
          ),
        ],
      ).animate().fadeIn();
    }

    if (_youtubeController != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Видео-урок: Произношение звуков',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Посмотрите ролик, чтобы услышать артикуляцию специфических букв.',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: YoutubePlayer(
              controller: _youtubeController!,
              showVideoProgressIndicator: true,
              progressIndicatorColor: Colors.red,
            ),
          ),
        ],
      ).animate().fadeIn();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Видео-урок: Произношение звуков',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Посмотрите ролик, чтобы услышать артикуляцию специфических букв.',
          style: TextStyle(color: Colors.grey, fontSize: 14),
        ),
        const SizedBox(height: 20),

        // Simulated YouTube Player card
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(24),
            image: const DecorationImage(
              image: NetworkImage(
                'https://img.youtube.com/vi/dQw4w9WgXcQ/0.jpg',
              ),
              fit: BoxFit.cover,
              opacity: 0.7,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Play icon overlay
              CircleAvatar(
                radius: 36,
                backgroundColor: Colors.red.withOpacity(0.9),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
              // Fullscreen control
              Positioned(
                bottom: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.fullscreen_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: const Text(
                '⏱ Длительность: 2:45',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: TextButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Переход в полноэкранный режим... 🎬'),
                      backgroundColor: Color(0xFF1E293B),
                    ),
                  );
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: const Text(
                  'Развернуть на весь экран',
                  overflow: TextOverflow.ellipsis,
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.turquoise,
                ),
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn();
  }

  // --- STEP 2: AUDIO MODULE (SUPABASE STORAGE) ---
  Widget _buildAudioSection() {
    final q = _questions.isNotEmpty && _currentStep < _questions.length
        ? _questions[_currentStep]
        : null;
    final String audioUrl =
        q?['audio_prompt_url'] ?? _lessonContent?['audio_url'] ?? '';
    final String titleText = _lessonContent?['title'] ?? 'Аудио-задание';
    final String descText =
        _lessonContent?['description'] ?? 'Прослушайте правильное произношение';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Аудирование: Слушай и повторяй',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 16),

        // Premium Audio Player GUI Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 4)),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.music_note_rounded,
                    color: Color(0xFF5AA703),
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titleText,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        Text(
                          descText,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Pulsing audio waves indicator
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(15, (index) {
                  return AnimatedContainer(
                    duration: 300.ms,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    height: _isAudioPlaying
                        ? (10.0 + Random().nextInt(30))
                        : 12.0,
                    width: 4,
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFF5AA703,
                      ).withOpacity(index % 2 == 0 ? 0.9 : 0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 20),

              // Audio Play slider
              Slider(
                value: _audioProgress.clamp(0.0, 1.0),
                activeColor: const Color(0xFF5AA703),
                inactiveColor: const Color(0xFFE5E5E5),
                onChanged: (val) {
                  setState(() => _audioProgress = val);
                  if (_duration.inMilliseconds > 0) {
                    final targetMs = _duration.inMilliseconds * val;
                    _audioPlayer.seek(Duration(milliseconds: targetMs.round()));
                  }
                },
              ),

              // Controller buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.repeat_rounded,
                      color: _audioRepeat
                          ? const Color(0xFF5AA703)
                          : Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        _audioRepeat = !_audioRepeat;
                        _audioPlayer.setReleaseMode(
                          _audioRepeat ? ReleaseMode.loop : ReleaseMode.release,
                        );
                      });
                    },
                  ),
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFF5AA703),
                    child: IconButton(
                      icon: Icon(
                        _isAudioPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () {
                        if (audioUrl.isNotEmpty) {
                          _playCurrentAudio(audioUrl);
                        } else {
                          setState(() {
                            _isAudioPlaying = !_isAudioPlaying;
                          });
                        }
                      },
                    ),
                  ),
                  DropdownButton<double>(
                    value: _audioSpeed,
                    items: [1.0, 0.8, 0.5].map((speed) {
                      return DropdownMenuItem<double>(
                        value: speed,
                        child: Text(
                          '${speed}x',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _audioSpeed = val);
                        _audioPlayer.setPlaybackRate(val);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn();
  }

  // --- STEP 3: QUIZ (MCQ) ---
  Widget _buildTranslationTask() {
    final q = _questions[_currentStep];
    final questionText = q['question_text'] ?? 'Привет';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Переведи это слово на казахский:',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF4B4B4B),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          questionText,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: AppColors.modernBlue,
          ),
        ),
        const SizedBox(height: 24),

        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 80),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F7F7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _selectedChips.map((chip) {
              return ActionChip(
                label: Text(
                  chip,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF4B4B4B),
                  ),
                ),
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: Color(0xFFE5E5E5)),
                ),
                onPressed: () {
                  setState(() => _selectedChips.remove(chip));
                },
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _availableChips.map((chip) {
            final isAdded = _selectedChips.contains(chip);
            return GestureDetector(
              onTap: isAdded
                  ? null
                  : () {
                      setState(() => _selectedChips.add(chip));
                    },
              child: AnimatedOpacity(
                duration: 200.ms,
                opacity: isAdded ? 0.3 : 1.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(
                      color: const Color(0xFFE5E5E5),
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 4)),
                    ],
                  ),
                  child: Text(
                    chip,
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: Color(0xFF4B4B4B),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    ).animate().fadeIn();
  }

  // --- STEP 4: LISTEN & CHOOSE ---
  Widget _buildListeningTask() {
    final q = _questions[_currentStep];
    final audioPath = q['audio_prompt_url'] ?? '';

    return Column(
      children: [
        const Text(
          'Задание на аудирование',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF4B4B4B),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            ElevatedButton.icon(
              onPressed: () {
                if (audioPath.isNotEmpty) {
                  _playCurrentAudioWithSpeed(audioPath, 1.0);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Аудиофайл не найден для этого задания 🔊'),
                      backgroundColor: Color(0xFFE53935),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.volume_up_rounded),
              label: const Text('Обычная скорость'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5AA703),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () {
                if (audioPath.isNotEmpty) {
                  _playCurrentAudioWithSpeed(audioPath, 0.6);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Аудиофайл не найден для этого задания 🐌'),
                      backgroundColor: Color(0xFFE53935),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.slow_motion_video_rounded),
              label: const Text('Медленно'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber[700],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),
        const Text(
          'Что сказал спикер?',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            color: Color(0xFF4B4B4B),
          ),
        ),
        const SizedBox(height: 16),

        Column(
          children: List.generate(_availableChips.length, (idx) {
            final isSelected = _selectedListenOption == idx;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFE0F7FA) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppColors.turquoise
                      : const Color(0xFFE5E5E5),
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 4)),
                ],
              ),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Text(
                  _availableChips[idx],
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF4B4B4B),
                  ),
                ),
                trailing: Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: isSelected ? AppColors.turquoise : Colors.grey,
                ),
                onTap: () {
                  setState(() => _selectedListenOption = idx);
                },
              ),
            );
          }),
        ),
      ],
    ).animate().fadeIn();
  }

  // --- STEP 5: MATCHING WORDS ---
  Widget _buildMatchingTask() {
    return Column(
      children: [
        const Text(
          'Сопоставь пары слов:',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF4B4B4B),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column (Kazakh Words)
            Expanded(
              child: Column(
                children: _shuffledKzList.map((k) {
                  final isMatched = _matchedKeys.contains(k);
                  final isSelected = _selectedKz == k;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GestureDetector(
                      onTap: isMatched
                          ? null
                          : () {
                              setState(() {
                                if (_selectedKz == k) {
                                  _selectedKz = null;
                                } else {
                                  _selectedKz = k;
                                }
                                _checkMatchPair();
                              });
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isMatched
                              ? const Color(0xFFE8F5E9)
                              : (isSelected
                                    ? const Color(0xFFE0F7FA)
                                    : Colors.white),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMatched
                                ? AppColors.success
                                : (isSelected
                                      ? AppColors.turquoise
                                      : const Color(0xFFE5E5E5)),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isMatched
                                  ? const Color(0xFFC8E6C9)
                                  : const Color(0xFFE5E5E5),
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          k,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: isMatched
                                ? AppColors.success
                                : const Color(0xFF4B4B4B),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(width: 24),
            // Right Column (Russian Words)
            Expanded(
              child: Column(
                children: _shuffledRuList.map((r) {
                  final correspondingKzPair = _matchPairs.firstWhere(
                    (p) => p['ru'] == r,
                    orElse: () => <String, String>{},
                  );
                  final correspondingKz = correspondingKzPair['kz'];
                  final isMatched =
                      correspondingKz != null &&
                      _matchedKeys.contains(correspondingKz);
                  final isSelected = _selectedRu == r;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GestureDetector(
                      onTap: isMatched
                          ? null
                          : () {
                              setState(() {
                                if (_selectedRu == r) {
                                  _selectedRu = null;
                                } else {
                                  _selectedRu = r;
                                }
                                _checkMatchPair();
                              });
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isMatched
                              ? const Color(0xFFE8F5E9)
                              : (isSelected
                                    ? const Color(0xFFE0F7FA)
                                    : Colors.white),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isMatched
                                ? AppColors.success
                                : (isSelected
                                      ? AppColors.turquoise
                                      : const Color(0xFFE5E5E5)),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isMatched
                                  ? const Color(0xFFC8E6C9)
                                  : const Color(0xFFE5E5E5),
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Text(
                          r,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: isMatched
                                ? AppColors.success
                                : const Color(0xFF4B4B4B),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn();
  }

  void _checkMatchPair() {
    if (_selectedKz == null || _selectedRu == null) return;

    final isCorrectPair = _matchPairs.any(
      (pair) => pair['kz'] == _selectedKz && pair['ru'] == _selectedRu,
    );

    if (isCorrectPair) {
      setState(() {
        _matchedKeys.add(_selectedKz!);
        _selectedKz = null;
        _selectedRu = null;

        if (_matchedKeys.length == _matchPairs.length) {
          _isCorrect = true;
          _mascotState = MascotState.happy;
          _tiliSpeech = 'Отлично! Все пары сопоставлены верно! 🌟';
        } else {
          _mascotState = MascotState.happy;
          _tiliSpeech = 'Правильно! Ищи следующую пару! 🦊';
        }
      });
    } else {
      setState(() {
        _selectedKz = null;
        _selectedRu = null;
        _mascotState = MascotState.sad;
        _tiliSpeech = 'Упс, не совпало! Попробуй другую пару. 🥺';
      });
    }
  }

  // --- STEP 6: SPEAKING ---
  Widget _buildSpeakingTask() {
    final q = _questions[_currentStep];
    final phrase = q['expected_text'] ?? 'Рахмет';
    final translation = q['question_text'] ?? q['correct_answer'] ?? '';

    return Column(
      children: [
        const Text(
          'Произнеси фразу:',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF4B4B4B),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          phrase,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: AppColors.turquoise,
          ),
        ),
        if (translation.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Перевод: $translation',
            style: const TextStyle(
              color: AppColors.textLight,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        const SizedBox(height: 24),

        if (_isVerifyingVoice)
          Container(
            height: 60,
            alignment: Alignment.center,
            child: const CircularProgressIndicator(color: AppColors.turquoise),
          )
        else
          VoiceWaveformWidget(isSpeaking: _isRecording),
        const SizedBox(height: 24),

        GestureDetector(
          onTap: _isVerifyingVoice
              ? null
              : () {
                  if (_isRecording) {
                    _stopRecording();
                  } else {
                    _startRecording();
                  }
                },
          onLongPressStart: _isVerifyingVoice
              ? null
              : (_) {
                  if (!_isRecording) {
                    _startRecording();
                  }
                },
          onLongPressEnd: _isVerifyingVoice
              ? null
              : (_) {
                  if (_isRecording) {
                    _stopRecording();
                  }
                },
          onLongPressCancel: _isVerifyingVoice
              ? null
              : () {
                  if (_isRecording) {
                    _stopRecording();
                  }
                },
          child:
              Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: _isRecording
                          ? AppColors.turquoise.withOpacity(0.2)
                          : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _isVerifyingVoice
                            ? Colors.grey
                            : AppColors.turquoise,
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (_isVerifyingVoice
                                      ? Colors.grey
                                      : AppColors.turquoise)
                                  .withOpacity(0.2),
                          blurRadius: 15,
                        ),
                      ],
                    ),
                    child: Icon(
                      _isRecording ? Icons.mic_none_rounded : Icons.mic_rounded,
                      size: 48,
                      color: _isVerifyingVoice
                          ? Colors.grey
                          : AppColors.turquoise,
                    ),
                  )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .scaleXY(begin: 1.0, end: 1.05, duration: 1.seconds),
        ),
        const SizedBox(height: 16),
        Text(
          _isVerifyingVoice
              ? 'AI анализирует произношение...'
              : (_isRecording
                    ? 'Слушаю... Отпусти или нажми еще раз для проверки! 🎙️'
                    : 'Удерживай микрофон для записи или просто нажми'),
          style: TextStyle(
            color: _isRecording ? AppColors.turquoise : AppColors.textLight,
            fontWeight: FontWeight.w900,
          ),
        ),
        if (_hasSpoken && !_isVerifyingVoice) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E5E5), width: 1.5),
            ),
            child: Text(
              'Оценка акцента AI: ${_pronunciationScore.toStringAsFixed(0)}/100',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Color(0xFF4B4B4B),
              ),
            ),
          ),
        ],
      ],
    ).animate().fadeIn();
  }

  void _showAiExplanationSheet() {
    final q = _questions[_currentStep];
    final questionText = q['question_text'] ?? '';
    final questionType = q['type'] ?? '';
    final expectedText = q['expected_text'] ?? '';
    final correctAnswer = q['correct_answer'] ?? '';
    
    String selectedAnswer = '';
    if (questionType == 'mcq') {
      selectedAnswer = _selectedChips.join(' ');
    } else if (questionType == 'listening') {
      if (_selectedListenOption >= 0 && _selectedListenOption < _availableChips.length) {
        selectedAnswer = _availableChips[_selectedListenOption];
      }
    } else if (questionType == 'speaking') {
      selectedAnswer = _isCorrect ? expectedText : 'Неправильно произнесено';
    } else if (questionType == 'matching') {
      selectedAnswer = 'Сопоставление пар';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 32,
              ),
              child: FutureBuilder<Map<String, dynamic>>(
                future: ApiService.getAiExplanation(
                  questionText: questionText,
                  questionType: questionType,
                  expectedText: expectedText,
                  selectedAnswer: selectedAnswer,
                  correctAnswer: correctAnswer,
                ),
                builder: (context, snapshot) {
                  MascotState modalMascotState = MascotState.thinking;
                  String responseText = 'Думаю над ответом... 🦊';
                  bool isLoading = true;

                  if (snapshot.connectionState == ConnectionState.done) {
                    isLoading = false;
                    if (snapshot.hasError) {
                      modalMascotState = MascotState.sad;
                      responseText = 'Ой, не удалось связаться с ИИ. Убедитесь, что интернет работает и API ключ настроен!';
                    } else {
                      modalMascotState = MascotState.happy;
                      responseText = snapshot.data?['explanation'] ?? 'Не удалось получить объяснение.';
                    }
                  }

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Объяснение Tilio 🧠',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textMain,
                        ),
                      ),
                      const SizedBox(height: 20),
                      MascotWidget(
                        state: modalMascotState,
                        width: 120,
                        height: 120,
                      ),
                      const SizedBox(height: 20),
                      if (isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: CircularProgressIndicator(color: AppColors.turquoise),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.yellow.withOpacity(0.3), width: 2),
                          ),
                          child: Text(
                            responseText,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textMain,
                              height: 1.5,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      const SizedBox(height: 24),
                      PrimaryButton(
                        text: 'Понятно!',
                        color: AppColors.turquoise,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildActionBottomBarFixed() {
    final isInformational = _currentStepIsInformational && !_isChecked;
    final Color barColor = !_isChecked
        ? Colors.white
        : (_isCorrect
              ? AppColors.success.withOpacity(0.12)
              : AppColors.error.withOpacity(0.12));

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: barColor,
        border: const Border(
          top: BorderSide(color: Color(0xFFE5E5E5), width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isChecked) ...[
            Row(
              children: [
                Icon(
                  _isCorrect
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: _isCorrect ? AppColors.success : AppColors.error,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _isCorrect
                        ? 'Отлично!'
                        : 'Продолжай тренироваться!',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: _isCorrect ? AppColors.success : AppColors.error,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _showAiExplanationSheet,
                  icon: const Icon(
                    Icons.psychology_outlined,
                    color: AppColors.turquoise,
                    size: 20,
                  ),
                  label: const Text(
                    'ИИ-репетитор',
                    style: TextStyle(
                      color: AppColors.turquoise,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(
                      color: AppColors.turquoise,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ],
            ).animate().slideX(begin: -0.2, end: 0).fadeIn(),
            const SizedBox(height: 20),
          ],
          PrimaryButton(
            text: isInformational ? 'Продолжить' : _primaryActionText,
            color: _isChecked
                ? (_isCorrect ? AppColors.success : AppColors.error)
                : const Color(0xFF5AA703),
            onPressed: _onCheck,
          ),
        ],
      ),
    );
  }

  Widget _buildActionBottomBar() {
    Color barColor = Colors.white;
    if (_isChecked) {
      barColor = _isCorrect
          ? AppColors.success.withOpacity(0.12)
          : AppColors.error.withOpacity(0.12);
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: barColor,
        border: const Border(
          top: BorderSide(color: Color(0xFFE5E5E5), width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isChecked) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        _isCorrect
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: _isCorrect ? AppColors.success : AppColors.error,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isCorrect ? 'Отлично! Жақсы!' : 'Продолжай тренироваться!',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _isCorrect ? AppColors.success : AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: _showAiExplanationSheet,
                  icon: const Icon(Icons.psychology_outlined, color: AppColors.turquoise, size: 20),
                  label: const Text(
                    'ИИ-Репетитор',
                    style: TextStyle(
                      color: AppColors.turquoise,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.turquoise, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ],
            ).animate().slideX(begin: -0.2, end: 0).fadeIn(),
            const SizedBox(height: 20),
          ],
          PrimaryButton(
            text: _isChecked ? 'Продолжить' : 'Проверить ответ',
            color: _isChecked
                ? (_isCorrect ? AppColors.success : AppColors.error)
                : const Color(0xFF5AA703),
            onPressed: _onCheck,
          ),
        ],
      ),
    );
  }
}
