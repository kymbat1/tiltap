import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api_service.dart';
import '../../core/theme.dart';
import '../../shared/widgets/primary_button.dart';

class VocabularyTrainerScreen extends StatefulWidget {
  const VocabularyTrainerScreen({super.key});

  @override
  State<VocabularyTrainerScreen> createState() =>
      _VocabularyTrainerScreenState();
}

class _VocabularyTrainerScreenState extends State<VocabularyTrainerScreen> {
  final Random _random = Random();

  int _activeTab = 0;
  int _currentCardIdx = 0;
  bool _isFlipped = false;

  bool _gameStarted = false;
  int _score = 0;
  int _timeLeft = 30;
  int _streak = 0;
  int _bestStreak = 0;
  int _answers = 0;
  int _correctAnswers = 0;
  int _lastDelta = 0;
  bool? _lastWasCorrect;

  late Map<String, String> _currentSprintWord;
  late String _displayedTranslation;
  late bool _isCorrectMatch;

  final List<Map<String, String>> _words = const [
    {
      'kz': 'Дос',
      'ru': 'Друг',
      'example': 'Менің досым бар. У меня есть друг.',
    },
    {
      'kz': 'Кітап',
      'ru': 'Книга',
      'example': 'Кітап оқу пайдалы. Читать книги полезно.',
    },
    {
      'kz': 'Отбасы',
      'ru': 'Семья',
      'example': 'Біздің отбасымыз үлкен. Наша семья большая.',
    },
    {
      'kz': 'Жұмыс',
      'ru': 'Работа',
      'example': 'Мен жұмысқа барамын. Я иду на работу.',
    },
    {
      'kz': 'Тамақ',
      'ru': 'Еда',
      'example': 'Бұл дәмді тамақ. Это вкусная еда.',
    },
  ];

  void _startSprintGame() {
    setState(() {
      _gameStarted = true;
      _score = 0;
      _timeLeft = 30;
      _streak = 0;
      _bestStreak = 0;
      _answers = 0;
      _correctAnswers = 0;
      _lastDelta = 0;
      _lastWasCorrect = null;
      _nextSprintQuestion();
    });
    _runTimer();
  }

  void _runTimer() async {
    while (_timeLeft > 0 && _gameStarted && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted || !_gameStarted) return;
      setState(() {
        _timeLeft--;
        if (_timeLeft <= 0) {
          _gameStarted = false;
        }
      });
    }

    if (mounted && !_gameStarted && _timeLeft <= 0) {
      _showSprintScoreDialog();
    }
  }

  void _nextSprintQuestion() {
    final index = _random.nextInt(_words.length);
    _currentSprintWord = _words[index];
    _isCorrectMatch = _random.nextBool();

    if (_isCorrectMatch) {
      _displayedTranslation = _currentSprintWord['ru']!;
      return;
    }

    var alternativeIndex = _random.nextInt(_words.length);
    while (alternativeIndex == index) {
      alternativeIndex = _random.nextInt(_words.length);
    }
    _displayedTranslation = _words[alternativeIndex]['ru']!;
  }

  void _checkSprintAnswer(bool userGuess) {
    final isCorrect = userGuess == _isCorrectMatch;
    final streakBonus = isCorrect ? min(_streak + 1, 5) * 2 : 0;
    final delta = isCorrect ? 10 + streakBonus : -5;

    setState(() {
      _answers++;
      _lastWasCorrect = isCorrect;
      _lastDelta = delta;

      if (isCorrect) {
        _correctAnswers++;
        _streak++;
        _bestStreak = max(_bestStreak, _streak);
        _score += delta;
      } else {
        _streak = 0;
        _score = max(0, _score + delta);
      }

      _nextSprintQuestion();
    });
  }

  Future<void> _showSprintScoreDialog() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('user_email');
    final xp = _score ~/ 2;

    if (email != null && xp > 0) {
      try {
        await ApiService.addXp(email: email, xp: xp);
      } catch (e) {
        debugPrint('Error saving sprint XP: $e');
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Время вышло!',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.stars_rounded, color: AppColors.yellow, size: 70),
            const SizedBox(height: 16),
            Text(
              '$_score очков',
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Верных ответов: $_correctAnswers из $_answers',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Лучшая серия: $_bestStreak',
              style: const TextStyle(
                color: Color(0xFFFF9600),
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '+$xp XP начислено в профиль',
              style: const TextStyle(
                color: Color(0xFF5AA703),
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5AA703),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Отлично',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFC),
      appBar: AppBar(
        title: const Text(
          'Тренажер слов',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: 22,
            color: Color(0xFF1E293B),
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: _buildSegmentButton(0, Icons.style_rounded, 'Карты'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildSegmentButton(1, Icons.bolt_rounded, 'Спринт'),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _activeTab == 0 ? _buildFlashcardsTab() : _buildSprintTab(),
        ),
      ),
    );
  }

  Widget _buildSegmentButton(int index, IconData icon, String title) {
    final isSelected = _activeTab == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeTab = index;
          _gameStarted = false;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF5AA703) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF5AA703) : const Color(0xFFE2E8F0),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey, size: 18),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: isSelected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlashcardsTab() {
    final currentWord = _words[_currentCardIdx];
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          'Нажми на карточку, чтобы перевернуть',
          style: TextStyle(
            color: Colors.grey,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 24),
        GestureDetector(
          onTap: () => setState(() => _isFlipped = !_isFlipped),
          child: Container(
            height: 260,
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: const Color(0xFFE5E5E5), width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 6)),
              ],
            ),
            child: Center(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _isFlipped
                    ? Column(
                        key: const ValueKey('back'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            currentWord['ru']!,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF5AA703),
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            currentWord['example']!,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      )
                    : Text(
                        currentWord['kz']!,
                        key: const ValueKey('front'),
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF1E293B),
                        ),
                        textAlign: TextAlign.center,
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 48),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.grey),
              onPressed: _currentCardIdx > 0
                  ? () {
                      setState(() {
                        _currentCardIdx--;
                        _isFlipped = false;
                      });
                    }
                  : null,
            ),
            Text(
              '${_currentCardIdx + 1} из ${_words.length}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF1E293B),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey),
              onPressed: _currentCardIdx < _words.length - 1
                  ? () {
                      setState(() {
                        _currentCardIdx++;
                        _isFlipped = false;
                      });
                    }
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSprintTab() {
    if (_gameStarted) {
      return _buildActiveSprintGame();
    }

    if (!_gameStarted) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bolt_rounded, size: 80, color: Color(0xFFFF9600)),
            const SizedBox(height: 16),
            const Text(
              'Спринт-тренировка',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'За 30 секунд угадай, правильно ли переведено слово. Серии дают бонус, ошибки снимают очки.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            PrimaryButton(
              text: 'Начать игру',
              color: const Color(0xFF5AA703),
              onPressed: _startSprintGame,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildGameMetric('Счет', '$_score', Icons.stars_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildGameMetric('Серия', 'x$_streak', Icons.bolt_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildGameMetric('Время', '${_timeLeft}s', Icons.timer),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _lastWasCorrect == null
              ? const SizedBox(height: 42)
              : Container(
                  key: ValueKey('$_answers-$_lastDelta'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _lastWasCorrect!
                        ? const Color(0xFF5AA703).withOpacity(0.12)
                        : Colors.redAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _lastWasCorrect!
                          ? const Color(0xFF5AA703)
                          : Colors.redAccent,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    _lastDelta > 0
                        ? '+$_lastDelta баллов'
                        : '$_lastDelta баллов',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _lastWasCorrect!
                          ? const Color(0xFF5AA703)
                          : Colors.redAccent,
                    ),
                  ),
                ),
        ),
        const Spacer(),
        Text(
          _currentSprintWord['kz']!,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 44,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E293B),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        const Icon(Icons.swap_vert_rounded, color: Colors.grey, size: 28),
        const SizedBox(height: 16),
        Text(
          _displayedTranslation,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF5AA703),
          ),
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _checkSprintAnswer(false),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                label: const Text(
                  'Неверно',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _checkSprintAnswer(true),
                icon: const Icon(Icons.check_rounded, color: Colors.white),
                label: const Text(
                  'Верно',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5AA703),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActiveSprintGame() {
    final accuracy = _answers == 0 ? 0 : ((_correctAnswers / _answers) * 100).round();
    final timerProgress = (_timeLeft / 30).clamp(0.0, 1.0);

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF5AA703),
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFF3D7800),
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.stars_rounded, color: Colors.white, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'СЧЕТ',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '$_score баллов',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 30,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: _lastWasCorrect == null
                    ? const SizedBox(width: 74, height: 42)
                    : Container(
                        key: ValueKey('score-delta-$_answers'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _lastDelta > 0 ? '+$_lastDelta' : '$_lastDelta',
                          style: TextStyle(
                            color: _lastDelta > 0
                                ? const Color(0xFF5AA703)
                                : Colors.redAccent,
                            fontWeight: FontWeight.w900,
                            fontSize: 20,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: _buildGameMetric('Серия', 'x$_streak', Icons.bolt_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _buildGameMetric('Точность', '$accuracy%', Icons.track_changes_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _buildGameMetric('Время', '${_timeLeft}s', Icons.timer_rounded)),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: timerProgress,
            minHeight: 10,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation<Color>(
              _timeLeft <= 8 ? Colors.redAccent : const Color(0xFFFF9600),
            ),
          ),
        ),
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _lastWasCorrect == null
              ? const SizedBox(height: 42)
              : Container(
                  key: ValueKey('feedback-$_answers'),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: _lastWasCorrect!
                        ? const Color(0xFF5AA703).withOpacity(0.12)
                        : Colors.redAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _lastWasCorrect!
                          ? const Color(0xFF5AA703)
                          : Colors.redAccent,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    _lastWasCorrect!
                        ? 'Верно! Серия x$_streak'
                        : 'Минус 5. Новая попытка!',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: _lastWasCorrect!
                          ? const Color(0xFF5AA703)
                          : Colors.redAccent,
                    ),
                  ),
                ),
        ),
        const Spacer(),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 5)),
            ],
          ),
          child: Column(
            children: [
              Text(
                _currentSprintWord['kz']!,
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E293B),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              const Icon(Icons.swap_vert_rounded, color: Colors.grey, size: 28),
              const SizedBox(height: 12),
              Text(
                _displayedTranslation,
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5AA703),
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _checkSprintAnswer(false),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                label: const Text(
                  'Неверно',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _checkSprintAnswer(true),
                icon: const Icon(Icons.check_rounded, color: Colors.white),
                label: const Text(
                  'Верно',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5AA703),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGameMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 1.5),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF5AA703), size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
          ),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
