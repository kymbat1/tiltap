import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/widgets/duolingo_button.dart';
import '../../shared/widgets/mascot.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  
  // Step 1 Selection State
  int? _selectedStep1Index;
  
  // Step 2 Selection State
  int? _selectedStep2Index;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _buildCurrentStepView(),
      ),
    );
  }

  Widget _buildCurrentStepView() {
    switch (_step) {
      case 0:
        return _buildWelcomeStep();
      case 1:
        return _buildStep1Question();
      case 2:
        return _buildStep2Question();
      case 3:
        return _buildStep3Achievement();
      default:
        return _buildWelcomeStep();
    }
  }

  // --- STEP 0: Welcome Screen ---
  Widget _buildWelcomeStep() {
    return LayoutBuilder(
      key: const ValueKey(0),
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
                child: Column(
                  children: [
                    const Spacer(flex: 2),
                    
                    // Mascot waving vector fox
                    const MascotWidget(
                      state: MascotState.happy,
                      speechBubbleText: 'Привет, я ТАП!',
                      width: 200,
                      height: 200,
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Tilio text logo (made much larger visually without moving surrounding widgets)
                    SizedBox(
                      height: 65,
                      child: Transform.scale(
                        scale: 2.9,
                        child: Image.asset(
                          'assets/logo_text_tilio.png',
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Subtitle text in Nunito w900
                    const Text(
                      'Учи казахский язык где и когда угодно.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        color: Color(0xFF4B4B4B),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    
                    const Spacer(flex: 4),
                    
                    // Action buttons
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DuolingoButton(
                          text: 'НАЧАТЬ',
                          onPressed: () {
                            setState(() {
                              _step = 1;
                            });
                          },
                        ),
                        const SizedBox(height: 14),
                        DuolingoButton(
                          text: 'У МЕНЯ УЖЕ ЕСТЬ АККАУНТ',
                          isOutline: true,
                          onPressed: () {
                            context.go('/auth');
                          },
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // --- STEP 1: How well do you know Kazakh? ---
  Widget _buildStep1Question() {
    final options = [
      {'icon': Icons.eco_rounded, 'text': 'Вообще не знаю казахский, начинаю с нуля учить'},
      {'icon': Icons.forum_rounded, 'text': 'Знаю пару фраз, могу немного говорить'},
      {'icon': Icons.rocket_launch_rounded, 'text': 'У меня средний уровень казахского языка'},
    ];

    return Scaffold(
      key: const ValueKey(1),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Custom header with small Tilio text logo at top center, and progress bar below
            Padding(
              padding: const EdgeInsets.only(top: 20.0, left: 8.0, right: 24.0, bottom: 12.0),
              child: Column(
                children: [
                  Image.asset(
                    'assets/logo_text_tilio.png',
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF4B4B4B), size: 28),
                        onPressed: () {
                          setState(() {
                            _step = 0;
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: DuolingoProgressBar(value: 0.33),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const MascotWidget(
                          state: MascotState.thinking,
                          width: 120,
                          height: 120,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: SpeechBubble(
                            text: 'Как хорошо ты\nзнаешь казахский?',
                            arrowDirection: ArrowDirection.left,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Choice Options
                    ...List.generate(options.length, (index) {
                      final opt = options[index];
                      final isSelected = _selectedStep1Index == index;
                      final iconData = opt['icon'] as IconData;
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedStep1Index = index;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF1F8E9) : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected ? const Color(0xFF488502) : const Color(0xFFE5E5E5),
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Row(
                              children: [
                                // Sleek vector icon badge in a single unified style instead of cheap emojis
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? const Color(0xFFDCEDC8) : const Color(0xFFF5F5F5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    iconData,
                                    color: isSelected ? const Color(0xFF5AA703) : const Color(0xFF888888),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    opt['text'] as String,
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: isSelected ? const Color(0xFF5AA703) : const Color(0xFF4B4B4B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            
            // Bottom Continue Button
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: DuolingoButton(
                text: 'ПРОДОЛЖИТЬ',
                color: _selectedStep1Index != null ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
                textColor: _selectedStep1Index != null ? Colors.white : Colors.grey.shade500,
                onPressed: _selectedStep1Index != null
                    ? () {
                        setState(() {
                          _step = 2;
                        });
                      }
                    : () {},
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- STEP 2: Why are you learning Kazakh? ---
  Widget _buildStep2Question() {
    final options = [
      {'icon': Icons.people_alt_rounded, 'text': 'Для общения с друзьями и близкими'},
      {'icon': Icons.landscape_rounded, 'text': 'Для путешествий и туризма по Казахстану'},
      {'icon': Icons.work_rounded, 'text': 'Для учебы и карьерного роста'},
      {'icon': Icons.psychology_rounded, 'text': 'Для саморазвития и тренировки ума'},
    ];

    return Scaffold(
      key: const ValueKey(2),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Custom header with small Tilio text logo at top center, and progress bar below
            Padding(
              padding: const EdgeInsets.only(top: 20.0, left: 8.0, right: 24.0, bottom: 12.0),
              child: Column(
                children: [
                  Image.asset(
                    'assets/logo_text_tilio.png',
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF4B4B4B), size: 28),
                        onPressed: () {
                          setState(() {
                            _step = 1;
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: DuolingoProgressBar(value: 0.66),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Column(
                  children: [
                    // Mascot pointing left to bubble on right (larger mascot, bolder text)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const MascotWidget(
                          state: MascotState.thinking,
                          width: 120,
                          height: 120,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: SpeechBubble(
                            text: 'Для чего вы учите\nказахский язык?',
                            arrowDirection: ArrowDirection.left,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    
                    // Choice Options
                    ...List.generate(options.length, (index) {
                      final opt = options[index];
                      final isSelected = _selectedStep2Index == index;
                      final iconData = opt['icon'] as IconData;
                      
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedStep2Index = index;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF1F8E9) : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
                                width: 2.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isSelected ? const Color(0xFF488502) : const Color(0xFFE5E5E5),
                                  offset: const Offset(0, 4),
                                )
                              ],
                            ),
                            child: Row(
                              children: [
                                // Sleek vector icon badge in a single unified style instead of cheap emojis
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: isSelected ? const Color(0xFFDCEDC8) : const Color(0xFFF5F5F5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    iconData,
                                    color: isSelected ? const Color(0xFF5AA703) : const Color(0xFF888888),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    opt['text'] as String,
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      color: isSelected ? const Color(0xFF5AA703) : const Color(0xFF4B4B4B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            
            // Bottom Continue Button
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: DuolingoButton(
                text: 'ПРОДОЛЖИТЬ',
                color: _selectedStep2Index != null ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
                textColor: _selectedStep2Index != null ? Colors.white : Colors.grey.shade500,
                onPressed: _selectedStep2Index != null
                    ? () {
                        setState(() {
                          _step = 3;
                        });
                      }
                    : () {},
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- STEP 3: What you will achieve ---
  Widget _buildStep3Achievement() {
    return Scaffold(
      key: const ValueKey(3),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Custom header with small Tilio text logo at top center, and progress bar below
            Padding(
              padding: const EdgeInsets.only(top: 20.0, left: 8.0, right: 24.0, bottom: 12.0),
              child: Column(
                children: [
                  Image.asset(
                    'assets/logo_text_tilio.png',
                    height: 42,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF4B4B4B), size: 28),
                        onPressed: () {
                          setState(() {
                            _step = 2;
                          });
                        },
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: DuolingoProgressBar(value: 0.95),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const MascotWidget(
                          state: MascotState.happy,
                          width: 120,
                          height: 120,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: SpeechBubble(
                            text: 'Вот чего ты\nдостигнешь!',
                            arrowDirection: ArrowDirection.left,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    
                    // Achievement 3D Card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFFE5E5E5),
                            offset: Offset(0, 4),
                          )
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildAchievementItem(
                            icon: Icons.chat_bubble_rounded,
                            title: 'Говори свободно и уверенно',
                            desc: 'Более 40 000 интерактивных заданий без стресса',
                          ),
                          const Divider(height: 1, color: Color(0xFFE5E5E5), indent: 72),
                          _buildAchievementItem(
                            icon: Icons.menu_book_rounded,
                            title: 'Огромный запас слов',
                            desc: 'Более 2000 практических слов и разговорных фраз',
                          ),
                          const Divider(height: 1, color: Color(0xFFE5E5E5), indent: 72),
                          _buildAchievementItem(
                            icon: Icons.schedule_rounded,
                            title: 'Полезная привычка учиться',
                            desc: 'Умные напоминания, увлекательные челленджи и не только',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Bottom Continue Button
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: DuolingoButton(
                text: 'ПРОДОЛЖИТЬ',
                onPressed: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setInt('starting_level', _selectedStep1Index ?? 0);
                  if (mounted) context.go('/auth');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementItem({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sleek vector icon badge in a single unified style
          Container(
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5E9),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: const Color(0xFF5AA703),
              size: 26,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2C2C2C),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  desc,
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
    );
  }
}

enum ArrowDirection { bottom, left }

class SpeechBubble extends StatelessWidget {
  final String text;
  final ArrowDirection arrowDirection;

  const SpeechBubble({
    super.key,
    required this.text,
    this.arrowDirection = ArrowDirection.bottom,
  });

  @override
  Widget build(BuildContext context) {
    if (arrowDirection == ArrowDirection.left) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left-pointing arrow
          Transform.translate(
            offset: const Offset(2, 0),
            child: CustomPaint(
              size: const Size(9, 16),
              painter: LeftBubbleArrowPainter(),
            ),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
              ),
              child: Text(
                text,
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  color: Color(0xFF4B4B4B),
                  fontSize: 17, // Made larger and thicker
                  fontWeight: FontWeight.w900, // Extra bold
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Default bottom-pointing arrow
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
          ),
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Nunito',
              color: Color(0xFF4B4B4B),
              fontSize: 20, // Made larger and thicker
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -2),
          child: CustomPaint(
            size: const Size(16, 9),
            painter: BubbleArrowPainter(),
          ),
        ),
      ],
    );
  }
}

class BubbleArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = const Color(0xFFE5E5E5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(path, paint);

    final borderPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class LeftBubbleArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = const Color(0xFFE5E5E5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height);

    canvas.drawPath(path, paint);

    final borderPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height / 2)
      ..lineTo(size.width, size.height);

    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

// --- Dynamic, 3D modern Duolingo ProgressBar in #5AA703 ---
class DuolingoProgressBar extends StatelessWidget {
  final double value;
  const DuolingoProgressBar({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      decoration: BoxDecoration(
        color: const Color(0xFFE5E5E5),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Stack(
        children: [
          // Progress fill with smooth animation
          LayoutBuilder(
            builder: (context, constraints) {
              final targetWidth = constraints.maxWidth * value;
              return TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: targetWidth),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutBack, // Playful bounce
                builder: (context, width, child) {
                  if (width <= 0) return const SizedBox.shrink();
                  return Container(
                    width: width,
                    decoration: BoxDecoration(
                      color: const Color(0xFF5AA703),
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFF488502),
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Light overlay highlighting the top half of the bar (Duolingo style)
                        Positioned(
                          top: 2,
                          left: 6,
                          right: 6,
                          height: 4,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
