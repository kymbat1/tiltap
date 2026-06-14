import 'package:flutter/material.dart';
import '../../core/theme.dart';
import 'package:flutter_animate/flutter_animate.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> users = [
      {'name': 'Arsen', 'xp': 1250, 'isMe': false},
      {'name': 'Dias', 'xp': 1120, 'isMe': false},
      {'name': 'Amina Kazanbasova', 'xp': 450, 'isMe': true},
      {'name': 'Zhasmin', 'xp': 420, 'isMe': false},
      {'name': 'Timur', 'xp': 380, 'isMe': false},
      {'name': 'Madina', 'xp': 350, 'isMe': false},
      {'name': 'Almas', 'xp': 300, 'isMe': false},
      {'name': 'Dinara', 'xp': 280, 'isMe': false},
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Рейтинг',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 22,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.5),
          child: Container(
            color: const Color(0xFFE5E5E5),
            height: 1.5,
          ),
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: Color(0xFFE5E5E5), width: 1.5)),
            ),
            child: Column(
              children: [
                Icon(Icons.emoji_events_rounded, size: 80, color: const Color(0xFFCD7F32))
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(begin: -5, end: 5, duration: 2.seconds),
                const SizedBox(height: 16),
                Text(
                  'Бронзовая Лига',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF4B4B4B),
                  ),
                ).animate().fadeIn(),
                const SizedBox(height: 8),
                const Text(
                  'Топ-10 переходят в Серебряную Лигу',
                  style: TextStyle(
                    color: AppColors.textLight,
                    fontWeight: FontWeight.w700,
                  ),
                ).animate().fadeIn(delay: 100.ms),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 16),
              itemCount: users.length,
              itemBuilder: (context, index) {
                final user = users[index];
                final isMe = user['isMe'] as bool;
                
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  decoration: BoxDecoration(
                    color: isMe ? AppColors.turquoise.withOpacity(0.08) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isMe ? AppColors.turquoise : const Color(0xFFE5E5E5),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isMe ? AppColors.turquoise.withOpacity(0.2) : const Color(0xFFE5E5E5),
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: index < 3 ? AppColors.yellow : AppColors.textLight,
                          ),
                        ),
                        const SizedBox(width: 16),
                        CircleAvatar(
                          backgroundColor: isMe ? AppColors.turquoise : Colors.grey.shade200,
                          child: Icon(Icons.person_rounded, color: isMe ? Colors.white : Colors.grey.shade400),
                        ),
                      ],
                    ),
                    title: Text(
                      user['name'] as String,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.textMain,
                        fontSize: 16,
                      ),
                    ),
                    trailing: Text(
                      '${user['xp']} XP',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppColors.textLight,
                        fontSize: 14,
                      ),
                    ),
                  ).animate().fadeIn(delay: Duration(milliseconds: 200 + (index * 100))).slideX(begin: 0.2, end: 0),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
