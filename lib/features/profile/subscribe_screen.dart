import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

class SubscribeScreen extends StatefulWidget {
  const SubscribeScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<SubscribeScreen> createState() => _SubscribeScreenState();
}

class _SubscribeScreenState extends State<SubscribeScreen> {
  final _codeCtrl = TextEditingController();
  bool _arlConsent = false;
  bool _busy = false;
  String? _statusMsg;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    if (!_arlConsent) return;
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    try {
      await widget.appState.api.redeemCode(_codeCtrl.text);
      if (mounted) {
        setState(() => _statusMsg = widget.appState.isArabic
            ? 'تم تفعيل اشتراكك بنجاح!'
            : 'Subscription activated!');
      }
    } catch (e) {
      if (mounted) setState(() => _statusMsg = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.appState.isArabic;
    return Scaffold(
      appBar: AppBar(title: Text(isAr ? 'الاشتراك وطرق الدفع' : 'Subscription & Payments')),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          GlassCard(
            padding: const EdgeInsetsDirectional.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isAr ? 'تفعيل الاشتراك بكود بطاقة ميزان' : 'Redeem MIZAN Gift Card Code',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Image.asset(
                    'assets/brand/Mizan giftcard.jpg',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(hintText: 'VX7K-92PL-M4QX'),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  value: _arlConsent,
                  onChanged: (v) => setState(() => _arlConsent = v ?? false),
                  contentPadding: EdgeInsetsDirectional.zero,
                  title: Text(
                    isAr
                        ? 'أوافق على شروط الاشتراك (\$5.99/شهرياً لسوريا • \$9.99/شهرياً دولياً). لا يتم تجديد أكواد البطاقات تلقائياً؛ يمكن الإلغاء فوراً من زر "إلغاء الاشتراك" أدناه. (يُراجع من مستشار قانوني قبل الإطلاق العام).'
                        : 'I agree to the subscription terms (\$5.99/mo Syria • \$9.99/mo Intl). Gift card codes do not auto-renew; any active recurring plan can be cancelled anytime via the "Cancel Subscription" button below. (Subject to legal review prior to public launch.)',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const SizedBox(height: 8),
                PressableScale(
                  onTap: (_arlConsent && !_busy) ? _redeem : null,
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: _arlConsent
                          ? MizanColors.mizanGreen
                          : MizanColors.mizanGreen.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isAr ? 'تفعيل الاشتراك الآن' : 'Activate Subscription',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                if (_statusMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(_statusMsg!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ],
            ),
          ),
          if (MizanConfig.enableExternalSyriaPayments) ...[
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isAr ? 'شام كاش (تحويل مباشر)' : 'Sham Cash (Direct Transfer)',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      color: Colors.black,
                      padding: const EdgeInsetsDirectional.all(8),
                      child: Image.asset(
                        'assets/brand/Sham Cash.jpg',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${isAr ? 'المستلم:' : 'Recipient:'} ${MizanConfig.shamCashRecipient}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  PressableScale(
                    onTap: () {
                      Clipboard.setData(const ClipboardData(text: MizanConfig.shamCashAddress));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(isAr ? 'تم نسخ عنوان شام كاش' : 'Sham Cash address copied')),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsetsDirectional.all(12),
                      decoration: BoxDecoration(
                        color: MizanColors.forest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.copy_rounded, color: MizanColors.softMint, size: 16),
                          SizedBox(width: 8),
                          Flexible(
                            child: LtrNumber(
                              MizanConfig.shamCashAddress,
                              style: TextStyle(color: Colors.white, fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr
                        ? 'طرق الدفع المحلية الإضافية: الهرم للحوالات • Paymera'
                        : 'Additional Syrian methods: Al-Haram Transfer • Paymera',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: MizanColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextButton(
            onPressed: () async {
              try {
                await widget.appState.api.cancelSubscription();
                if (mounted) {
                  setState(() => _statusMsg = isAr ? 'تم إلغاء الاشتراك.' : 'Subscription cancelled.');
                }
              } catch (e) {
                if (mounted) setState(() => _statusMsg = e.toString());
              }
            },
            child: Text(
              isAr ? 'إلغاء الاشتراك' : 'Cancel Subscription',
              style: const TextStyle(color: MizanColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
