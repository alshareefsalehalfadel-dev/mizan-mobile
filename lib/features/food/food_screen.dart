import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/utils/debouncer.dart';
import 'package:mizan_mobile/core/widgets/mizan_wheel_picker.dart';
import 'package:mizan_mobile/features/food/meal_vision_sheet.dart';

class FoodScreen extends StatefulWidget {
  const FoodScreen({
    super.key,
    required this.appState,
    this.autoOpenVision = false,
    this.onVisionOpened,
  });

  final AppState appState;
  final bool autoOpenVision;
  final VoidCallback? onVisionOpened;

  @override
  State<FoodScreen> createState() => _FoodScreenState();
}

class _FoodScreenState extends State<FoodScreen> {
  final _picker = ImagePicker();
  final _noteCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _searchDebouncer = Debouncer();
  int _searchSeq = 0;
  DateTime _mealDateTime = DateTime.now();
  List<Map<String, dynamic>> _foods = [];
  bool _analyzing = false;
  bool _searching = false;
  String? _statusMsg;
  String? _searchErrorMsg;

  Future<void> _pickMealDateTime() async {
    final picked = await showMizanDateTimeWheelPicker(
      context,
      initialDateTime: _mealDateTime,
      pastDays: 30,
      futureDays: 0,
      title: widget.appState.isArabic ? 'تاريخ ووقت الوجبة' : 'Meal Date & Time',
      isArabic: widget.appState.isArabic,
    );
    if (picked != null && mounted) {
      setState(() => _mealDateTime = picked);
    }
  }

  Future<void> _pickMealTimeOnly() async {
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

  @override
  void initState() {
    super.initState();
    _loadFoods('');
  }

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _noteCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFoods(String q) async {
    final seq = ++_searchSeq;
    setState(() {
      _searching = true;
      _searchErrorMsg = null;
    });
    try {
      final list = await widget.appState.api.searchFoods(q);
      if (!mounted || seq != _searchSeq) return;
      setState(() => _foods = list);
    } on MizanApiException catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(() => _searchErrorMsg = e.localizedMessage(isArabic: widget.appState.isArabic));
    } catch (_) {
    } finally {
      if (mounted && seq == _searchSeq) setState(() => _searching = false);
    }
  }

  Future<void> _scanMeal(ImageSource source) async {
    final isAr = widget.appState.isArabic;
    try {
      final picked = source == ImageSource.camera
          ? await _picker.pickImage(source: ImageSource.camera, maxWidth: 1280, maxHeight: 1280)
          : await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1280, maxHeight: 1280);
      if (picked == null) return;

      setState(() {
        _analyzing = true;
        _statusMsg = null;
      });

      final dataUrl = await widget.appState.api.compressImageToDataUrl(File(picked.path));
      final visionRes = await widget.appState.api.analyzeMealPhotos(
        photoDataUrls: [dataUrl],
        note: _noteCtrl.text.trim(),
        language: isAr ? 'ar' : 'en',
      );

      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => MealVisionSheet(
          appState: widget.appState,
          response: visionRes,
          initialMealDateTime: _mealDateTime,
          onSaved: () => _noteCtrl.clear(),
        ),
      );
    } on MizanApiException catch (e) {
      if (mounted) {
        if (e.statusCode == 422 || e.code == 'NON_FOOD_IMAGE') {
          setState(() => _statusMsg = isAr
              ? 'لم يتم التعرف على طعام واضح في الصورة. يرجى التقاط صورة واضحة للوجبة.'
              : 'No clear food detected in this photo. Please capture a clear meal photo.');
        } else if (e.statusCode == 429) {
          setState(() => _statusMsg = e.localizedMessage(isArabic: isAr));
        } else {
          setState(() => _statusMsg = e.localizedMessage(isArabic: isAr));
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMsg = e.toString());
      }
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    final isAr = widget.appState.isArabic;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: MizanAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: MizanResponsiveBody(
            maxWidth: 500,
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 118),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 14),
                  child: Text(
                    isAr ? 'إحصائياتي وتحليل الوجبات' : 'Stats & AI Meal Vision',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: p.heading,
                    ),
                  ),
                ),
                GlassCard(
                  dark: true,
                  padding: const EdgeInsetsDirectional.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isAr ? 'حلّل وجبتك بالكاميرا' : 'Analyze Your Meal by Photo',
                        style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isAr
                            ? 'صوّر طبقك وعدّل الغرامات بدقة قبل الحفظ. نطابق الأصناف مع قاعدة الأطعمة السورية.'
                            : 'Snap your meal and adjust exact gram weights before saving.',
                        style: const TextStyle(color: MizanColors.softMint, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _noteCtrl,
                        style: const TextStyle(color: MizanColors.forest),
                        decoration: InputDecoration(
                          hintText: isAr ? 'ملاحظة اختيارية (مثال: شاورما دجاج مع توم)' : 'Optional hint (e.g., grilled chicken + rice)',
                          hintStyle: const TextStyle(color: MizanColors.muted),
                          fillColor: Colors.white.withValues(alpha: 0.94),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: PressableScale(
                              onTap: _pickMealDateTime,
                              child: Container(
                                padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: MizanColors.softMint.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.schedule_rounded, color: MizanColors.softMint, size: 17),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        formatDisplayDateTime(_mealDateTime, isArabic: isAr),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const Icon(Icons.unfold_more_rounded, color: MizanColors.softMint, size: 16),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PressableScale(
                            onTap: _pickMealTimeOnly,
                            child: Container(
                              padding: const EdgeInsetsDirectional.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: MizanColors.softMint.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                isAr ? 'الوقت' : 'Time',
                                style: const TextStyle(
                                  color: MizanColors.softMint,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: PressableScale(
                              onTap: _analyzing ? null : () => _scanMeal(ImageSource.camera),
                              child: Container(
                                padding: const EdgeInsetsDirectional.symmetric(vertical: 13),
                                decoration: BoxDecoration(
                                  color: MizanColors.softMint,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.camera_alt_rounded, color: MizanColors.forest, size: 18),
                                    const SizedBox(width: 6),
                                    Text(isAr ? 'التقاط صورة' : 'Camera',
                                        style: const TextStyle(color: MizanColors.forest, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PressableScale(
                              onTap: _analyzing ? null : () => _scanMeal(ImageSource.gallery),
                              child: Container(
                                padding: const EdgeInsetsDirectional.symmetric(vertical: 13),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.photo_library_rounded, color: Colors.white, size: 18),
                                    const SizedBox(width: 6),
                                    Text(isAr ? 'المعرض' : 'Gallery',
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_analyzing) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(color: MizanColors.softMint),
                      ],
                      if (_statusMsg != null) ...[
                        const SizedBox(height: 10),
                        Text(_statusMsg!, style: const TextStyle(color: Color(0xFFFFD6A5), fontSize: 12)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  isAr ? 'قاعدة الأطعمة السورية والعالمية' : 'Syrian & Global Foods Database',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.heading),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => _searchDebouncer.run(() => _loadFoods(v)),
                  onSubmitted: (v) {
                    _searchDebouncer.cancel();
                    _loadFoods(v);
                  },
                  decoration: InputDecoration(
                    hintText: isAr ? 'ابحث عن: مقلوبة، كبة، فتة حمص...' : 'Search: Maqluba, Kibbeh, Fatteh...',
                    suffixIcon: IconButton(
                      icon: Icon(Icons.search_rounded, color: p.accent),
                      onPressed: () {
                        _searchDebouncer.cancel();
                        _loadFoods(_searchCtrl.text);
                      },
                    ),
                  ),
                ),
                if (_searchErrorMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _searchErrorMsg!,
                    style: const TextStyle(
                      color: Color(0xFFD97706),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (_searching)
                  const Center(child: Padding(padding: EdgeInsetsDirectional.all(20), child: CircularProgressIndicator()))
                else
                  ..._foods.map((f) {
                    final p100 = Map<String, dynamic>.from(f['nutritionPer100g'] as Map? ?? const {});
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 10),
                      child: GlassCard(
                        borderRadius: 20,
                        padding: const EdgeInsetsDirectional.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (isAr ? f['nameAr'] : f['nameEn']).toString(),
                                    style: TextStyle(fontWeight: FontWeight.w700, color: p.heading),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isAr ? 'لكل 100غ • معتمد' : 'per 100g • Verified',
                                    style: TextStyle(fontSize: 12, color: p.muted),
                                  ),
                                ],
                              ),
                            ),
                            LtrNumber(
                              '${p100['calories'] ?? 0} kcal',
                              style: TextStyle(fontWeight: FontWeight.w800, color: p.accent),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
