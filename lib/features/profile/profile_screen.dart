import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme.dart';
import '../../core/api_service.dart';
import '../../shared/widgets/duolingo_button.dart';
import '../../shared/widgets/mascot.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoading = true;
  String? _userEmail;
  Map<String, dynamic>? _profileData;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final email = prefs.getString('user_email');
      if (email == null) {
        setState(() {
          _userEmail = null;
          _isLoading = false;
        });
        return;
      }
      
      _userEmail = email;
      final data = await ApiService.getProfile(email);
      setState(() {
        _profileData = data;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading profile: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showEditProfileDialog() async {
    if (_profileData == null || _userEmail == null) return;
    
    final user = _profileData!['user'];
    final nameController = TextEditingController(text: user['name']);
    final ageController = TextEditingController(text: user['age']?.toString() ?? '18');
    String selectedAvatar = user['avatar_url'] ?? 'happy';

    final avatarPresets = [
      'happy',
      'idle',
      'cheering',
      'thinking',
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Редактировать профиль',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1E293B),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    
                    // Avatar presets selection
                    const Text(
                      'Выберите эмоцию лисички:',
                      style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF4B4B4B), fontFamily: 'Nunito'),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: avatarPresets.map((preset) {
                        final isSelected = selectedAvatar == preset || 
                            (preset == 'cheering' && selectedAvatar.contains('waving')) || 
                            (preset == 'happy' && selectedAvatar.contains('tilio'));
                        
                        MascotState state;
                        switch (preset) {
                          case 'happy':
                            state = MascotState.happy;
                            break;
                          case 'idle':
                            state = MascotState.idle;
                            break;
                          case 'cheering':
                            state = MascotState.cheering;
                            break;
                          case 'thinking':
                            state = MascotState.thinking;
                            break;
                          default:
                            state = MascotState.happy;
                        }

                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              selectedAvatar = preset;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFFF0F9EB) : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected ? const Color(0xFF5AA703) : const Color(0xFFE2E8F0),
                                width: 3,
                              ),
                            ),
                            child: SizedBox(
                              height: 60,
                              width: 60,
                              child: MascotWidget(state: state, width: 60, height: 60),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    
                    // Name field
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'Имя',
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: Color(0xFF5AA703), width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Age field
                    TextField(
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Возраст',
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: Color(0xFF5AA703), width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    DuolingoButton(
                      text: 'СОХРАНИТЬ',
                      color: const Color(0xFF5AA703),
                      onPressed: () async {
                        final nameVal = nameController.text.trim();
                        final ageVal = int.tryParse(ageController.text.trim()) ?? 18;
                        if (nameVal.isNotEmpty && _userEmail != null) {
                          Navigator.pop(context);
                          setState(() => _isLoading = true);
                          try {
                            await ApiService.updateProfile(
                              email: _userEmail!,
                              name: nameVal,
                              age: ageVal,
                              avatarUrl: selectedAvatar,
                            );
                            _loadProfile();
                          } catch (e) {
                            debugPrint('Error updating profile: $e');
                            setState(() => _isLoading = false);
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  MascotState _getMascotStateFromAvatar(String? avatarUrl) {
    if (avatarUrl == null) return MascotState.happy;
    switch (avatarUrl) {
      case 'happy':
        return MascotState.happy;
      case 'idle':
        return MascotState.idle;
      case 'cheering':
        return MascotState.cheering;
      case 'thinking':
        return MascotState.thinking;
      case 'sad':
        return MascotState.sad;
      default:
        // Backwards compatibility for old presets
        if (avatarUrl.contains('waving')) return MascotState.cheering;
        if (avatarUrl.contains('tilio')) return MascotState.happy;
        return MascotState.idle;
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_email');
    if (!mounted) return;
    context.go('/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF5AA703)),
        ),
      );
    }

    if (_userEmail == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const MascotWidget(state: MascotState.sad, width: 150, height: 150),
                const SizedBox(height: 24),
                const Text(
                  'Вы не вошли в аккаунт',
                  style: TextStyle(fontFamily: 'Nunito', fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Пожалуйста, войдите в профиль Tilio для отслеживания статистики.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontFamily: 'Nunito'),
                ),
                const SizedBox(height: 32),
                DuolingoButton(
                  text: 'ВОЙТИ',
                  color: const Color(0xFF5AA703),
                  onPressed: () {
                    context.go('/auth');
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    final user = _profileData?['user'] ?? {};
    final activityDates = List<String>.from(_profileData?['activity_dates'] ?? []);
    final achievements = Map<String, dynamic>.from(_profileData?['achievements'] ?? {});
    
    final int xp = user['xp'] ?? 0;
    final int streak = user['streak'] ?? 0;
    final int completedSections = user['completed_sections'] ?? 0;
    final String name = user['name'] ?? 'Пользователь';
    final String avatarUrl = user['avatar_url'] ?? 'happy';

    // League calculations based on XP
    String leagueName = 'Бронзовая';
    Color leagueColor = const Color(0xFFFF9600); // Orange
    IconData leagueIcon = Icons.shield_rounded;
    if (xp >= 300) {
      leagueName = 'Золотая';
      leagueColor = const Color(0xFFFFD700); // Gold
      leagueIcon = Icons.military_tech_rounded;
    } else if (xp >= 150) {
      leagueName = 'Серебряная';
      leagueColor = const Color(0xFFC0C0C0); // Silver
      leagueIcon = Icons.stars_rounded;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FBFC),
      appBar: AppBar(
        title: const Text(
          'Мой профиль',
          style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 22, color: Color(0xFF1E293B)),
        ),
        backgroundColor: const Color(0xFFF9FBFC),
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF5AA703)),
            onPressed: () => context.push('/admin'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        color: const Color(0xFF5AA703),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. COMPACT PROFILE CARD
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFE5E5E5), offset: Offset(0, 4))
                  ],
                ),
                child: Row(
                  children: [
                    // Avatar
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F9EB),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF5AA703), width: 3),
                      ),
                      child: ClipOval(
                        child: Center(
                          child: MascotWidget(
                            state: _getMascotStateFromAvatar(avatarUrl),
                            width: 64,
                            height: 64,
                          ),
                        ),
                      ),
                    ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack),
                    const SizedBox(width: 16),
                    // Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), fontFamily: 'Nunito'),
                          ).animate().fadeIn(duration: 400.ms),
                          const SizedBox(height: 2),
                          Text(
                            _userEmail ?? '',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.grey, fontFamily: 'Nunito'),
                          ),
                        ],
                      ),
                    ),
                    // Edit Button
                    IconButton(
                      onPressed: _showEditProfileDialog,
                      icon: const Icon(Icons.edit_rounded, color: Color(0xFF5AA703)),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFF0F9EB),
                        padding: const EdgeInsets.all(12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              
              // 2. STATS GRID 2x2
              const Text(
                'Моя статистика',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), fontFamily: 'Nunito'),
              ).animate().fadeIn(delay: 150.ms),
              const SizedBox(height: 16),
              
              (() {
                String currentLevelName = 'A1 Начинающий';
                if (xp >= 300) {
                  currentLevelName = 'B1 Средний';
                } else if (xp >= 100) {
                  currentLevelName = 'A2 Базовый';
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      childAspectRatio: 1.45,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      children: [
                        _buildStatCard(
                          value: '$streak 🔥',
                          label: 'Ударный режим',
                          icon: Icons.local_fire_department_rounded,
                          color: const Color(0xFFFF9600), // Orange
                        ),
                        _buildStatCard(
                          value: '$xp XP',
                          label: 'Очки опыта',
                          icon: Icons.flash_on_rounded,
                          color: const Color(0xFFFFC800), // Yellow
                        ),
                        _buildStatCard(
                          value: '$completedSections тем',
                          label: 'Пройдено тем',
                          icon: Icons.emoji_events_rounded,
                          color: const Color(0xFFB87CF8), // Violet
                        ),
                        _buildStatCard(
                          value: currentLevelName,
                          label: 'Уровень языка',
                          icon: Icons.school_rounded,
                          color: const Color(0xFF2EC4B6), // Turquoise
                        ),
                      ],
                    ).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: 28),

                    // 2.5 DEDICATED LEAGUE CARD (Trophy/League Card)
                    const Text(
                      'Текущая лига',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), fontFamily: 'Nunito'),
                    ).animate().fadeIn(delay: 220.ms),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: leagueColor.withOpacity(0.4), width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: leagueColor.withOpacity(0.2),
                            offset: const Offset(0, 4),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: leagueColor.withOpacity(0.12),
                              shape: BoxShape.circle,
                              border: Border.all(color: leagueColor.withOpacity(0.2), width: 3),
                            ),
                            child: Icon(
                              leagueIcon,
                              color: leagueColor,
                              size: 44,
                            ).animate(onPlay: (c) => c.repeat(reverse: true))
                             .scaleXY(begin: 1.0, end: 1.1, duration: 1500.ms, curve: Curves.easeInOut)
                             .rotate(begin: -0.05, end: 0.05, duration: 1500.ms, curve: Curves.easeInOut),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$leagueName лига'.toUpperCase(),
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: leagueColor,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  xp >= 300
                                      ? 'Вы достигли вершины! Невероятный результат! 🏆'
                                      : 'Наберите ${xp >= 100 ? "300" : "100"} XP, чтобы перейти в следующую лигу!',
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                // Progress bar to next league
                                if (xp < 300) ...[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: xp >= 100 ? (xp - 100) / 200 : xp / 100,
                                      minHeight: 8,
                                      backgroundColor: const Color(0xFFE5E5E5),
                                      color: leagueColor,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    xp >= 100 ? '$xp / 300 XP' : '$xp / 100 XP',
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: leagueColor,
                                    ),
                                  ),
                                ] else ...[
                                  const Text(
                                    'Максимальная лига открыта! 🎉',
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFFF9600),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 250.ms),
                  ],
                );
              }()),
              const SizedBox(height: 28),
              

              
              // 4. ACHIEVEMENTS MEDALS SHOWCASE
              const Text(
                'Достижения',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1E293B), fontFamily: 'Nunito'),
              ).animate().fadeIn(delay: 400.ms),
              const SizedBox(height: 16),
              
              _buildPremiumBadge(
                'Исследователь степей',
                'Разблокируйте 3 разные темы на карте.',
                Icons.landscape_rounded,
                AppColors.turquoise,
                achievements['explorer']?.toDouble() ?? 0.0,
              ).animate().fadeIn(delay: 450.ms),
              const SizedBox(height: 14),
              _buildPremiumBadge(
                'Спикер-полиглот',
                'Наберите 300+ XP на заданиях.',
                Icons.mic_rounded,
                AppColors.violet,
                achievements['speaker']?.toDouble() ?? 0.0,
              ).animate().fadeIn(delay: 500.ms),
              const SizedBox(height: 32),
              DuolingoButton(
                text: 'ВЫЙТИ ИЗ АККАУНТА',
                color: const Color(0xFFE2E8F0),
                textColor: const Color(0xFF64748B),
                onPressed: _logout,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2.5),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            offset: const Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2C2C2C),
                    fontFamily: 'Nunito',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.grey.shade500,
                    fontFamily: 'Nunito',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPremiumBadge(String title, String desc, IconData icon, Color accentColor, double progress) {
    final bool isCompleted = progress >= 1.0;
    
    // Choose beautiful gradient: Gold for completed, Bronze/Silver for in-progress
    final Gradient badgeGradient = isCompleted
        ? const LinearGradient(
            colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          )
        : LinearGradient(
            colors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    final Color badgeIconColor = isCompleted ? Colors.white : Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isCompleted ? const Color(0xFFFFD700) : const Color(0xFFE5E5E5),
          width: isCompleted ? 3.0 : 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: isCompleted ? const Color(0xFFFFD700).withOpacity(0.3) : const Color(0xFFE5E5E5),
            offset: const Offset(0, 4),
            blurRadius: 0,
          )
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: badgeGradient,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: (isCompleted ? Colors.orange : Colors.grey).withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: Icon(
              isCompleted ? Icons.emoji_events_rounded : icon,
              color: badgeIconColor,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title, 
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.textMain, fontFamily: 'Nunito'),
                ),
                const SizedBox(height: 4),
                Text(
                  desc, 
                  style: const TextStyle(color: AppColors.textLight, fontSize: 12, fontWeight: FontWeight.w700, fontFamily: 'Nunito'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          backgroundColor: const Color(0xFFE5E5E5),
                          color: isCompleted ? const Color(0xFFFF9600) : accentColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: isCompleted ? const Color(0xFFFF9600) : accentColor,
                        fontFamily: 'Nunito',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class HeatmapPainter extends CustomPainter {
  final List<String> activityDates;
  HeatmapPainter({required this.activityDates});

  @override
  void paint(Canvas canvas, Size size) {
    final double padding = 4.0;
    const int rows = 7; 
    const int cols = 15; 

    final double boxSize = (size.width - (padding * (cols - 1))) / cols;
    
    final Paint notActivePaint = Paint()..color = const Color(0xFFF1F5F9);
    final Paint activePaint = Paint()..color = const Color(0xFF5AA703);

    // Render 15 weeks ending today
    final now = DateTime.now();
    
    for (int col = 0; col < cols; col++) {
      for (int row = 0; row < rows; row++) {
        // Calculate the specific date for this cell
        final int daysAgo = ((cols - 1 - col) * 7) + (rows - 1 - row);
        final cellDate = now.subtract(Duration(days: daysAgo));
        
        final String dateStr = '${cellDate.year}-${cellDate.month.toString().padLeft(2, '0')}-${cellDate.day.toString().padLeft(2, '0')}';
        
        final bool isActive = activityDates.contains(dateStr);
        final double x = col * (boxSize + padding);
        final double y = row * (boxSize + padding);

        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, boxSize, boxSize),
            const Radius.circular(4),
          ),
          isActive ? activePaint : notActivePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant HeatmapPainter oldDelegate) {
    return oldDelegate.activityDates != activityDates;
  }
}
