import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/api_service.dart';

class DictionaryScreen extends StatefulWidget {
  const DictionaryScreen({super.key});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  String _searchQuery = '';
  String _selectedCategory = 'Все';

  final List<Map<String, String>> _words = const [
    {'kz': 'Сәлем', 'ru': 'Привет', 'cat': 'Приветствия'},
    {'kz': 'Сау бол', 'ru': 'До свидания', 'cat': 'Приветствия'},
    {'kz': 'Рахмет', 'ru': 'Спасибо', 'cat': 'Приветствия'},
    {'kz': 'Қайырлы таң', 'ru': 'Доброе утро', 'cat': 'Приветствия'},
    {'kz': 'Дос', 'ru': 'Друг', 'cat': 'Семья и друзья'},
    {'kz': 'Отбасы', 'ru': 'Семья', 'cat': 'Семья и друзья'},
    {'kz': 'Ана', 'ru': 'Мама', 'cat': 'Семья и друзья'},
    {'kz': 'Әке', 'ru': 'Папа', 'cat': 'Семья и друзья'},
    {'kz': 'Мектеп', 'ru': 'Школа', 'cat': 'Учеба'},
    {'kz': 'Университет', 'ru': 'Университет', 'cat': 'Учеба'},
    {'kz': 'Кітап', 'ru': 'Книга', 'cat': 'Учеба'},
    {'kz': 'Саяхат', 'ru': 'Путешествие', 'cat': 'Разное'},
    {'kz': 'Дала', 'ru': 'Степь', 'cat': 'Разное'},
    {'kz': 'Тау', 'ru': 'Гора', 'cat': 'Разное'},
  ];

  final List<String> _categories = const [
    'Все',
    'Приветствия',
    'Семья и друзья',
    'Учеба',
    'Разное',
  ];

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _playWord(Map<String, String> word) async {
    final text = word['kz'];
    if (text == null || text.isEmpty) return;

    try {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      final url =
          '${ApiService.baseUrl}/api/tts?text=${Uri.encodeComponent(text)}';
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(url));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Произношение: "$text"',
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w800,
            ),
          ),
          duration: const Duration(milliseconds: 900),
          backgroundColor: const Color(0xFF5AA703),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.all(16),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось проиграть произношение'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.toLowerCase();
    final filteredWords = _words.where((word) {
      final matchesSearch =
          word['kz']!.toLowerCase().contains(query) ||
          word['ru']!.toLowerCase().contains(query);
      final matchesCategory =
          _selectedCategory == 'Все' || word['cat'] == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFC),
      appBar: AppBar(
        title: const Text(
          'Словарь',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: 24,
            color: Color(0xFF1E293B),
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                onChanged: (value) => setState(() => _searchQuery = value),
                decoration: const InputDecoration(
                  hintText: 'Поиск слов...',
                  hintStyle: TextStyle(fontFamily: 'Nunito', color: Colors.grey),
                  prefixIcon: Icon(Icons.search_rounded, color: Colors.grey),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            height: 52,
            color: Colors.white,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(
                      category,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF64748B),
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: const Color(0xFF5AA703),
                    backgroundColor: const Color(0xFFF1F5F9),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedCategory = category);
                      }
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide.none,
                    ),
                    showCheckmark: false,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filteredWords.isEmpty
                ? const Center(
                    child: Text(
                      'Ничего не найдено',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredWords.length,
                    itemBuilder: (context, index) {
                      final word = filteredWords[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFE5E5E5),
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFFE5E5E5),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      word['kz']!,
                                      style: const TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      word['ru']!,
                                      style: const TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.filledTonal(
                                tooltip: 'Прослушать',
                                onPressed: () => _playWord(word),
                                icon: const Icon(Icons.volume_up_rounded),
                                color: const Color(0xFF5AA703),
                              ),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(
                            duration: 300.ms,
                            delay: (index * 40).ms,
                          );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
