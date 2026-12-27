import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({String? query, String? barcode}) async {
    setState(() => _loading = true);
    try {
      final list = await widget.appState.api.discoverProducts(query: query, barcode: barcode);
      if (mounted) setState(() => _products = list);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openScanner() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => _BarcodeScannerPage(isArabic: widget.appState.isArabic)),
    );
    if (code != null && code.isNotEmpty) {
      _searchCtrl.text = code;
      await _load(barcode: code);
    }
  }

  void _showProductDetail(Map<String, dynamic> p) {
    final isAr = widget.appState.isArabic;
    final n100 = Map<String, dynamic>.from(p['nutritionPer100g'] as Map? ?? const {});
    final macros = Macros(
      kcal: (n100['calories'] ?? 0).toDouble(),
      proteinG: (n100['proteinG'] ?? 0).toDouble(),
      carbsG: (n100['carbsG'] ?? 0).toDouble(),
      fatG: (n100['fatG'] ?? 0).toDouble(),
    );
    final consumed = (widget.appState.summary['calories'] ?? 0).toDouble();
    final smart = NutritionEngine.calculateSmartPortion(
      per100g: macros,
      remainingCalories: widget.appState.targetCalories.toDouble() - consumed,
      remainingProteinG: widget.appState.targetProteinG - (widget.appState.summary['proteinG'] ?? 0).toDouble(),
      remainingCarbsG: widget.appState.targetCarbsG - (widget.appState.summary['carbsG'] ?? 0).toDouble(),
      remainingFatG: widget.appState.targetFatG - (widget.appState.summary['fatG'] ?? 0).toDouble(),
    );

    showModalBottomSheet(
      context: context,
      backgroundColor: MizanColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsetsDirectional.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              (isAr ? p['nameAr'] : p['nameEn']).toString(),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              (p['barcode'] ?? '').toString(),
              style: const TextStyle(color: MizanColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsetsDirectional.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  LtrNumber('${macros.kcal.round()} kcal', style: const TextStyle(fontWeight: FontWeight.w800)),
                  LtrNumber('P ${macros.proteinG}g', style: const TextStyle(color: MizanColors.protein)),
                  LtrNumber('C ${macros.carbsG}g', style: const TextStyle(color: MizanColors.carbs)),
                  LtrNumber('F ${macros.fatG}g', style: const TextStyle(color: MizanColors.fat)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              dark: true,
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'كم يمكنني أن آكل اليوم؟' : 'How much can I eat today?',
                    style: const TextStyle(color: MizanColors.softMint, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  LtrNumber(
                    '${smart.recommendedGrams} g  (${smart.resultingCalories} kcal)',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    isAr ? 'العامل المحدد: ${smart.limitingFactor}' : 'Limiting factor: ${smart.limitingFactor}',
                    style: const TextStyle(color: MizanColors.softMint, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.appState.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'اكتشف المنتجات السورية' : 'Discover Products')),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 118),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (v) => _load(query: v),
                  decoration: InputDecoration(
                    hintText: isAr ? 'ابحث باسم المنتج أو الباركود' : 'Search product or barcode',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PressableScale(
                onTap: _openScanner,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: MizanColors.forest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsetsDirectional.all(24), child: CircularProgressIndicator()))
          else
            ..._products.map((p) {
              final n100 = Map<String, dynamic>.from(p['nutritionPer100g'] as Map? ?? const {});
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 10),
                child: PressableScale(
                  onTap: () => _showProductDetail(p),
                  child: GlassCard(
                    borderRadius: 18,
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: MizanColors.softMint.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.inventory_2_rounded, color: MizanColors.forest),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text((isAr ? p['nameAr'] : p['nameEn']).toString(),
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              Text((p['brandAr'] ?? '').toString(),
                                  style: const TextStyle(fontSize: 12, color: MizanColors.muted)),
                            ],
                          ),
                        ),
                        LtrNumber('${n100['calories'] ?? 0} kcal',
                            style: const TextStyle(fontWeight: FontWeight.w800, color: MizanColors.forest)),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _BarcodeScannerPage extends StatelessWidget {
  const _BarcodeScannerPage({required this.isArabic});

  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    var popped = false;
    return Scaffold(
      appBar: AppBar(title: Text(isArabic ? 'مسح الباركود' : 'Scan Barcode')),
      body: MobileScanner(
        onDetect: (capture) {
          if (popped) return;
          final raw = capture.barcodes.firstOrNull?.rawValue;
          if (raw != null && raw.isNotEmpty) {
            popped = true;
            Navigator.of(context).pop(raw);
          }
        },
      ),
    );
  }
}
