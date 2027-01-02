import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';

class MealVisionSheet extends StatefulWidget {
  const MealVisionSheet({
    super.key,
    required this.appState,
    required this.response,
    required this.onSaved,
    this.initialMealDateTime,
  });

  final AppState appState;
  final MealVisionResponse response;
  final VoidCallback onSaved;
  final DateTime? initialMealDateTime;

  @override
  State<MealVisionSheet> createState() => _MealVisionSheetState();
}

class _MealVisionSheetState extends State<MealVisionSheet> {
  late final List<MealVisionItem> _items = List.of(widget.response.items);
  late final List<HiddenIngredientPrompt> _hidden =
      List.of(widget.response.hiddenIngredients);
  late DateTime _mealDateTime = widget.initialMealDateTime ?? DateTime.now();
  String _slot = 'lunch';
  bool _saving = false;
  String? _error;

  Future<void> _pickDateTime() async {
    final picked = await showMizanDateTimeWheelPicker(
      context,
      initialDateTime: _mealDateTime,
      pastDays: 30,
      futureDays: 0,
      title: widget.appState.isArabic ? 'وقت وتاريخ الوجبة' : 'Meal Date & Time',
      isArabic: widget.appState.isArabic,
    );
    if (picked != null && mounted) {
      setState(() => _mealDateTime = picked);
    }
  }

  Future<void> _pickTimeOnly() async {
    final picked = await showMizanTimeWheelPicker(
      context,
      initialTime: TimeOfDay.fromDateTime(_mealDateTime),
      title: widget.appState.isArabic ? 'تعديل وقت الوجبة' : 'Adjust Meal Time',
      isArabic: widget.appState.isArabic,
    );
    if (picked != null && mounted) {
      setState(() {
        _mealDateTime = DateTime(
          _mealDateTime.year,
          _mealDateTime.month,
          _mealDateTime.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  Macros get _totals => NutritionEngine.calculateMealVisionTotals(
        items: _items,
        hiddenIngredients: _hidden,
      );

  Future<void> _addMissingItem() async {
    final isAr = widget.appState.isArabic;
    final nameCtrl = TextEditingController();
    final gramsCtrl = TextEditingController(text: '100');
    final kcalCtrl = TextEditingController(text: '150');
    final proteinCtrl = TextEditingController(text: '8');

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'إضافة صنف لم يظهر' : 'Add Missing Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: isAr ? 'اسم الصنف' : 'Food Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: gramsCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: isAr ? 'الوزن (غ)' : 'Grams'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: kcalCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: isAr ? 'السعرات لكل 100غ' : 'kcal / 100g'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: proteinCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: isAr ? 'بروتين لكل 100غ' : 'Protein / 100g'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(isAr ? 'إلغاء' : 'Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isAr ? 'إضافة' : 'Add'),
          ),
        ],
      ),
    );

    if (added == true && nameCtrl.text.trim().isNotEmpty) {
      setState(() {
        _items.add(
          MealVisionItem(
            id: 'manual-${DateTime.now().millisecondsSinceEpoch}',
            nameAr: nameCtrl.text.trim(),
            nameEn: nameCtrl.text.trim(),
            grams: (double.tryParse(gramsCtrl.text) ?? 100).clamp(1, 2000),
            state: 'cooked',
            supportsRawCookedToggle: false,
            per100gCooked: Macros(
              kcal: (double.tryParse(kcalCtrl.text) ?? 150).clamp(0, 900),
              proteinG: (double.tryParse(proteinCtrl.text) ?? 0).clamp(0, 100),
              carbsG: 10,
              fatG: 5,
            ),
            source: 'ai_estimate',
            confidence: 1.0,
          ),
        );
      });
    }
    nameCtrl.dispose();
    gramsCtrl.dispose();
    kcalCtrl.dispose();
    proteinCtrl.dispose();
  }

  Future<void> _confirmSave() async {
    if (_items.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final isAr = widget.appState.isArabic;

    try {
      final ingredients = <Map<String, dynamic>>[
        ..._items.map((item) {
          final p100 = item.activePer100g;
          return {
            'nameAr': item.nameAr,
            'nameEn': item.nameEn,
            'grams': item.grams.clamp(1, 5000),
            'prepState': item.state,
            'dataSource': item.source == 'verified_db' ? 'syrian_db' : 'ai_vision_estimate',
            'nutritionPer100gOverride': {
              'calories': p100.kcal,
              'proteinG': p100.proteinG,
              'carbsG': p100.carbsG,
              'fatG': p100.fatG,
            },
          };
        }),
        ..._hidden.where((h) => h.included && h.grams > 0).map((h) => {
              'nameAr': h.nameAr,
              'nameEn': h.nameEn,
              'grams': h.grams.clamp(1, 500),
              'prepState': 'cooked',
              'dataSource': 'user_manual',
              'nutritionPer100gOverride': {
                'calories': h.per100g.kcal,
                'proteinG': h.per100g.proteinG,
                'carbsG': h.per100g.carbsG,
                'fatG': h.per100g.fatG,
              },
            }),
      ];

      await widget.appState.api.saveMeal({
        'confirmed': true,
        'slot': _slot,
        'dateKey': formatIsoDate(_mealDateTime),
        'titleAr': widget.response.mealSuggestionAr,
        'titleEn': widget.response.mealSuggestionEn,
        'estimationMode': 'ai_plus_correction',
        'ingredients': ingredients,
        'notes':
            'Meal time: ${formatDisplayTime(TimeOfDay.fromDateTime(_mealDateTime), isArabic: false)}',
      });

      await widget.appState.refreshDashboard();
      if (!mounted) return;
      widget.onSaved();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'تم حفظ الوجبة في يومياتك بنجاح!' : 'Meal saved to your log!'),
          backgroundColor: MizanColors.mizanGreen,
        ),
      );
    } on MizanApiException catch (e) {
      if (mounted) setState(() => _error = e.localizedMessage(isArabic: isAr));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    final isAr = widget.appState.isArabic;
    final totals = _totals;

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollCtrl) {
        return Container(
          decoration: BoxDecoration(
            color: p.surfaceElevated,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: p.divider,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? widget.response.mealSuggestionAr : widget.response.mealSuggestionEn,
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.heading),
                          ),
                          Text(
                            widget.response.mode == 'workers_ai' ||
                                    widget.response.mode == 'live_ai'
                                ? (isAr ? 'تحليل حي بالذكاء الاصطناعي' : 'Live AI Vision')
                                : (isAr ? 'تحليل محلي احتياطي' : 'Deterministic Estimate Mode'),
                            style: TextStyle(fontSize: 12, color: p.accent),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: p.heading),
                    ),
                  ],
                ),
              ),
              if (widget.response.lowConfidenceWarning)
                Container(
                  margin: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: p.carbs.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: p.carbs.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: MizanColors.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'تقدير منخفض الدقة — يرجى التحقق من الوزن بدقة قبل الحفظ'
                              : 'Low-confidence estimate — please verify exact weights before saving.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: p.heading,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 16),
                  children: [
                    SegmentedButton<String>(
                      segments: [
                        ButtonSegment(value: 'breakfast', label: Text(isAr ? 'فطور' : 'Breakfast')),
                        ButtonSegment(value: 'lunch', label: Text(isAr ? 'غداء' : 'Lunch')),
                        ButtonSegment(value: 'dinner', label: Text(isAr ? 'عشاء' : 'Dinner')),
                        ButtonSegment(value: 'snack', label: Text(isAr ? 'سناك' : 'Snack')),
                      ],
                      selected: {_slot},
                      onSelectionChanged: (v) => setState(() => _slot = v.first),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: MizanPickerField(
                            label: isAr ? 'تاريخ ووقت الوجبة' : 'Meal Date & Time',
                            value: formatDisplayDateTime(_mealDateTime, isArabic: isAr),
                            icon: Icons.schedule_rounded,
                            onTap: _pickDateTime,
                          ),
                        ),
                        const SizedBox(width: 8),
                        PressableScale(
                          onTap: _pickTimeOnly,
                          child: Container(
                            height: 60,
                            padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: p.accentSoftBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: p.accent.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.access_time_rounded, color: p.heading, size: 18),
                                const SizedBox(height: 2),
                                Text(
                                  isAr ? 'الوقت' : 'Time',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: p.heading,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(_items.length, (i) {
                      final item = _items[i];
                      final m = item.computedMacros;
                      final verified = item.source == 'verified_db';
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 12),
                        child: GlassCard(
                          borderRadius: 20,
                          padding: const EdgeInsetsDirectional.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      isAr ? item.nameAr : item.nameEn,
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.heading),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: (verified ? p.ringStart : p.carbs)
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${verified ? (isAr ? 'معتمد' : 'Verified') : (isAr ? 'تقدير ذكي' : 'AI')} ${(item.confidence * 100).round()}%',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: verified ? p.accent : p.carbs,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded, color: MizanColors.danger, size: 20),
                                    onPressed: () => setState(() => _items.removeAt(i)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  LtrNumber('${m.kcal.round()} kcal', style: TextStyle(fontWeight: FontWeight.w800, color: p.heading)),
                                  LtrNumber('P ${m.proteinG}g', style: TextStyle(color: p.protein, fontWeight: FontWeight.w600)),
                                  LtrNumber('C ${m.carbsG}g', style: TextStyle(color: p.carbs, fontWeight: FontWeight.w600)),
                                  LtrNumber('F ${m.fatG}g', style: TextStyle(color: p.fat, fontWeight: FontWeight.w600)),
                                ],
                              ),
                              if (item.supportsRawCookedToggle) ...[
                                const SizedBox(height: 10),
                                SegmentedButton<String>(
                                  segments: [
                                    ButtonSegment(value: 'cooked', label: Text(isAr ? 'مطبوخ' : 'Cooked')),
                                    ButtonSegment(value: 'raw', label: Text(isAr ? 'نيء' : 'Raw')),
                                  ],
                                  selected: {item.state},
                                  onSelectionChanged: (v) => setState(() => item.state = v.first),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _stepBtn(context, '-50', () => setState(() => item.grams = (item.grams - 50).clamp(5, 2000))),
                                  const SizedBox(width: 6),
                                  _stepBtn(context, '-10', () => setState(() => item.grams = (item.grams - 10).clamp(5, 2000))),
                                  const Spacer(),
                                  LtrNumber(
                                    '${item.grams.round()} g',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.heading),
                                  ),
                                  const Spacer(),
                                  _stepBtn(context, '+10', () => setState(() => item.grams = (item.grams + 10).clamp(5, 2000))),
                                  const SizedBox(width: 6),
                                  _stepBtn(context, '+50', () => setState(() => item.grams = (item.grams + 50).clamp(5, 2000))),
                                ],
                              ),
                              Slider(
                                value: item.grams.clamp(5, 600),
                                min: 5,
                                max: 600,
                                activeColor: p.ringStart,
                                onChanged: (val) => setState(() => item.grams = val.roundToDouble()),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    OutlinedButton.icon(
                      onPressed: _addMissingItem,
                      icon: const Icon(Icons.add_rounded),
                      label: Text(isAr ? 'إضافة صنف لم يظهر' : 'Add Missing Item'),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      isAr ? 'مكوّنات مخفية (زيت / صوص)' : 'Hidden ingredients (oil / sauce)',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: p.heading),
                    ),
                    const SizedBox(height: 8),
                    ..._hidden.map((h) => GlassCard(
                          borderRadius: 18,
                          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 6),
                          child: Row(
                            children: [
                              Checkbox(
                                value: h.included,
                                activeColor: MizanColors.mizanGreen,
                                onChanged: (v) => setState(() => h.included = v ?? false),
                              ),
                              Expanded(
                                child: Text(isAr ? h.nameAr : h.nameEn, style: TextStyle(fontWeight: FontWeight.w600, color: p.heading)),
                              ),
                              _stepBtn(context, '-', () => setState(() => h.grams = (h.grams - 5).clamp(5, 100))),
                              Padding(
                                padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
                                child: LtrNumber('${h.grams.round()}g', style: TextStyle(color: p.heading)),
                              ),
                              _stepBtn(context, '+', () => setState(() => h.grams = (h.grams + 5).clamp(5, 100))),
                            ],
                          ),
                        )),
                    const SizedBox(height: 10),
                    Text(
                      isAr ? widget.response.disclaimerAr : widget.response.disclaimerEn,
                      style: TextStyle(fontSize: 12, color: p.muted),
                      textAlign: TextAlign.center,
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!, style: const TextStyle(color: MizanColors.danger), textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
              // Instant Deterministic Live Total Bar + Explicit Save
              Container(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 20),
                decoration: BoxDecoration(
                  color: p.isDark ? MizanColors.darkSurface : Colors.white,
                  border: Border(top: BorderSide(color: p.divider)),
                  boxShadow: [
                    BoxShadow(
                      color: p.glassShadow,
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          LtrNumber('${totals.kcal.round()} kcal', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.heading)),
                          LtrNumber('P ${totals.proteinG}g', style: TextStyle(color: p.protein, fontWeight: FontWeight.w700)),
                          LtrNumber('C ${totals.carbsG}g', style: TextStyle(color: p.carbs, fontWeight: FontWeight.w700)),
                          LtrNumber('F ${totals.fatG}g', style: TextStyle(color: p.fat, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      PressableScale(
                        onTap: _saving ? null : _confirmSave,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsetsDirectional.symmetric(vertical: 15),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [p.ctaStart, p.ctaEnd]),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: _saving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : Text(
                                    isAr ? 'تأكيد وحفظ في اليوميات' : 'Confirm & Save to Log',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stepBtn(BuildContext context, String label, VoidCallback onTap) {
    final p = context.mizan;
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: p.accentSoftBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: p.heading, fontSize: 12)),
      ),
    );
  }
}
