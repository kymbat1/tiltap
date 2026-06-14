import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/widgets/duolingo_button.dart';
import '../../shared/widgets/mascot.dart';
import '../../core/api_service.dart';

enum AuthState {
  login,
  forgotPassword,
  forgotPasswordSent,
  registerNameAge,
  registerEmailPassword,
  emailVerification,
  cheerSuccess
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  AuthState _state = AuthState.login;
  bool _isLoading = false;

  // Controllers
  final TextEditingController _loginEmailController = TextEditingController();
  final TextEditingController _loginPasswordController = TextEditingController();
  
  final TextEditingController _forgotEmailController = TextEditingController();
  
  final TextEditingController _registerNameController = TextEditingController();
  final TextEditingController _registerAgeController = TextEditingController();
  
  final TextEditingController _registerEmailController = TextEditingController();
  final TextEditingController _registerPasswordController = TextEditingController();
  
  final TextEditingController _verificationCodeController = TextEditingController();
  final TextEditingController _forgotCodeController = TextEditingController();
  final TextEditingController _forgotNewPasswordController = TextEditingController();

  @override
  void dispose() {
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _forgotEmailController.dispose();
    _forgotCodeController.dispose();
    _forgotNewPasswordController.dispose();
    _registerNameController.dispose();
    _registerAgeController.dispose();
    _registerEmailController.dispose();
    _registerPasswordController.dispose();
    _verificationCodeController.dispose();
    super.dispose();
  }

  // SnackBar Helpers
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFF5AA703),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // Helper to check if inputs are valid for current state
  bool _isValid() {
    switch (_state) {
      case AuthState.login:
        return _loginEmailController.text.isNotEmpty && _loginPasswordController.text.isNotEmpty;
      case AuthState.forgotPassword:
        return _forgotEmailController.text.isNotEmpty;
      case AuthState.registerNameAge:
        return _registerNameController.text.isNotEmpty && _registerAgeController.text.isNotEmpty;
      case AuthState.registerEmailPassword:
        return _registerEmailController.text.isNotEmpty && _registerPasswordController.text.isNotEmpty;
      case AuthState.emailVerification:
        return _verificationCodeController.text.length == 4;
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: _state == AuthState.cheerSuccess || _state == AuthState.forgotPasswordSent || _isLoading
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Color(0xFF4B4B4B)),
                onPressed: () {
                  setState(() {
                    if (_state == AuthState.login) {
                      context.go('/onboarding');
                    } else if (_state == AuthState.forgotPassword) {
                      _state = AuthState.login;
                    } else if (_state == AuthState.registerNameAge) {
                      _state = AuthState.login;
                    } else if (_state == AuthState.registerEmailPassword) {
                      _state = AuthState.registerNameAge;
                    } else if (_state == AuthState.emailVerification) {
                      _state = AuthState.registerEmailPassword;
                    }
                  });
                },
              ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: _state == AuthState.cheerSuccess || _state == AuthState.forgotPasswordSent
            ? null
            : Image.asset(
                'assets/logo_text_tilio.png',
                height: 42,
                fit: BoxFit.contain,
              ).animate().fadeIn(duration: 400.ms),
      ),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.05),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: _buildCurrentStateView(),
        ),
      ),
    );
  }

  Widget _buildCurrentStateView() {
    switch (_state) {
      case AuthState.login:
        return _buildLoginView();
      case AuthState.forgotPassword:
        return _buildForgotPasswordView();
      case AuthState.forgotPasswordSent:
        return _buildForgotPasswordSentView();
      case AuthState.registerNameAge:
        return _buildRegisterNameAgeView();
      case AuthState.registerEmailPassword:
        return _buildRegisterEmailPasswordView();
      case AuthState.emailVerification:
        return _buildEmailVerificationView();
      case AuthState.cheerSuccess:
        return _buildCheerSuccessView();
    }
  }

  // --- 1. LOGIN VIEW ---
  Widget _buildLoginView() {
    return SingleChildScrollView(
      key: const ValueKey('login'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const Text(
            'С возвращением!',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              fontFamily: 'Nunito',
              color: Color(0xFF2C2C2C),
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Text(
            'Войди в профиль Tilio для продолжения',
            style: TextStyle(
              fontSize: 16,
              fontFamily: 'Nunito',
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 36),
          
          _buildTextField(
            hint: 'Электронная почта',
            icon: Icons.email_outlined,
            controller: _loginEmailController,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 150.ms),
          const SizedBox(height: 16),
          
          _buildTextField(
            hint: 'Пароль',
            icon: Icons.lock_outline_rounded,
            controller: _loginPasswordController,
            isPassword: true,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 200.ms),
          
          const SizedBox(height: 12),
          
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _isLoading ? null : () {
                setState(() {
                  _state = AuthState.forgotPassword;
                });
              },
              child: const Text(
                'Забыли пароль?',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  color: Color(0xFF5AA703),
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
          ).animate().fadeIn(delay: 250.ms),
          
          const SizedBox(height: 16),
          
          DuolingoButton(
            text: _isLoading ? 'ЗАГРУЗКА...' : 'ВОЙТИ',
            color: _isValid() && !_isLoading ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
            textColor: _isValid() && !_isLoading ? Colors.white : Colors.grey.shade500,
            onPressed: () async {
              if (_isValid() && !_isLoading) {
                setState(() => _isLoading = true);
                try {
                  final res = await ApiService.login(
                    email: _loginEmailController.text.trim(),
                    password: _loginPasswordController.text,
                  );
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('user_email', _loginEmailController.text.trim());
                  _showSuccess(res['message'] ?? 'Вход выполнен успешно!');
                  if (!mounted) return;
                  context.go('/home');
                } catch (e) {
                  final errMsg = e.toString();
                  _showError(errMsg);
                  if (errMsg.contains('подтвердите вашу почту')) {
                    final emailVal = _loginEmailController.text.trim();
                    setState(() {
                      _registerEmailController.text = emailVal;
                      _state = AuthState.emailVerification;
                    });
                    try {
                      await ApiService.forgotPassword(email: emailVal);
                      _showSuccess('Код подтверждения отправлен повторно');
                    } catch (_) {}
                  }
                } finally {
                  setState(() => _isLoading = false);
                }
              }
            },
          ).animate().fadeIn(delay: 300.ms),
          
          const SizedBox(height: 16),
          
          DuolingoButton(
            text: 'СОЗДАТЬ АККАУНТ',
            isOutline: true,
            color: const Color(0xFF5AA703),
            onPressed: () {
              if (!_isLoading) {
                setState(() {
                  _state = AuthState.registerNameAge;
                });
              }
            },
          ).animate().fadeIn(delay: 350.ms),
        ],
      ),
    );
  }

  // --- 2. FORGOT PASSWORD VIEW ---
  Widget _buildForgotPasswordView() {
    return SingleChildScrollView(
      key: const ValueKey('forgot_password'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          const Text(
            'Восстановить пароль',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              fontFamily: 'Nunito',
              color: Color(0xFF2C2C2C),
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 12),
          Text(
            'Введи свою почту, и мы отправим ссылку для восстановления пароля',
            style: TextStyle(
              fontSize: 16,
              fontFamily: 'Nunito',
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 40),
          
          _buildTextField(
            hint: 'Электронная почта',
            icon: Icons.email_outlined,
            controller: _forgotEmailController,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 200.ms),
          
          const SizedBox(height: 36),
          
          DuolingoButton(
            text: _isLoading ? 'ЗАГРУЗКА...' : 'ОТПРАВИТЬ ССЫЛКУ',
            color: _isValid() && !_isLoading ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
            textColor: _isValid() && !_isLoading ? Colors.white : Colors.grey.shade500,
            onPressed: () async {
              if (_isValid() && !_isLoading) {
                setState(() => _isLoading = true);
                try {
                  final res = await ApiService.forgotPassword(
                    email: _forgotEmailController.text.trim(),
                  );
                  _showSuccess(res['message'] ?? 'Инструкции отправлены!');
                  setState(() {
                    _state = AuthState.forgotPasswordSent;
                  });
                } catch (e) {
                  _showError(e.toString());
                } finally {
                  setState(() => _isLoading = false);
                }
              }
            },
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }

  // --- 3. FORGOT PASSWORD SENT VIEW ---
  Widget _buildForgotPasswordSentView() {
    final bool isFormValid = _forgotCodeController.text.trim().length == 4 && _forgotNewPasswordController.text.length >= 6;

    return SingleChildScrollView(
      key: const ValueKey('forgot_password_sent'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Image.asset(
              'assets/logo_text_tilio.png',
              height: 48,
              fit: BoxFit.contain,
            ).animate().fadeIn(duration: 400.ms),
          ),
          const SizedBox(height: 32),
          
          const Text(
            'Сброс пароля',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              fontFamily: 'Nunito',
              color: Color(0xFF5AA703),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Введите 4-значный код подтверждения и новый пароль',
            style: TextStyle(
              fontSize: 15,
              fontFamily: 'Nunito',
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),

          _buildCodeField(_forgotCodeController, enabled: !_isLoading)
              .animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 20),

          _buildTextField(
            hint: 'Новый пароль (мин. 6 символов)',
            icon: Icons.lock_outline_rounded,
            controller: _forgotNewPasswordController,
            isPassword: true,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 28),
          
          DuolingoButton(
            text: _isLoading ? 'СОХРАНЕНИЕ...' : 'СБРОСИТЬ ПАРОЛЬ',
            color: isFormValid && !_isLoading ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
            textColor: isFormValid && !_isLoading ? Colors.white : Colors.grey.shade500,
            onPressed: () async {
              if (isFormValid && !_isLoading) {
                setState(() => _isLoading = true);
                try {
                  final res = await ApiService.resetPassword(
                    email: _forgotEmailController.text.trim(),
                    code: _forgotCodeController.text.trim(),
                    newPassword: _forgotNewPasswordController.text,
                  );
                  _showSuccess(res['message'] ?? 'Пароль изменен! Войдите с новым паролем');
                  setState(() {
                    _forgotEmailController.clear();
                    _forgotCodeController.clear();
                    _forgotNewPasswordController.clear();
                    _state = AuthState.login;
                  });
                } catch (e) {
                  _showError(e.toString());
                } finally {
                  setState(() => _isLoading = false);
                }
              }
            },
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 16),
          
          TextButton(
            onPressed: _isLoading ? null : () {
              setState(() {
                _forgotEmailController.clear();
                _forgotCodeController.clear();
                _forgotNewPasswordController.clear();
                _state = AuthState.login;
              });
            },
            child: const Text(
              'Вернуться ко входу',
              style: TextStyle(
                color: Color(0xFF5AA703),
                fontWeight: FontWeight.w900,
                fontFamily: 'Nunito',
                fontSize: 16,
              ),
            ),
          ).animate().fadeIn(delay: 350.ms),
        ],
      ),
    );
  }

  // --- 4. REGISTER: NAME & AGE VIEW ---
  Widget _buildRegisterNameAgeView() {
    return SingleChildScrollView(
      key: const ValueKey('register_name_age'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const Text(
            'Создать профиль',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              fontFamily: 'Nunito',
              color: Color(0xFF2C2C2C),
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Text(
            'Шаг 1 из 3: Как тебя зовут и сколько тебе лет?',
            style: TextStyle(
              fontSize: 16,
              fontFamily: 'Nunito',
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 36),
          
          _buildTextField(
            hint: 'Имя',
            icon: Icons.person_outline_rounded,
            controller: _registerNameController,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 150.ms),
          const SizedBox(height: 16),
          
          _buildTextField(
            hint: 'Возраст',
            icon: Icons.calendar_today_rounded,
            controller: _registerAgeController,
            keyboardType: TextInputType.number,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 200.ms),
          
          const SizedBox(height: 40),
          
          DuolingoButton(
            text: 'ПРОДОЛЖИТЬ',
            color: _isValid() && !_isLoading ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
            textColor: _isValid() && !_isLoading ? Colors.white : Colors.grey.shade500,
            onPressed: () {
              if (_isValid() && !_isLoading) {
                setState(() {
                  _state = AuthState.registerEmailPassword;
                });
              }
            },
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }

  // --- 5. REGISTER: EMAIL & PASSWORD VIEW ---
  Widget _buildRegisterEmailPasswordView() {
    return SingleChildScrollView(
      key: const ValueKey('register_email_password'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          const Text(
            'Создать профиль',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              fontFamily: 'Nunito',
              color: Color(0xFF2C2C2C),
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Text(
            'Шаг 2 из 3: Введи почту и пароль',
            style: TextStyle(
              fontSize: 16,
              fontFamily: 'Nunito',
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 36),
          
          _buildTextField(
            hint: 'Электронная почта',
            icon: Icons.email_outlined,
            controller: _registerEmailController,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 150.ms),
          const SizedBox(height: 16),
          
          _buildTextField(
            hint: 'Пароль',
            icon: Icons.lock_outline_rounded,
            controller: _registerPasswordController,
            isPassword: true,
            enabled: !_isLoading,
          ).animate().fadeIn(delay: 200.ms),
          
          const SizedBox(height: 40),
          
          DuolingoButton(
            text: _isLoading ? 'ЗАГРУЗКА...' : 'СОЗДАТЬ ПРОФИЛЬ',
            color: _isValid() && !_isLoading ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
            textColor: _isValid() && !_isLoading ? Colors.white : Colors.grey.shade500,
            onPressed: () async {
              if (_isValid() && !_isLoading) {
                setState(() => _isLoading = true);
                try {
                  final age = int.tryParse(_registerAgeController.text.trim()) ?? 0;
                  final res = await ApiService.register(
                    name: _registerNameController.text.trim(),
                    age: age,
                    email: _registerEmailController.text.trim(),
                    password: _registerPasswordController.text,
                  );
                  _showSuccess(res['message'] ?? 'Код подтверждения отправлен!');
                  setState(() {
                    _state = AuthState.emailVerification;
                  });
                } catch (e) {
                  _showError(e.toString());
                } finally {
                  setState(() => _isLoading = false);
                }
              }
            },
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }

  Widget _buildEmailVerificationView() {
    return SingleChildScrollView(
      key: const ValueKey('email_verification'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          Center(
            child: Image.asset(
              'assets/logo_text_tilio.png',
              height: 48,
              fit: BoxFit.contain,
            ).animate().fadeIn(duration: 400.ms),
          ),
          const SizedBox(height: 32),
          
          const Text(
            'Подтверди почту',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w900,
              fontFamily: 'Nunito',
              color: Color(0xFF5AA703),
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 10),
          Text(
            'Введите 4-значный код подтверждения, отправленный на ваш email',
            style: TextStyle(
              fontSize: 15,
              fontFamily: 'Nunito',
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms),
          const SizedBox(height: 32),
          
          _buildCodeField(_verificationCodeController, enabled: !_isLoading)
              .animate().fadeIn(delay: 200.ms),
          
          const SizedBox(height: 32),
          
          DuolingoButton(
            text: _isLoading ? 'ЗАГРУЗКА...' : 'ПОДТВЕРДИТЬ',
            color: _isValid() && !_isLoading ? const Color(0xFF5AA703) : const Color(0xFFE5E5E5),
            textColor: _isValid() && !_isLoading ? Colors.white : Colors.grey.shade500,
            onPressed: () async {
              if (_isValid() && !_isLoading) {
                setState(() => _isLoading = true);
                try {
                  final res = await ApiService.verify(
                    email: _registerEmailController.text.trim(),
                    code: _verificationCodeController.text.trim(),
                  );
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('user_email', _registerEmailController.text.trim());
                  _showSuccess(res['message'] ?? 'Почта успешно подтверждена!');
                  setState(() {
                    _state = AuthState.cheerSuccess;
                  });
                } catch (e) {
                  _showError(e.toString());
                } finally {
                  setState(() => _isLoading = false);
                }
              }
            },
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }

  // --- 7. CHEER SUCCESS VIEW (Mascot Encouragement) ---
  Widget _buildCheerSuccessView() {
    return SingleChildScrollView(
      key: const ValueKey('cheer_success'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          
          // Mascot cheering and waving happily
          const Center(
            child: MascotWidget(
              state: MascotState.cheering,
              speechBubbleText: 'Ура! Профиль создан!',
              width: 185,
              height: 185,
            ),
          ),
          const SizedBox(height: 28),
          
          const Text(
            'Добро пожаловать! 👋',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              fontFamily: 'Nunito',
              color: Color(0xFF2C2C2C),
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 12),
          Text(
            'Твой профиль успешно создан.\nТеперь всё готово к изучению казахского языка!',
            style: TextStyle(
              fontSize: 16,
              fontFamily: 'Nunito',
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 150.ms),
          const SizedBox(height: 52),
          
          DuolingoButton(
            text: 'ПРОДОЛЖИТЬ НА ГЛАВНУЮ',
            onPressed: () {
              context.go('/home');
            },
          ).animate().fadeIn(delay: 300.ms),
        ],
      ),
    );
  }

  // --- BEAUTIFUL 4-DIGIT CODE FIELD ---
  Widget _buildCodeField(TextEditingController controller, {bool enabled = true}) {
    return Center(
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFF7F7F7) : const Color(0xFFEFEFEF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5E5E5), width: 3),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: TextField(
          controller: controller,
          enabled: enabled,
          maxLength: 4,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 32,
            fontWeight: FontWeight.w900,
            color: Color(0xFF5AA703),
            letterSpacing: 22,
          ),
          decoration: const InputDecoration(
            counterText: '',
            border: InputBorder.none,
            contentPadding: EdgeInsets.only(left: 22),
          ),
        ),
      ),
    );
  }

  // --- REUSABLE DUOLINGO STYLE TEXT FIELD ---
  Widget _buildTextField({
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool isPassword = false,
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    bool enabled = true,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? const Color(0xFFF7F7F7) : const Color(0xFFEFEFEF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword,
        keyboardType: keyboardType,
        maxLength: maxLength,
        enabled: enabled,
        onChanged: (_) {
          setState(() {}); // Re-evaluate button state validity
        },
        style: TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w900,
          color: enabled ? const Color(0xFF4B4B4B) : Colors.grey,
        ),
        decoration: InputDecoration(
          counterText: '', // Hide default counter text
          hintText: hint,
          hintStyle: TextStyle(
            fontFamily: 'Nunito',
            color: Colors.grey.shade400,
            fontWeight: FontWeight.w900,
          ),
          prefixIcon: Icon(icon, color: Colors.grey.shade400),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        ),
      ),
    );
  }
}

// Speech Bubble and Arrow Painters directly copy-pasted or reused safely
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
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      );
    }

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
              fontSize: 20,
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
