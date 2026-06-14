import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/widgets/mascot.dart';
import '../../core/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static final ValueNotifier<int> refreshNotifier = ValueNotifier<int>(0);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Stat values (could be fetched from user model in real app)
  int _streak = 4;
  int _diamonds = 957;
  int _stars = 15;
  String? _userEmail;

  // Active Lesson for Banner
  String _activeLessonId = 'a1_1';
  String _activeLessonTitle = 'Раздел 1: Сәлемдесу';
  String _activeLessonDesc = 'Приветствия и базовые фразы';

  // Level & Lesson database
  List<Map<String, dynamic>> _levels = [
    {
      'id': 'A1',
      'title': 'Уровень A1',
      'subtitle': 'Начинающий уровень: Первые шаги',
      'colorStart': const Color(0xFF2EC4B6), // Turquoise brand color
      'colorEnd': const Color(0xFF3A86FF), // Modern Blue brand color
      'activeNodeColor': const Color(0xFF2EC4B6),
      'activeNodeShadow': const Color(0xFF1E8C81),
      'lessons': [
        {
          'id': 'a1_1',
          'title': 'Приветствия и вежливость',
          'desc': 'Формы вежливости и базовые фразы',
          'category': 'Cafe',
          'icon': Icons.waving_hand_rounded,
          'status': 'active', // completed, active, locked
        },
        {
          'id': 'a1_2',
          'title': 'Моя семья',
          'desc': 'Рассказать о себе и близких',
          'category': 'Friends',
          'icon': Icons.face_retouching_natural_rounded,
          'status': 'locked',
        },
        {
          'id': 'a1_3',
          'title': 'Числа и цвета',
          'desc': 'Счет от 1 до 10 и основные цвета',
          'category': 'Numbers',
          'icon': Icons.pin_rounded,
          'status': 'locked',
        },
        {
          'id': 'a1_4',
          'title': 'Еда и напитки',
          'desc': 'Казахские национальные блюда и повседневная еда',
          'category': 'Food',
          'icon': Icons.restaurant_rounded,
          'status': 'locked',
        },
        {
          'id': 'a1_5',
          'title': 'Погода и дни',
          'desc': 'Описание погоды и планирование дней',
          'category': 'Daily',
          'icon': Icons.cloud_rounded,
          'status': 'locked',
        },
        {
          'id': 'a1_6',
          'title': 'Финальный тест A1',
          'desc': 'Закрепление уровня A1',
          'category': 'QuizA1',
          'icon': Icons.emoji_events_rounded,
          'status': 'locked',
          'isQuiz': true,
        },
      ],
      'mascotState': MascotState.happy,
      'mascotText': 'Сәлем! Ты отлично справляешься! 🦊',
      'mascotImage': 'assets/mascot_waving.png',
      'mascotIndex': 2, // place next to third node (Numbers)
      'mascotSide': 'right',
    },
    {
      'id': 'A2',
      'title': 'Уровень A2',
      'subtitle': 'Базовый уровень: Общение и город',
      'colorStart': const Color(0xFF6C63FF), // Violet brand color
      'colorEnd': const Color(0xFF3A86FF), // Modern Blue brand color
      'activeNodeColor': const Color(0xFF6C63FF),
      'activeNodeShadow': const Color(0xFF4A41C8),
      'lessons': [
        {
          'id': 'a2_1',
          'title': 'Жол жүру',
          'desc': 'Поездки по городу',
          'category': 'Taxi',
          'icon': Icons.local_taxi_rounded,
          'status': 'active',
        },
        {
          'id': 'a2_2',
          'title': 'Университет',
          'desc': 'Учеба и новые друзья',
          'category': 'University',
          'icon': Icons.school_rounded,
          'status': 'locked',
        },
        {
          'id': 'a2_3',
          'title': 'Тест A2',
          'desc': 'Закрепление уровня A2',
          'category': 'QuizA2',
          'icon': Icons.emoji_events_rounded,
          'status': 'locked',
          'isQuiz': true,
        },
      ],
      'mascotState': MascotState.thinking,
      'mascotText': 'Хм, а как будет "друг" на казахском? 🤔',
      'mascotImage': 'assets/mascot_pointing.png',
      'mascotIndex': 1, // place next to second node
      'mascotSide': 'left',
    },
    {
      'id': 'B1',
      'title': 'Уровень B1',
      'subtitle': 'Средний уровень: Свобода общения',
      'colorStart': const Color(0xFF5AA703), // Success green brand color
      'colorEnd': const Color(0xFF76C908),
      'activeNodeColor': const Color(0xFF5AA703),
      'activeNodeShadow': const Color(0xFF3B7102),
      'lessons': [
        {
          'id': 'b1_1',
          'title': 'Саяхат',
          'desc': 'Путешествия в степь и горы',
          'category': 'Travel',
          'icon': Icons.landscape_rounded,
          'status': 'active',
        },
        {
          'id': 'b1_2',
          'title': 'Жаргон',
          'desc': 'Молодежный сленг',
          'category': 'Slang',
          'icon': Icons.bolt_rounded,
          'status': 'locked',
        },
        {
          'id': 'b1_3',
          'title': 'Финал B1',
          'desc': 'Супер Тест уровня B1',
          'category': 'QuizB1',
          'icon': Icons.military_tech_rounded,
          'status': 'locked',
          'isQuiz': true,
        },
      ],
      'mascotState': MascotState.idle,
      'mascotText': 'Болашаққа қадам бас! ⚡',
      'mascotImage': 'assets/logo_mascot_tilio.png',
      'mascotIndex': 1, // place next to second node
      'mascotSide': 'right',
    },
    {
      'id': 'B2',
      'title': 'Уровень B2',
      'subtitle': 'Продвинутый: Технологии и Бизнес',
      'colorStart': const Color(0xFFFF9F1C), // Vibrant Orange
      'colorEnd': const Color(0xFFFFBF69),
      'activeNodeColor': const Color(0xFFFF9F1C),
      'activeNodeShadow': const Color(0xFFCC7A16),
      'lessons': [
        {
          'id': 'b2_1',
          'title': 'Бизнес',
          'desc': 'Деловое общение',
          'category': 'Business',
          'icon': Icons.business_center_rounded,
          'status': 'locked',
        },
        {
          'id': 'b2_2',
          'title': 'Технологии',
          'desc': 'IT и Инновации',
          'category': 'Tech',
          'icon': Icons.computer_rounded,
          'status': 'locked',
        },
        {
          'id': 'b2_3',
          'title': 'Финал B2',
          'desc': 'Супер Тест уровня B2',
          'category': 'QuizB2',
          'icon': Icons.stars_rounded,
          'status': 'locked',
          'isQuiz': true,
        },
      ],
      'mascotState': MascotState.happy,
      'mascotText': 'Нағыз маман! 🚀',
      'mascotImage': 'assets/mascot_waving.png',
      'mascotIndex': 1,
      'mascotSide': 'left',
    },
  ];

  @override
  void initState() {
    super.initState();
    HomeScreen.refreshNotifier.addListener(_loadDynamicLessons);
    _loadDynamicLessons();
  }

  @override
  void dispose() {
    HomeScreen.refreshNotifier.removeListener(_loadDynamicLessons);
    super.dispose();
  }

  Future<void> _loadDynamicLessons() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Get user email
    final email = prefs.getString('user_email');
    if (email != _userEmail) {
      setState(() {
        _userEmail = email;
      });
    }

    List<String> allLessonIds = [
      'a1_1', 'a1_2', 'a1_3', 'a1_4', 'a1_5', 'a1_6', // A1
      'a2_1', 'a2_2', 'a2_3', // A2
      'b1_1', 'b1_2', 'b1_3', // B1
      'b2_1', 'b2_2', 'b2_3', // B2
    ];

    // Load local progress first (offline-first)
    final Map<String, bool> completedMap = {};
    for (final id in allLessonIds) {
      completedMap[id] = prefs.getBool('completed_lesson_$id') ?? false;
    }

    final int startingLevel = prefs.getInt('starting_level') ?? 0;
    
    // Auto-complete previous levels based on starting_level
    if (startingLevel >= 1) { // Intermediate: Auto-complete A1
      for (int i = 0; i <= 5; i++) completedMap[allLessonIds[i]] = true;
    }
    if (startingLevel >= 2) { // Advanced: Auto-complete A1 + A2
      for (int i = 0; i <= 8; i++) completedMap[allLessonIds[i]] = true;
    }

    // Helper to compute statusMap from completedMap (strictly sequential across levels!)
    Map<String, String> computeStatuses(Map<String, bool> compMap) {
      final Map<String, String> statuses = {};
      for (int i = 0; i < allLessonIds.length; i++) {
        final currentId = allLessonIds[i];
        if (compMap[currentId] == true) {
          statuses[currentId] = 'completed';
        } else {
          if (i == 0) {
            // Very first lesson is always active
            statuses[currentId] = 'active';
          } else {
            final prevId = allLessonIds[i - 1];
            if (compMap[prevId] == true) {
              statuses[currentId] = 'active';
            } else {
              statuses[currentId] = 'locked';
            }
          }
        }
      }
      return statuses;
    }

    Map<String, String> statusMap = computeStatuses(completedMap);

    // Step 1: Update UI with offline/local lessons and calculated statuses IMMEDIATELY.
    setState(() {
      for (final level in _levels) {
        final lessons = level['lessons'] as List<dynamic>;
        for (final lesson in lessons) {
          final id = (lesson['id'] as String).toLowerCase().trim();
          if (statusMap.containsKey(id)) {
            lesson['status'] = statusMap[id];
          }
        }
      }
      _updateActiveLessonBanner();
    });

    // Step 2: Sync with backend: fetch completed lessons & profile statistics
    if (email != null && email.isNotEmpty) {
      try {
        final serverCompleted = await ApiService.fetchCompletedLessons(email);
        bool hasNewCompletions = false;

        for (final dynamic item in serverCompleted) {
          final String lessonId = item.toString().toLowerCase().trim();
          if (allLessonIds.contains(lessonId) &&
              completedMap[lessonId] != true) {
            completedMap[lessonId] = true;
            await prefs.setBool('completed_lesson_$lessonId', true);
            hasNewCompletions = true;
          }
        }

        final profile = await ApiService.getProfile(email);
        final user = profile['user'] ?? {};
        final int xp = user['xp'] ?? 0;
        final int streak = user['streak'] ?? 0;

        setState(() {
          _streak = streak;
          _diamonds = xp * 4 + 150;
          _stars = xp ~/ 15;

          if (hasNewCompletions) {
            statusMap = computeStatuses(completedMap);
            for (final level in _levels) {
              final lessons = level['lessons'] as List<dynamic>;
              for (final lesson in lessons) {
                final id = (lesson['id'] as String).toLowerCase().trim();
                if (statusMap.containsKey(id)) {
                  lesson['status'] = statusMap[id];
                }
              }
            }
            _updateActiveLessonBanner();
          }
        });
      } catch (e) {
        debugPrint("Error syncing user progress and profile stats: $e");
      }
    }

    // Step 3: Try to fetch fresh data from the server. If it succeeds, merge it without losing the computed statuses.
    try {
      final a1Lessons = await ApiService.fetchLessons('A1');
      final a2Lessons = await ApiService.fetchLessons('A2');
      final b1Lessons = await ApiService.fetchLessons('B1');
      final b2Lessons = await ApiService.fetchLessons('B2');

      final newAllLessonIds = [
        ...a1Lessons.map((l) => (l['id'] ?? '').toString().toLowerCase().trim()),
        ...a2Lessons.map((l) => (l['id'] ?? '').toString().toLowerCase().trim()),
        ...b1Lessons.map((l) => (l['id'] ?? '').toString().toLowerCase().trim()),
        ...b2Lessons.map((l) => (l['id'] ?? '').toString().toLowerCase().trim()),
      ].where((id) => id.isNotEmpty).toList();

      if (newAllLessonIds.isNotEmpty) {
        allLessonIds = newAllLessonIds;
        statusMap = computeStatuses(completedMap);
      }

      setState(() {
        if (a1Lessons.isNotEmpty) {
          _levels[0]['lessons'] = a1Lessons.map((l) {
            final String category = l['category'] ?? '';
            final String id = (l['id'] ?? '').toString().toLowerCase().trim();
            final status = statusMap[id] ?? 'locked';
            return {
              'id': id,
              'title': l['title'],
              'desc': l['description'] ?? '',
              'category': category,
              'icon': _getIconForName(l['icon_name'] ?? ''),
              'status': status,
              'isQuiz': category.contains('Quiz'),
            };
          }).toList();
        }

        if (a2Lessons.isNotEmpty) {
          _levels[1]['lessons'] = a2Lessons.map((l) {
            final String category = l['category'] ?? '';
            final String id = (l['id'] ?? '').toString().toLowerCase().trim();
            final status = statusMap[id] ?? 'locked';
            return {
              'id': id,
              'title': l['title'],
              'desc': l['description'] ?? '',
              'category': category,
              'icon': _getIconForName(l['icon_name'] ?? ''),
              'status': status,
              'isQuiz': category.contains('Quiz'),
            };
          }).toList();
        }

        if (b1Lessons.isNotEmpty) {
          _levels[2]['lessons'] = b1Lessons.map((l) {
            final String category = l['category'] ?? '';
            final String id = (l['id'] ?? '').toString().toLowerCase().trim();
            final status = statusMap[id] ?? 'locked';
            return {
              'id': id,
              'title': l['title'],
              'desc': l['description'] ?? '',
              'category': category,
              'icon': _getIconForName(l['icon_name'] ?? ''),
              'status': status,
              'isQuiz': category.contains('Quiz'),
            };
          }).toList();
        }

        if (b2Lessons.isNotEmpty && _levels.length > 3) {
          _levels[3]['lessons'] = b2Lessons.map((l) {
            final String category = l['category'] ?? '';
            final String id = (l['id'] ?? '').toString().toLowerCase().trim();
            final status = statusMap[id] ?? 'locked';
            return {
              'id': id,
              'title': l['title'],
              'desc': l['description'] ?? '',
              'category': category,
              'icon': _getIconForName(l['icon_name'] ?? ''),
              'status': status,
              'isQuiz': category.contains('Quiz'),
            };
          }).toList();
        }

        _updateActiveLessonBanner();
      });
    } catch (e) {
      debugPrint("Error loading dynamic lessons from server: $e");
    }
  }

  void _updateActiveLessonBanner() {
    String activeTitle = 'Раздел 1: Сәлемдесу';
    String activeDesc = 'Приветствия и базовые фразы';

    bool foundActive = false;
    for (final level in _levels) {
      final lessons = level['lessons'] as List<dynamic>;
      for (final lesson in lessons) {
        if (lesson['status'] == 'active') {
          _activeLessonId = lesson['id'] as String? ?? '';
          activeTitle = '${level['title']}: ${lesson['title']}';
          activeDesc = lesson['desc'];
          foundActive = true;
          break;
        }
      }
      if (foundActive) break;
    }

    if (!foundActive) {
      // Check if all lessons are completed. If so:
      bool allCompleted = true;
      for (final level in _levels) {
        final lessons = level['lessons'] as List<dynamic>;
        for (final lesson in lessons) {
          if (lesson['status'] != 'completed') {
            allCompleted = false;
            break;
          }
        }
      }
      if (allCompleted) {
        activeTitle = 'Курс завершен! 🎉';
        activeDesc = 'Вы прошли все уроки! Отличная работа!';
        _activeLessonId = '';
      }
    }

    _activeLessonTitle = activeTitle;
    _activeLessonDesc = activeDesc;
  }

  IconData _getIconForName(String name) {
    switch (name) {
      case 'Cafe':
      case 'waving_hand_rounded':
        return Icons.waving_hand_rounded;
      case 'Friends':
      case 'face_retouching_natural_rounded':
        return Icons.face_retouching_natural_rounded;
      case 'Numbers':
      case 'pin_rounded':
        return Icons.pin_rounded;
      case 'Food':
      case 'restaurant_rounded':
        return Icons.restaurant_rounded;
      case 'Daily':
      case 'cloud_rounded':
        return Icons.cloud_rounded;
      case 'Taxi':
      case 'local_taxi_rounded':
        return Icons.local_taxi_rounded;
      case 'University':
      case 'school_rounded':
        return Icons.school_rounded;
      case 'Travel':
      case 'landscape_rounded':
        return Icons.landscape_rounded;
      case 'Slang':
      case 'bolt_rounded':
        return Icons.bolt_rounded;
      case 'QuizA1':
      case 'QuizA2':
      case 'QuizB1':
      case 'emoji_events_rounded':
      case 'military_tech_rounded':
      default:
        return Icons.emoji_events_rounded;
    }
  }

  void _showInfoToast(String message, Color bgColor) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        backgroundColor: bgColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: Color(0xFFE5E5E5), width: 2.5),
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 12.0,
                vertical: 4.0,
              ),
              child: Row(
                children: [
                  const Spacer(),

                  // 3D Stats Row
                  _buildTopStat(
                    Icons.local_fire_department_rounded,
                    '$_streak',
                    const Color(0xFFFF9600),
                    const Color(0xFFE27A00),
                  ),
                  const SizedBox(width: 8),
                  _buildTopStat(
                    Icons.diamond_rounded,
                    '$_diamonds',
                    const Color(0xFF00C3FF),
                    const Color(0xFF00A2D6),
                  ),
                  const SizedBox(width: 8),
                  _buildTopStat(
                    Icons.star_rounded,
                    '$_stars',
                    const Color(0xFFFFC800),
                    const Color(0xFFD4A200),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // Welcome Section with Mascot
            _buildWelcomeHeader(),

            // Continue Lesson Banner
            _buildActiveLessonBanner(),

            // Daily Goal/Quest Card
            _buildDailyGoalCard(),

            const SizedBox(height: 10),

            // Vertical Tree
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _levels.length,
              itemBuilder: (context, levelIdx) {
                final level = _levels[levelIdx];
                return _buildLevelSection(level, levelIdx);
              },
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  // --- WELCOME HEADER SECTION WITH MASCOT ---
  Widget _buildWelcomeHeader() {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Қайырлы күн! 👋',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Давайте продолжим обучение!',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          // Premium animated Mascot widget
          const MascotWidget(state: MascotState.happy, width: 90, height: 90)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scaleXY(
                begin: 1.0,
                end: 1.08,
                duration: 1500.ms,
                curve: Curves.easeInOut,
              ),
        ],
      ),
    );
  }

  // --- FLOATING PATH LEVEL MASCOT ILLUSTRATION ---
  Widget _buildLevelMascot(Map<String, dynamic> level) {
    final MascotState state =
        level['mascotState'] as MascotState? ?? MascotState.idle;
    final String text = level['mascotText'] as String? ?? '';

    return SizedBox(
          width: 160,
          child: MascotWidget(
            state: state,
            speechBubbleText: text.isNotEmpty ? text : null,
            width: 160,
            height: 160,
          ),
        )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .slideY(
          begin: 0.05,
          end: -0.05,
          duration: 1500.ms,
          curve: Curves.easeInOut,
        );
  }

  // --- LESSON REVIEW BOTTOM SHEET (COMPLETED NODES) ---
  void _showLessonReviewSheet(BuildContext context, Map<String, dynamic> lesson) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.35),
      isScrollControlled: true,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(32),
              topRight: Radius.circular(32),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 20,
                offset: Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Beautiful pull bar
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E5E5),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 20),

              // Title and category icon
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF9DB),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFFE082), width: 2),
                    ),
                    child: Icon(
                      lesson['icon'] as IconData? ?? Icons.star_rounded,
                      color: const Color(0xFFFFB300),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lesson['title'] as String? ?? 'Урок пройден',
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lesson['desc'] as String? ?? '',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Premium stats board (how they passed last time)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
                ),
                child: Column(
                  children: [
                    const Text(
                      'РЕЗУЛЬТАТ ПРОШЛОГО ПРОХОЖДЕНИЯ',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildSheetStat(Icons.bolt, '+15 XP', const Color(0xFFFF9600)),
                        _buildSheetStat(Icons.check_circle_rounded, '100% Точность', const Color(0xFF5AA703)),
                        _buildSheetStat(Icons.timer, '2:15 мин', const Color(0xFF00C3FF)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  // Close Button
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE5E5E5), width: 2.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFE5E5E5),
                              offset: Offset(0, 3.5),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Назад',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            color: Color(0xFF4B4B4B),
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Start Again Button
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/lesson/${lesson['id']}');
                      },
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF5AA703),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFF3B7102),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Пройти еще раз!',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSheetStat(IconData icon, String val, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(height: 6),
        Text(
          val,
          style: const TextStyle(
            fontFamily: 'Nunito',
            color: Color(0xFF1E293B),
            fontWeight: FontWeight.w900,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  // --- STAT ITEMS IN APP BAR ---
  Widget _buildTopStat(
    IconData icon,
    String val,
    Color color,
    Color shadowColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2.5),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withOpacity(0.25),
            offset: const Offset(0, 3.5),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              val,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Nunito',
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- ACTIVE LESSON BANNER ---
  Widget _buildActiveLessonBanner() {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 10),
      child:
          Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5AA703), Color(0xFF76C908)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFF3B7102), offset: Offset(0, 6)),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _activeLessonId.isNotEmpty
                        ? () {
                            context.push('/lesson/$_activeLessonId');
                          }
                        : null,
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'АКТИВНЫЙ УРОК'.toUpperCase(),
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _activeLessonTitle,
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 20,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _activeLessonDesc,
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Container(
                            height: 52,
                            width: 52,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.description,
                              color: Color(0xFF5AA703),
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .slideY(
                begin: 0,
                end: -0.015,
                duration: 2000.ms,
                curve: Curves.easeInOut,
              ),
    );
  }

  // --- DAILY GOAL CARD ---
  Widget _buildDailyGoalCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child:
          Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 4)),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.bolt,
                                color: Color(0xFFFF9600),
                                size: 20,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'ЦЕЛЬ НА СЕГОДНЯ',
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Наберите еще 15 XP сегодня',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              color: Color(0xFF4B4B4B),
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: const LinearProgressIndicator(
                                    value: 0.7,
                                    backgroundColor: Color(0xFFE5E5E5),
                                    color: Color(0xFFFF9600),
                                    minHeight: 10,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                '35/50 XP',
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Color(0xFF4B4B4B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .slideY(
                begin: 0,
                end: 0.012,
                duration: 2500.ms,
                curve: Curves.easeInOut,
              ),
    );
  }

  // --- LEVEL SECTION ---
  Widget _buildLevelSection(Map<String, dynamic> level, int levelIdx) {
    final title = level['title'] as String;
    final subtitle = level['subtitle'] as String;
    final colorStart = level['colorStart'] as Color;
    final colorEnd = level['colorEnd'] as Color;
    final lessons = level['lessons'] as List<dynamic>;

    final completedCount = lessons
        .where((l) => l['status'] == 'completed')
        .length;
    final totalCount = lessons.length;

    return Column(
      children: [
        // Level Header Banner
        Padding(
          padding: const EdgeInsets.only(
            left: 20,
            right: 20,
            top: 30,
            bottom: 20,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colorStart, colorEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: colorStart.withAlpha((0.6 * 255).round()),
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white70,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Glassmorphic Progress Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.3),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '$completedCount/$totalCount',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Path Nodes & Mascots inside (background is now global, so just the ListView)
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: lessons.length,
          itemBuilder: (context, index) {
            final lesson = lessons[index];
            final String status =
                lesson['status'] as String; // completed, active, locked
            final bool isQuiz = lesson['isQuiz'] == true;

            // S-Curve Zig Zag coordinates
            // 0: center, 1: left, 2: center, 3: right
            double offset = 0;
            if (index % 4 == 1) {
              offset = -60;
            } else if (index % 4 == 3) {
              offset = 60;
            }

            final bool showMascot = level['mascotIndex'] == index;
            final mascotSide = level['mascotSide'] as String;

            return LayoutBuilder(
              builder: (context, constraints) {
                final double maxAllowedOffset = math.min(
                  60.0,
                  constraints.maxWidth * 0.18,
                );
                final double dx = offset == 0
                    ? 0
                    : (offset < 0
                          ? -maxAllowedOffset
                          : maxAllowedOffset);

                double nextDx = 0;
                if (index < lessons.length - 1) {
                  final double nextOffset = _getNodeOffset(index + 1);
                  nextDx = nextOffset == 0
                      ? 0
                      : (nextOffset < 0
                            ? -maxAllowedOffset
                            : maxAllowedOffset);
                }

                // Always place mascot opposite the node's x-shift to avoid overlap
                String actualMascotSide;
                if (dx < 0) {
                  actualMascotSide = 'right';
                } else if (dx > 0) {
                  actualMascotSide = 'left';
                } else if (nextDx < 0) {
                  actualMascotSide = 'right';
                } else if (nextDx > 0) {
                  actualMascotSide = 'left';
                } else {
                  actualMascotSide = mascotSide;
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 26.0),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      // Winding 3D curved path connector
                      if (index < lessons.length - 1)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: PathConnectorPainter(
                              x1: dx,
                              x2: nextDx,
                              color: _getPathColor(
                                lessons[index + 1],
                                (level['activeNodeColor'] as Color?) ??
                                    const Color(0xFF2EC4B6),
                              ),
                            ),
                          ),
                        ),

                      // Tactile Node
                      Transform.translate(
                        offset: Offset(dx, 0),
                        child: _buildTactileNode(
                          lesson,
                          status,
                          isQuiz,
                          (level['activeNodeColor'] as Color?) ??
                              const Color(0xFF5AA703),
                          (level['activeNodeShadow'] as Color?) ??
                              const Color(0xFF3B7102),
                        ),
                      ),

                      // Mascot
                      if (showMascot)
                        Positioned(
                          left: actualMascotSide == 'left' ? 24 : null,
                          right: actualMascotSide == 'right' ? 24 : null,
                          top: -20,
                          child: _buildLevelMascot(level),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  // --- TACTILE 3D BUTTON FOR COURSE NODE ---
  Widget _buildTactileNode(
    Map<String, dynamic> lesson,
    String status,
    bool isQuiz,
    Color activeColor,
    Color activeShadow,
  ) {
    Color baseColor;
    Color shadowColor;
    IconData icon = lesson['icon'] as IconData;
    bool isLocked = status == 'locked';
    bool isActive = status == 'active';
    bool isCompleted = status == 'completed';

    if (isLocked) {
      baseColor = const Color(0xFFE5E5E5);
      shadowColor = const Color(0xFFCCCCCC);
      icon = Icons.lock_rounded;
    } else if (isCompleted) {
      baseColor = const Color(0xFFFF9600); // tactile orange
      shadowColor = const Color(0xFFD67E00);
      // original icon is preserved
    } else {
      // Active Node (pulsing themed level color)
      baseColor = activeColor;
      shadowColor = activeShadow;
    }

    return GestureDetector(
      onTap: () {
        if (isLocked) {
          _showInfoToast(
            'Урок заблокирован! Пройди предыдущие уроки 🔒',
            Colors.grey.shade700,
          );
        } else {
          context.push('/lesson/${lesson['id']}');
        }
      },
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Pulse effect around active node
          if (isActive)
            Container(
                  width: 106,
                  height: 106,
                  decoration: BoxDecoration(
                    color: activeColor.withAlpha((0.2 * 255).round()),
                    shape: BoxShape.circle,
                  ),
                )
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(
                  begin: 1.0,
                  end: 1.25,
                  duration: 1000.ms,
                  curve: Curves.easeInOut,
                ),

          // 3D Shadow plate (bottom layer)
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              color: shadowColor,
              shape: BoxShape.circle,
            ),
            margin: const EdgeInsets.only(top: 8),
          ),

          // Main Button plate (top layer)
          Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
              color: baseColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: Icon(
              icon,
              color: isLocked ? Colors.grey.shade500 : Colors.white,
              size: 34,
            ),
          ),

          // Beautiful golden checkmark badge for completed nodes
          if (isCompleted)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFC800), // golden yellow
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFD6A200), offset: Offset(0, 2)),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),

          // Active 'START' speech bubble above node
          if (isActive)
            Positioned(
              top: -36,
              child:
                  Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: activeColor,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: activeShadow,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Text(
                          'СТАРТ!',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                            letterSpacing: 1.1,
                          ),
                        ),
                      )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .moveY(begin: 0, end: -6, duration: 800.ms),
            ),
        ],
      ),
    );
  }

  double _getNodeOffset(int idx) {
    if (idx % 4 == 1) return -60.0;
    if (idx % 4 == 3) return 60.0;
    return 0.0;
  }

  Color _getPathColor(Map<String, dynamic> nextLesson, Color activeColor) {
    final status = nextLesson['status'] as String? ?? 'locked';
    if (status == 'completed') {
      return const Color(0xFFFF9600); // completed path color (tactile orange)
    } else if (status == 'active') {
      return activeColor; // active path color
    }
    return const Color(0xFFE5E5E5); // locked path color
  }
}

// --- PREMIUM TACTILE WINDING ROAD CONNECTOR PAINTER ---
class PathConnectorPainter extends CustomPainter {
  final double x1;
  final double x2;
  final Color color;

  PathConnectorPainter({
    required this.x1,
    required this.x2,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double startY = 48.0;
    // vertical distance between centers is vertical padding (16*2) + height (86) + vertical margins
    // which equates to approx 118 pixels
    final double endY = size.height + 48.0;

    final path = Path();
    path.moveTo(size.width / 2 + x1, startY);

    // Cubic bezier curve for a perfect S-shaped winding road
    final double controlY1 = startY + (endY - startY) * 0.35;
    final double controlY2 = startY + (endY - startY) * 0.65;
    path.cubicTo(
      size.width / 2 + x1,
      controlY1,
      size.width / 2 + x2,
      controlY2,
      size.width / 2 + x2,
      endY,
    );

    // 1. Draw 3D bottom shadow for the road
    final shadowPaint = Paint()
      ..color = const Color(0xFFCCCCCC)
      ..strokeWidth = 14.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path.shift(const Offset(0, 5)), shadowPaint);

    // 2. Draw actual main road stroke
    final mainPaint = Paint()
      ..color = color
      ..strokeWidth = 14.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, mainPaint);

    // 3. Draw light glossy dashed midline for that authentic premium highway feel
    final midPaint = Paint()
      ..color = Colors.white.withOpacity(0.65)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Draw stylized dashed pattern over the road
    final pathMetrics = path.computeMetrics();
    for (final metric in pathMetrics) {
      double distance = 6.0;
      while (distance < metric.length - 6.0) {
        final extract = metric.extractPath(distance, distance + 8.0);
        canvas.drawPath(extract, midPaint);
        distance += 24.0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant PathConnectorPainter oldDelegate) {
    return oldDelegate.x1 != x1 ||
        oldDelegate.x2 != x2 ||
        oldDelegate.color != color;
  }
}

// --- SINGLE CONTINUOUS DASHBOARD BACKGROUND PAINTER ---
// Draws the ENTIRE screen background as one seamless, blended Kazakh landscape.
// No hard cuts. Steppe ➜ Canyon ➜ Mountains via smooth color+shape interpolation.
class DashboardContinuousBackgroundPainter extends CustomPainter {
  const DashboardContinuousBackgroundPainter();

  // Interpolate between two colors by t (0.0–1.0)
  static Color _lerpColor(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── PALETTE ─────────────────────────────────────────────────────────────
    // A1: teal-sky steppe
    const Color a1Sky    = Color(0xFFE8F8F7); // very light teal sky
    const Color a1Hill1  = Color(0xFFCDF2EE); // back rolling hill
    const Color a1Hill2  = Color(0xFFB0E8E2); // front rolling hill

    // A2: warm violet canyon
    const Color a2Sky    = Color(0xFFEEEBFF); // soft lavender sky
    const Color a2Cliff1 = Color(0xFFDDD5FF); // canyon wall back
    const Color a2Cliff2 = Color(0xFFCBC0FF); // canyon wall front

    // B1: cool green alpine
    const Color b1Sky    = Color(0xFFE5F6E8); // crisp alpine sky
    const Color b1Peak1  = Color(0xFFC8EDD0); // mountain back
    const Color b1Peak2  = Color(0xFFA8DDB5); // mountain front

    // ── SKY BACKGROUND: full-height gradient blending all 3 themes ──────────
    // 0%–35%: A1 steppe sky
    // 35%–65%: A2 canyon sky (transition zone)
    // 65%–100%: B1 alpine sky
    final Rect skyRect = Offset.zero & size;
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.20, 0.40, 0.60, 0.80, 1.0],
          colors: [
            a1Sky,
            a1Sky,
            a2Sky,
            a2Sky,
            b1Sky,
            b1Sky,
          ],
        ).createShader(skyRect),
    );

    // ── LAYER 1: A1 STEPPE — Soft continuous rolling hills (top 40% of screen) ──
    // Hill drawn as smooth wave scrolling left to right
    final hill1 = Path()
      ..moveTo(0, h * 0.28)
      ..cubicTo(w * 0.20, h * 0.18, w * 0.45, h * 0.34, w * 0.70, h * 0.24)
      ..cubicTo(w * 0.85, h * 0.18, w * 0.92, h * 0.30, w, h * 0.26)
      ..lineTo(w, h * 0.42)
      ..cubicTo(w * 0.80, h * 0.36, w * 0.55, h * 0.46, w * 0.30, h * 0.38)
      ..cubicTo(w * 0.12, h * 0.32, 0, h * 0.38, 0, h * 0.38)
      ..close();
    canvas.drawPath(hill1, Paint()..color = a1Hill1.withOpacity(0.55));

    final hill2 = Path()
      ..moveTo(0, h * 0.36)
      ..cubicTo(w * 0.15, h * 0.30, w * 0.38, h * 0.42, w * 0.60, h * 0.33)
      ..cubicTo(w * 0.78, h * 0.26, w * 0.90, h * 0.37, w, h * 0.34)
      ..lineTo(w, h * 0.52)
      ..cubicTo(w * 0.75, h * 0.46, w * 0.45, h * 0.56, w * 0.20, h * 0.50)
      ..cubicTo(w * 0.08, h * 0.46, 0, h * 0.48, 0, h * 0.48)
      ..close();
    canvas.drawPath(hill2, Paint()..color = a1Hill2.withOpacity(0.45));

    // Yurt silhouette (A1 area — top third)
    final yurtPaint = Paint()..color = a1Hill2.withOpacity(0.30);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.14, h * 0.40), width: w * 0.12, height: h * 0.06),
      math.pi, math.pi, true, yurtPaint,
    );
    final yurtWall = Path()
      ..moveTo(w * 0.08, h * 0.40)
      ..lineTo(w * 0.08, h * 0.43)
      ..lineTo(w * 0.20, h * 0.43)
      ..lineTo(w * 0.20, h * 0.40);
    canvas.drawPath(yurtWall, Paint()..color = a1Hill2.withOpacity(0.25)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Tulip shapes (scattered in steppe zone)
    void drawTulip(double x, double y, Color c, double opacity) {
      final p = Paint()..color = c.withOpacity(opacity);
      final stem = Path()..moveTo(x, y)..lineTo(x, y + h * 0.03);
      canvas.drawPath(stem, Paint()..color = c.withOpacity(opacity * 0.6)..style = PaintingStyle.stroke..strokeWidth = 1.2);
      final flower = Path()
        ..moveTo(x, y)
        ..cubicTo(x - 5, y - 8, x - 10, y - 4, x - 7, y + 2)
        ..lineTo(x, y)
        ..cubicTo(x + 5, y - 8, x + 10, y - 4, x + 7, y + 2)
        ..close();
      canvas.drawPath(flower, p);
    }
    drawTulip(w * 0.08, h * 0.44, a1Hill2, 0.28);
    drawTulip(w * 0.30, h * 0.48, a1Hill2, 0.22);
    drawTulip(w * 0.78, h * 0.50, a1Hill2, 0.20);

    // ── LAYER 2: A1→A2 BLEND ZONE — canyon walls emerge (35%–65%) ───────────
    final canyon1 = Path()
      ..moveTo(0, h * 0.50)
      ..lineTo(w * 0.18, h * 0.50)
      ..lineTo(w * 0.23, h * 0.59)
      ..lineTo(w * 0.40, h * 0.59)
      ..lineTo(w * 0.44, h * 0.48)
      ..lineTo(w * 0.65, h * 0.48)
      ..lineTo(w * 0.70, h * 0.62)
      ..lineTo(w, h * 0.62)
      ..lineTo(w, h * 0.75)
      ..cubicTo(w * 0.75, h * 0.68, w * 0.45, h * 0.72, w * 0.20, h * 0.68)
      ..cubicTo(w * 0.08, h * 0.65, 0, h * 0.68, 0, h * 0.68)
      ..close();
    canvas.drawPath(canyon1, Paint()..color = a2Cliff1.withOpacity(0.48));

    final canyon2 = Path()
      ..moveTo(0, h * 0.63)
      ..lineTo(w * 0.15, h * 0.63)
      ..lineTo(w * 0.20, h * 0.72)
      ..lineTo(w * 0.50, h * 0.72)
      ..lineTo(w * 0.55, h * 0.61)
      ..lineTo(w * 0.80, h * 0.61)
      ..lineTo(w * 0.84, h * 0.68)
      ..lineTo(w, h * 0.68)
      ..lineTo(w, h * 0.82)
      ..cubicTo(w * 0.70, h * 0.76, w * 0.40, h * 0.80, w * 0.15, h * 0.77)
      ..lineTo(0, h * 0.77)
      ..close();
    canvas.drawPath(canyon2, Paint()..color = a2Cliff2.withOpacity(0.40));

    // Eagle silhouette (A2 canyon zone — mid screen)
    final eaglePaint = Paint()..color = a2Cliff1.withOpacity(0.35);
    final eagle = Path()
      ..moveTo(w * 0.50, h * 0.54)
      ..cubicTo(w * 0.42, h * 0.48, w * 0.46, h * 0.53, w * 0.49, h * 0.54)
      ..lineTo(w * 0.50, h * 0.525)
      ..lineTo(w * 0.51, h * 0.54)
      ..cubicTo(w * 0.54, h * 0.53, w * 0.58, h * 0.48, w * 0.50, h * 0.54)
      ..close();
    canvas.drawPath(eagle, eaglePaint);

    // ── LAYER 3: B1 ALPINE — mountain peaks (65%–100%) ────────────────────
    final peak1 = Path()
      ..moveTo(0, h * 0.76)
      ..lineTo(w * 0.22, h * 0.62)
      ..lineTo(w * 0.42, h * 0.77)
      ..lineTo(w * 0.60, h * 0.58)
      ..lineTo(w * 0.78, h * 0.72)
      ..lineTo(w, h * 0.64)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(peak1, Paint()..color = b1Peak1.withOpacity(0.52));

    final peak2 = Path()
      ..moveTo(0, h * 0.86)
      ..lineTo(w * 0.14, h * 0.78)
      ..lineTo(w * 0.28, h * 0.88)
      ..lineTo(w * 0.46, h * 0.74)
      ..lineTo(w * 0.62, h * 0.84)
      ..lineTo(w * 0.80, h * 0.76)
      ..lineTo(w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(peak2, Paint()..color = b1Peak2.withOpacity(0.50));

    // Snow caps
    final snowPaint = Paint()..color = Colors.white.withOpacity(0.55);
    final snowPath1 = Path()
      ..moveTo(w * 0.22 - 12, h * 0.62 + 10)
      ..lineTo(w * 0.22, h * 0.62)
      ..lineTo(w * 0.22 + 12, h * 0.62 + 11)
      ..lineTo(w * 0.22 + 5, h * 0.64 + 4)
      ..lineTo(w * 0.22, h * 0.635 + 3)
      ..lineTo(w * 0.22 - 5, h * 0.64 + 4)
      ..close();
    canvas.drawPath(snowPath1, snowPaint);

    final snowPath2 = Path()
      ..moveTo(w * 0.60 - 16, h * 0.58 + 13)
      ..lineTo(w * 0.60, h * 0.58)
      ..lineTo(w * 0.60 + 16, h * 0.58 + 14)
      ..lineTo(w * 0.60 + 7, h * 0.61 + 5)
      ..lineTo(w * 0.60, h * 0.60 + 4)
      ..lineTo(w * 0.60 - 7, h * 0.61 + 5)
      ..close();
    canvas.drawPath(snowPath2, snowPaint);

    // Pine trees (B1 zone)
    final treePaint = Paint()..color = b1Peak2.withOpacity(0.38);
    void drawPine(double x, double y, double s) {
      final t = Path()
        ..moveTo(x, y)
        ..lineTo(x - 7 * s, y + 14 * s)
        ..lineTo(x - 3 * s, y + 14 * s)
        ..lineTo(x - 10 * s, y + 26 * s)
        ..lineTo(x - 5 * s, y + 26 * s)
        ..lineTo(x - 13 * s, y + 40 * s)
        ..lineTo(x + 13 * s, y + 40 * s)
        ..lineTo(x + 5 * s, y + 26 * s)
        ..lineTo(x + 10 * s, y + 26 * s)
        ..lineTo(x + 3 * s, y + 14 * s)
        ..lineTo(x + 7 * s, y + 14 * s)
        ..close();
      canvas.drawPath(t, treePaint);
    }
    drawPine(w * 0.05, h * 0.85, 0.70);
    drawPine(w * 0.09, h * 0.87, 0.55);
    drawPine(w * 0.88, h * 0.84, 0.78);
    drawPine(w * 0.93, h * 0.87, 0.58);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
