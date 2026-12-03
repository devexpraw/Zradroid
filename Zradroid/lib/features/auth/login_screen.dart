
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/localization/language_controller.dart';
import '../../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  final LanguageController languageController;

  const LoginScreen({
    super.key,
    required this.languageController,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;
  bool _initializing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeGoogleSignIn();
  }

  Future<void> _initializeGoogleSignIn() async {
    try {
      await GoogleSignIn.instance.initialize();
    } catch (e) {
      _error = 'Google Sign-In initialization failed.';
    }

    if (mounted) {
      setState(() => _initializing = false);
    }
  }

  String _text(String key) {
    final code = widget.languageController.locale.languageCode;

    const translations = {
      'en': {
        'welcome': 'Welcome to Zradroid',
        'subtitle': 'Sign in to manage your connected devices',
        'google': 'Continue with Google',
        'language': 'Language',
        'loading': 'Please wait...',
        'error': 'Sign-in failed. Please try again.',
      },
      'id': {
        'welcome': 'Selamat datang di Zradroid',
        'subtitle': 'Masuk untuk mengelola perangkat terhubung',
        'google': 'Lanjutkan dengan Google',
        'language': 'Bahasa',
        'loading': 'Mohon tunggu...',
        'error': 'Login gagal. Silakan coba lagi.',
      },
      'hi': {
        'welcome': 'Zradroid में आपका स्वागत है',
        'subtitle': 'अपने जुड़े डिवाइस प्रबंधित करने के लिए साइन इन करें',
        'google': 'Google से जारी रखें',
        'language': 'भाषा',
        'loading': 'कृपया प्रतीक्षा करें...',
        'error': 'साइन इन विफल हुआ। फिर प्रयास करें।',
      },
      'th': {
        'welcome': 'ยินดีต้อนรับสู่ Zradroid',
        'subtitle': 'ลงชื่อเข้าใช้เพื่อจัดการอุปกรณ์ที่เชื่อมต่อ',
        'google': 'ดำเนินการต่อด้วย Google',
        'language': 'ภาษา',
        'loading': 'กรุณารอสักครู่...',
        'error': 'เข้าสู่ระบบไม่สำเร็จ กรุณาลองอีกครั้ง',
      },
      'vi': {
        'welcome': 'Chào mừng đến với Zradroid',
        'subtitle': 'Đăng nhập để quản lý các thiết bị đã kết nối',
        'google': 'Tiếp tục với Google',
        'language': 'Ngôn ngữ',
        'loading': 'Vui lòng đợi...',
        'error': 'Đăng nhập thất bại. Vui lòng thử lại.',
      },
      'ar': {
        'welcome': 'مرحباً بك في Zradroid',
        'subtitle': 'سجل الدخول لإدارة أجهزتك المتصلة',
        'google': 'المتابعة باستخدام Google',
        'language': 'اللغة',
        'loading': 'يرجى الانتظار...',
        'error': 'فشل تسجيل الدخول. حاول مرة أخرى.',
      },
    };

    return translations[code]?[key] ??
        translations['en']![key]!;
  }

  Future<void> _signInWithGoogle() async {
    if (_loading || _initializing) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final GoogleSignInAccount account =
          await GoogleSignIn.instance.authenticate();

      final GoogleSignInAuthentication googleAuth =
          account.authentication;

      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        throw Exception('Google ID token is unavailable.');
      }

      final OAuthCredential credential =
          GoogleAuthProvider.credential(
        idToken: idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(
        credential,
      );
    } on FirebaseAuthException catch (e) {
      _error = e.message ?? _text('error');
    } catch (e) {
      _error = _text('error');
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = widget.languageController;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: AppTheme.cyan.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.shield_rounded,
                      size: 52,
                      color: AppTheme.cyan,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Zradroid',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _text('welcome'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _text('subtitle'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 38),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: _loading || _initializing
                          ? null
                          : _signInWithGoogle,
                      icon: _loading || _initializing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.g_mobiledata, size: 30),
                      label: Text(
                        _loading || _initializing
                            ? _text('loading')
                            : _text('google'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        disabledBackgroundColor: Colors.white24,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 18),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 36),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.language,
                        color: AppTheme.cyan,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _text('language'),
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(width: 12),
                      DropdownButton<String>(
                        value: language.locale.languageCode,
                        dropdownColor: AppTheme.card,
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(
                            value: 'en',
                            child: Text('English'),
                          ),
                          DropdownMenuItem(
                            value: 'id',
                            child: Text('Indonesia'),
                          ),
                          DropdownMenuItem(
                            value: 'hi',
                            child: Text('हिन्दी'),
                          ),
                          DropdownMenuItem(
                            value: 'th',
                            child: Text('ไทย'),
                          ),
                          DropdownMenuItem(
                            value: 'vi',
                            child: Text('Tiếng Việt'),
                          ),
                          DropdownMenuItem(
                            value: 'ar',
                            child: Text('العربية'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            language.changeLanguage(value);
                            setState(() {});
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
