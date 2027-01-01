import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/age_restricted_screen.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';
import 'package:mizan_mobile/features/shell/app_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.appState,
    this.onCloseApp,
  });

  final AppState appState;
  final VoidCallback? onCloseApp;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  DateTime _dob = DateTime(1999, 5, 15);
  bool _isAdultConfirmed = false;
  bool _ageBlocked = false;
  final _nameCtrl = TextEditingController();
  final _heightCtrl = TextEditingController(text: '176');
  final _weightCtrl = TextEditingController(text: '82');
  Sex _sex = Sex.male;
  ActivityLevel _activity = ActivityLevel.moderate;
  NutritionGoalType _goal = NutritionGoalType.cutting;
  bool _isPregnant = false;
  bool _hasMedical = false;
  bool _hasEdRisk = false;
  String? _safetyError;
  DailyTargets? _targets;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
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
        _safetyError = null;
        if (safety.coppaBlocked) {
          _ageBlocked = true;
        }
      });
    }
  }

  void _next() {
    final isAr = widget.appState.isArabic;
    final dobIso = formatIsoDate(_dob);
    if (_step == 0) {
      try {
        final s = NutritionEngine.evaluateClinicalSafety(dob: dobIso);
        if (s.coppaBlocked) {
          setState(() => _ageBlocked = true);
          return;
        }
        if (!_isAdultConfirmed) {
          setState(() => _safetyError = isAr
              ? 'يرجى تأكيد أن عمرك 18 سنة أو أكثر للمتابعة.'
              : 'Please confirm that you are 18 years or older to continue.');
          return;
        }
        setState(() {
          _safetyError = null;
          _step = 1;
        });
      } catch (_) {
        setState(() => _safetyError = isAr ? 'اختر تاريخ ميلاد صحيح' : 'Select a valid date of birth');
      }
      return;
    }

    if (_step < 4) {
      setState(() => _step += 1);
      if (_step == 4) {
        final age = NutritionEngine.calculateAgeFromDob(dobIso);
        final s = NutritionEngine.evaluateClinicalSafety(
          dob: dobIso,
          isPregnant: _isPregnant,
          hasMedicalConditions: _hasMedical,
          hasEatingDisorderRisk: _hasEdRisk,
        );
        final computed = NutritionEngine.calculateDailyTargets(
          weightKg: double.tryParse(_weightCtrl.text) ?? 78,
          heightCm: double.tryParse(_heightCtrl.text) ?? 175,
          ageYears: age,
          sex: _sex,
          activityLevel: _activity,
          goal: s.safe ? _goal : NutritionGoalType.maintenance,
        );
        setState(() {
          _targets = computed;
          _safetyError = s.safe ? null : (isAr ? s.messageAr : s.messageEn);
        });
      }
      return;
    }

    if (_targets != null) {
      widget.appState.updateTargets(
        calories: _targets!.calories,
        proteinG: _targets!.proteinG,
        carbsG: _targets!.carbsG,
        fatG: _targets!.fatG,
      );
      if (widget.appState.isAuthenticated) {
        widget.appState.api.submitOnboarding({
          'dob': dobIso,
          'isAdultConfirmed': _isAdultConfirmed,
          'fullName': _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
          'sex': _sex.name,
          'heightCm': double.tryParse(_heightCtrl.text) ?? 175,
          'weightKg': double.tryParse(_weightCtrl.text) ?? 78,
          'activityLevel': _activity == ActivityLevel.veryActive ? 'very_active' : _activity.name,
          'goal': _goal.name,
          'isPregnant': _isPregnant,
          'hasMedicalConditions': _hasMedical,
          'hasEatingDisorderRisk': _hasEdRisk,
        }).catchError((_) => <String, dynamic>{});
      }
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => AppShell(appState: widget.appState)),
      (_) => false,
    );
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
        title: Text(isAr ? 'إعداد خطتك الذكية (${_step + 1}/5)' : 'Setup Plan (${_step + 1}/5)'),
      ),
      body: MizanAmbientBackground(
        child: SafeArea(
          child: MizanResponsiveBody(
            maxWidth: 480,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 20),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 5,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(99),
                    backgroundColor: p.ringTrack,
                    color: p.ringStart,
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.all(20),
                    child: GlassCard(
                      padding: const EdgeInsetsDirectional.all(20),
                      child: _buildStep(context, isAr),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.all(20),
                  child: PressableScale(
                    onTap: _next,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsetsDirectional.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [p.ctaStart, p.ctaEnd]),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.ctaBorder),
                      ),
                      child: Text(
                        _step == 4
                            ? (isAr ? 'الدخول إلى الرئيسية' : 'Enter Home Dashboard')
                            : (isAr ? 'متابعة' : 'Continue'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep(BuildContext context, bool isAr) {
    final p = context.mizan;
    if (_step == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isAr ? 'تأكيد العمر (18+ فقط)' : 'Age Confirmation (18+ Only)',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.heading),
          ),
          const SizedBox(height: 8),
          Text(
            isAr
                ? 'تطبيق ميزان مخصص للبالغين بعمر 18 سنة أو أكثر فقط حمايةً للقاصرين.'
                : 'MIZAN is strictly for adults aged 18 and older to protect minors.',
            style: TextStyle(color: p.muted),
          ),
          const SizedBox(height: 16),
          MizanPickerField(
            label: isAr ? 'تاريخ الميلاد' : 'Date of Birth',
            value: formatDisplayDate(_dob, isArabic: isAr),
            icon: Icons.cake_outlined,
            onTap: _pickDob,
          ),
          const SizedBox(height: 10),
          CheckboxListTile(
            value: _isAdultConfirmed,
            onChanged: (v) => setState(() {
              _isAdultConfirmed = v ?? false;
              _safetyError = null;
            }),
            contentPadding: EdgeInsetsDirectional.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: MizanColors.mizanGreen,
            title: Text(
              isAr
                  ? 'أؤكد أن عمري 18 سنة أو أكثر'
                  : 'I confirm I am 18 years or older',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.heading),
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
          if (_safetyError != null) ...[
            const SizedBox(height: 8),
            Text(_safetyError!, style: const TextStyle(color: MizanColors.danger, fontWeight: FontWeight.w600)),
          ],
        ],
      );
    }
    if (_step == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(isAr ? 'البيانات الشخصية' : 'Personal Metrics',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.heading)),
          const SizedBox(height: 12),
          TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: isAr ? 'الاسم' : 'Name')),
          const SizedBox(height: 12),
          SegmentedButton<Sex>(
            segments: [
              ButtonSegment(value: Sex.male, label: Text(isAr ? 'ذكر' : 'Male')),
              ButtonSegment(value: Sex.female, label: Text(isAr ? 'أنثى' : 'Female')),
            ],
            selected: {_sex},
            onSelectionChanged: (v) => setState(() => _sex = v.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _heightCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: isAr ? 'الطول (سم)' : 'Height (cm)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _weightCtrl,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: isAr ? 'الوزن (كغ)' : 'Weight (kg)'),
          ),
        ],
      );
    }
    if (_step == 2) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(isAr ? 'فحص السلامة السريرية' : 'Clinical Safety Check',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.heading)),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _isPregnant,
            onChanged: (v) => setState(() => _isPregnant = v ?? false),
            title: Text(isAr ? 'حمل أو رضاعة' : 'Pregnancy or lactation'),
          ),
          CheckboxListTile(
            value: _hasMedical,
            onChanged: (v) => setState(() => _hasMedical = v ?? false),
            title: Text(isAr ? 'حالات طبية مزمنة (سكري/كلى/قلب)' : 'Chronic medical conditions'),
          ),
          CheckboxListTile(
            value: _hasEdRisk,
            onChanged: (v) => setState(() => _hasEdRisk = v ?? false),
            title: Text(isAr ? 'تاريخ اضطرابات أكل' : 'History of eating disorders'),
          ),
        ],
      );
    }
    if (_step == 3) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(isAr ? 'هدفك ومستوى النشاط' : 'Goal & Activity',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.heading)),
          const SizedBox(height: 12),
          DropdownButtonFormField<NutritionGoalType>(
            initialValue: _goal,
            decoration: InputDecoration(labelText: isAr ? 'الهدف' : 'Goal'),
            items: [
              DropdownMenuItem(value: NutritionGoalType.cutting, child: Text(isAr ? 'تنشيف / خسارة وزن' : 'Cutting')),
              DropdownMenuItem(value: NutritionGoalType.maintenance, child: Text(isAr ? 'محافظة' : 'Maintenance')),
              DropdownMenuItem(value: NutritionGoalType.bulking, child: Text(isAr ? 'تضخيم / بناء عضل' : 'Bulking')),
            ],
            onChanged: (v) => setState(() => _goal = v ?? _goal),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ActivityLevel>(
            initialValue: _activity,
            decoration: InputDecoration(labelText: isAr ? 'النشاط' : 'Activity'),
            items: [
              DropdownMenuItem(value: ActivityLevel.sedentary, child: Text(isAr ? 'خامل' : 'Sedentary')),
              DropdownMenuItem(value: ActivityLevel.light, child: Text(isAr ? 'خفيف' : 'Light')),
              DropdownMenuItem(value: ActivityLevel.moderate, child: Text(isAr ? 'متوسط' : 'Moderate')),
              DropdownMenuItem(value: ActivityLevel.active, child: Text(isAr ? 'نشط' : 'Active')),
              DropdownMenuItem(value: ActivityLevel.veryActive, child: Text(isAr ? 'نشط جداً' : 'Very Active')),
            ],
            onChanged: (v) => setState(() => _activity = v ?? _activity),
          ),
        ],
      );
    }

    final t = _targets!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(isAr ? 'احتياجك اليومي المحسوب بدقة' : 'Your Deterministic Daily Needs',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.heading)),
        const SizedBox(height: 12),
        if (_safetyError != null)
          Container(
            margin: const EdgeInsetsDirectional.only(bottom: 12),
            padding: const EdgeInsetsDirectional.all(12),
            decoration: BoxDecoration(
              color: p.carbs.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(_safetyError!),
          ),
        LtrNumber(
          '${t.calories} kcal',
          style: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: p.heading),
        ),
        const SizedBox(height: 8),
        Text(
          isAr ? 'BMR: ${t.bmr} • TDEE: ${t.tdee}' : 'BMR: ${t.bmr} • TDEE: ${t.tdee}',
          style: TextStyle(color: p.muted),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _macroPill(context, isAr ? 'البروتين' : 'Protein', '${t.proteinG.round()}g', p.protein),
            const SizedBox(width: 8),
            _macroPill(context, isAr ? 'الكارب' : 'Carbs', '${t.carbsG.round()}g', p.carbs),
            const SizedBox(width: 8),
            _macroPill(context, isAr ? 'الدهون' : 'Fat', '${t.fatG.round()}g', p.fat),
          ],
        ),
      ],
    );
  }

  Widget _macroPill(BuildContext context, String label, String value, Color color) {
    final p = context.mizan;
    return Expanded(
      child: Container(
        padding: const EdgeInsetsDirectional.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: p.isDark ? 0.18 : 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 12, color: p.muted)),
            const SizedBox(height: 4),
            LtrNumber(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: color)),
          ],
        ),
      ),
    );
  }
}
