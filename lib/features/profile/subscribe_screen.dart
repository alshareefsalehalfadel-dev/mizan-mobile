import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/state/app_state.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';
import 'package:mizan_mobile/core/widgets/cancel_subscription_sheet.dart';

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

  Future<void> _openUnsubscribeSheet() async {
    final isAr = widget.appState.isArabic;
    final cancelled = await showMizanCancelSubscriptionSheet(
      context,
      isArabic: isAr,
      planName: widget.appState.subscription?['planId']?.toString(),
      expiresAt: widget.appState.subscriptionExpiresAt,
      onConfirmCancel: () async {
        await widget.appState.cancelActiveSubscription();
      },
    );
    if (cancelled && mounted) {
      final until = widget.appState.subscriptionExpiresAt;
      final dateStr = (until != null && until.length >= 10) ? until.substring(0, 10) : null;
      setState(() {
        _statusMsg = isAr
            ? (dateStr != null
                ? 'تم إلغاء الاشتراك. سيبقى وصولك متاحاً حتى $dateStr.'
                : 'تم إلغاء الاشتراك بنجاح.')
            : (dateStr != null
                ? 'Subscription cancelled. Access continues until $dateStr.'
                : 'Subscription cancelled.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final isAr = widget.appState.isArabic;
        final isActive = widget.appState.hasActiveSubscription;
        final expiresAt = widget.appState.subscriptionExpiresAt;
        final expiryShort =
            (expiresAt != null && expiresAt.length >= 10) ? expiresAt.substring(0, 10) : null;
        final p = context.mizan;
        return Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(isAr ? 'الاشتراك وطرق الدفع' : 'Subscription & Payments')),
          body: MizanAmbientBackground(
            child: SafeArea(
              child: MizanResponsiveBody(
                maxWidth: 500,
                child: ListView(
                  padding: const EdgeInsetsDirectional.all(18),
                  children: [
                    if (isActive) ...[
                      GlassCard(
                        dark: true,
                        padding: const EdgeInsetsDirectional.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'اشتراك فعّال حالياً' : 'Active Subscription',
                                    style: const TextStyle(
                                      color: MizanColors.softMint,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.appState.subscription?['planId']?.toString() ?? 'MIZAN Premium',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (expiryShort != null)
                                    Text(
                                      isAr ? 'الوصول متاح حتى $expiryShort' : 'Access until $expiryShort',
                                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            PressableScale(
                              onTap: _openUnsubscribeSheet,
                              child: Container(
                                padding: const EdgeInsetsDirectional.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isAr ? 'إلغاء الاشتراك' : 'Unsubscribe',
                                  style: const TextStyle(
                                    color: MizanColors.danger,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    GlassCard(
                      padding: const EdgeInsetsDirectional.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            isAr ? 'تفعيل الاشتراك بكود بطاقة ميزان' : 'Redeem MIZAN Gift Card Code',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.heading),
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
                              style: TextStyle(fontSize: 12, color: p.body),
                            ),
                          ),
                          const SizedBox(height: 8),
                          PressableScale(
                            onTap: (_arlConsent && !_busy) ? _redeem : null,
                            child: Container(
                              padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                gradient: _arlConsent ? LinearGradient(colors: [p.ctaStart, p.ctaEnd]) : null,
                                color: _arlConsent ? null : MizanColors.mizanGreen.withValues(alpha: 0.4),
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
                            Text(_statusMsg!, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w600, color: p.heading)),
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
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.heading),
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
                              style: TextStyle(fontWeight: FontWeight.w700, color: p.heading),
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
                                  gradient: LinearGradient(colors: [p.ctaStart, p.ctaEnd]),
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
                              style: TextStyle(color: p.muted, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openUnsubscribeSheet,
                      icon: const Icon(Icons.cancel_outlined, color: MizanColors.danger),
                      label: Text(
                        isAr ? 'إلغاء الاشتراك' : 'Unsubscribe',
                        style: const TextStyle(color: MizanColors.danger, fontWeight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: MizanColors.danger),
                        padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
