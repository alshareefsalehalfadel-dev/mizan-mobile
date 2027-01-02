import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/utils/debouncer.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key, required this.appState, this.embedded = false});

  final AppState appState;
  final bool embedded;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchCtrl = TextEditingController();
  final _searchDebouncer = Debouncer();
  int _searchSeq = 0;
  List<Map<String, dynamic>> _products = [];
  bool _loading = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchDebouncer.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({String? query, String? barcode}) async {
    final seq = ++_searchSeq;
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final list = await widget.appState.api.discoverProducts(query: query, barcode: barcode);
      if (!mounted || seq != _searchSeq) return;
      setState(() => _products = list);
    } on MizanApiException catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(() => _errorMsg = e.localizedMessage(isArabic: widget.appState.isArabic));
    } catch (_) {
    } finally {
      if (mounted && seq == _searchSeq) setState(() => _loading = false);
    }
  }

  Future<void> _openScanner() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => _BarcodeScannerPage(isArabic: widget.appState.isArabic)),
    );
    if (code != null && code.isNotEmpty) {
      _searchCtrl.text = code;
      _searchDebouncer.cancel();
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

    final palette = context.mizan;
    showModalBottomSheet(
      context: context,
      backgroundColor: palette.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final pal = ctx.mizan;
        return Padding(
          padding: const EdgeInsetsDirectional.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (isAr ? p['nameAr'] : p['nameEn']).toString(),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: pal.heading),
              ),
              Text(
                (p['barcode'] ?? '').toString(),
                style: TextStyle(color: pal.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              GlassCard(
                padding: const EdgeInsetsDirectional.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    LtrNumber('${macros.kcal.round()} kcal', style: TextStyle(fontWeight: FontWeight.w800, color: pal.heading)),
                    LtrNumber('P ${macros.proteinG}g', style: TextStyle(color: pal.protein, fontWeight: FontWeight.w700)),
                    LtrNumber('C ${macros.carbsG}g', style: TextStyle(color: pal.carbs, fontWeight: FontWeight.w700)),
                    LtrNumber('F ${macros.fatG}g', style: TextStyle(color: pal.fat, fontWeight: FontWeight.w700)),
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
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.mizan;
    final isAr = widget.appState.isArabic;
    final listBody = MizanResponsiveBody(
      maxWidth: 520,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 118),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => _searchDebouncer.run(() => _load(query: v)),
                  onSubmitted: (v) {
                    _searchDebouncer.cancel();
                    _load(query: v);
                  },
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
                    gradient: LinearGradient(colors: [pal.ctaStart, pal.ctaEnd]),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: pal.ctaBorder),
                  ),
                  child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorMsg!,
              style: const TextStyle(
                color: Color(0xFFD97706),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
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
                    borderRadius: 20,
                    padding: const EdgeInsetsDirectional.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: pal.accentSoftBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.inventory_2_rounded, color: pal.heading),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text((isAr ? p['nameAr'] : p['nameEn']).toString(),
                                  style: TextStyle(fontWeight: FontWeight.w700, color: pal.heading)),
                              Text((p['brandAr'] ?? '').toString(),
                                  style: TextStyle(fontSize: 12, color: pal.muted)),
                            ],
                          ),
                        ),
                        LtrNumber('${n100['calories'] ?? 0} kcal',
                            style: TextStyle(fontWeight: FontWeight.w800, color: pal.accent)),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );

    if (widget.embedded) {
      return listBody;
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(isAr ? 'اكتشف المنتجات السورية' : 'Discover Products')),
      body: MizanAmbientBackground(child: SafeArea(bottom: false, child: listBody)),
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
