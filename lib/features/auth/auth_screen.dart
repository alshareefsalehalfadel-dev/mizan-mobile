import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/features/shell/app_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.appState, this.initialSignUp = false});

  final AppState appState;
  final bool initialSignUp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _dobCtrl = TextEditingController(text: '1999-05-15');
  late bool _isSignUp = widget.initialSignUp;
  bool _busy = false;
  bool _coppaBlocked = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    _dobCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final isAr = widget.appState.isArabic;

    try {
      if (_isSignUp) {
        // Neutral COPPA <13 age gate BEFORE sending PII
        final safety = NutritionEngine.evaluateClinicalSafety(dob: _dobCtrl.text.trim());
        if (safety.coppaBlocked) {
          setState(() {
            _coppaBlocked = true;
            _error = isAr ? safety.messageAr : safety.messageEn;
          });
          return;
        }
        final res = await widget.appState.api.signup(
          dob: _dobCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text,
          fullName: _nameCtrl.text.trim(),
          preferredLanguage: isAr ? 'ar' : 'en',
        );
        await widget.appState.setAuthenticatedSession(res);
      } else {
        final res = await widget.appState.api.login(
          _emailCtrl.text.trim(),
          _passCtrl.text,
        );
        await widget.appState.setAuthenticatedSession(res);
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => AppShell(appState: widget.appState)),
        (_) => false,
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.appState.isArabic;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSignUp
            ? (isAr ? 'إنشاء حساب' : 'Create Account')
            : (isAr ? 'تسجيل الدخول' : 'Sign In')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(20),
          child: GlassCard(
            padding: const EdgeInsetsDirectional.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Image.asset(
                    'assets/brand/Milan logo.png',
                    height: 56,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 16),
                if (_coppaBlocked) ...[
                  Container(
                    padding: const EdgeInsetsDirectional.all(14),
                    decoration: BoxDecoration(
                      color: MizanColors.danger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      _error ?? '',
                      style: const TextStyle(color: MizanColors.danger, fontWeight: FontWeight.w600),
                    ),
                  ),
                ] else ...[
                  if (_isSignUp) ...[
                    TextField(
                      controller: _dobCtrl,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: isAr ? 'تاريخ الميلاد (YYYY-MM-DD)' : 'Date of Birth (YYYY-MM-DD)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameCtrl,
                      decoration: InputDecoration(
                        labelText: isAr ? 'الاسم الكامل' : 'Full Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: isAr ? 'البريد الإلكتروني' : 'Email',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: isAr ? 'كلمة المرور' : 'Password',
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: MizanColors.danger, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 20),
                  PressableScale(
                    onTap: _busy ? null : _submit,
                    child: Container(
                      padding: const EdgeInsetsDirectional.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        color: MizanColors.mizanGreen,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isSignUp
                                    ? (isAr ? 'إنشاء الحساب' : 'Sign Up')
                                    : (isAr ? 'دخول' : 'Sign In'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => setState(() {
                      _isSignUp = !_isSignUp;
                      _error = null;
                    }),
                    child: Text(
                      _isSignUp
                          ? (isAr ? 'لديك حساب بالفعل؟ تسجيل الدخول' : 'Already have an account? Sign In')
                          : (isAr ? 'مستخدم جديد؟ أنشئ حساباً' : 'New here? Create an account'),
                      style: const TextStyle(color: MizanColors.forest),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
