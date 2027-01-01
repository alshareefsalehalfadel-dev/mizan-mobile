import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/age_restricted_screen.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';
import 'package:mizan_mobile/features/shell/app_shell.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.appState,
    this.initialSignUp = false,
    this.onCloseApp,
  });

  final AppState appState;
  final bool initialSignUp;
  final VoidCallback? onCloseApp;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  DateTime _dob = DateTime(1999, 5, 15);
  late bool _isSignUp = widget.initialSignUp;
  bool _isAdultConfirmed = false;
  bool _busy = false;
  bool _ageBlocked = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final picked = await showMizanDateWheelPicker(
      context,
      initialDate: _dob,
      minDate: DateTime(1920, 1, 1),
      maxDate: DateTime.now(),
      title: widget.appState.isArabic ? 'تاريخ الميلاد' : 'Date of Birth',
      isArabic: widget.appState.isArabic,
    );
    if (picked != null && mounted) {
      final safety = NutritionEngine.evaluateClinicalSafety(dob: formatIsoDate(picked));
      setState(() {
        _dob = picked;
        _error = null;
        if (safety.coppaBlocked) {
          _ageBlocked = true;
        }
      });
    }
  }

  Future<void> _submit() async {
    final isAr = widget.appState.isArabic;

    if (_isSignUp) {
      final dobIso = formatIsoDate(_dob);
      // Strict 18+ child-safety gate BEFORE sending any PII
      final safety = NutritionEngine.evaluateClinicalSafety(dob: dobIso);
      if (safety.coppaBlocked) {
        setState(() {
          _ageBlocked = true;
        });
        return;
      }
      if (!_isAdultConfirmed) {
        setState(() {
          _error = isAr
              ? 'يرجى تأكيد أن عمرك 18 سنة أو أكثر للمتابعة.'
              : 'Please confirm that you are 18 years or older to continue.';
        });
        return;
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_isSignUp) {
        final dobIso = formatIsoDate(_dob);
        final res = await widget.appState.api.signup(
          dob: dobIso,
          isAdultConfirmed: _isAdultConfirmed,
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
    } on MizanApiException catch (e) {
      if (e.code == 'AGE_RESTRICTED' || e.statusCode == 403) {
        setState(() => _ageBlocked = true);
      } else {
        setState(() => _error = e.message);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    final isAr = widget.appState.isArabic;
    if (_ageBlocked) {
      return MizanAgeRestrictedView(
        isArabic: isAr,
        onCloseApp: widget.onCloseApp,
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(_isSignUp
            ? (isAr ? 'إنشاء حساب' : 'Create Account')
            : (isAr ? 'تسجيل الدخول' : 'Sign In')),
      ),
      body: MizanAmbientBackground(
        child: SafeArea(
          child: MizanResponsiveBody(
            maxWidth: 480,
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(20),
              child: GlassCard(
                padding: const EdgeInsetsDirectional.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(
                      child: MizanBrandLogo(markHeight: 42),
                    ),
                    const SizedBox(height: 18),
                    if (_isSignUp) ...[
                      MizanPickerField(
                        label: isAr ? 'تاريخ الميلاد (18+ فقط)' : 'Date of Birth (18+ only)',
                        value: formatDisplayDate(_dob, isArabic: isAr),
                        icon: Icons.cake_outlined,
                        onTap: _pickDob,
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        value: _isAdultConfirmed,
                        onChanged: (v) => setState(() {
                          _isAdultConfirmed = v ?? false;
                          _error = null;
                        }),
                        contentPadding: EdgeInsetsDirectional.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: MizanColors.mizanGreen,
                        title: Text(
                          isAr
                              ? 'أؤكد أن عمري 18 سنة أو أكثر'
                              : 'I confirm I am 18 years or older',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: p.heading,
                          ),
                        ),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => setState(() => _ageBlocked = true),
                          icon: Icon(Icons.shield_outlined, size: 16, color: p.muted),
                          label: Text(
                            isAr ? 'أقل من 18 سنة' : 'Under 18',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.muted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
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
                          gradient: (!_isSignUp || _isAdultConfirmed)
                              ? LinearGradient(colors: [p.ctaStart, p.ctaEnd])
                              : null,
                          color: (!_isSignUp || _isAdultConfirmed)
                              ? null
                              : MizanColors.mizanGreen.withValues(alpha: 0.45),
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
                        style: TextStyle(color: p.accent, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
