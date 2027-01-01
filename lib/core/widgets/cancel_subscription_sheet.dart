import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

Future<bool> showMizanCancelSubscriptionSheet(
  BuildContext context, {
  required bool isArabic,
  String? planName,
  String? expiresAt,
  required Future<void> Function() onConfirmCancel,
}) async {
  final displayDate = (expiresAt != null && expiresAt.length >= 10)
      ? expiresAt.substring(0, 10)
      : null;

  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      bool busy = false;
      String? error;
      return StatefulBuilder(
        builder: (ctx, setSheetState) {
          final p = ctx.mizan;
          return Container(
            padding: EdgeInsetsDirectional.fromSTEB(
              20,
              12,
              20,
              MediaQuery.viewPaddingOf(ctx).bottom + 20,
            ),
            decoration: BoxDecoration(
              color: p.surfaceElevated.withValues(alpha: 0.97),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(
                color: p.glassBorder,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.divider,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  isArabic ? 'إلغاء الاشتراك' : 'Unsubscribe',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: p.heading,
                  ),
                ),
                if (planName != null && planName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    planName,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  displayDate != null
                      ? (isArabic
                          ? 'سيتم إلغاء اشتراكك بخطوة واحدة دون أي تعقيد. سيبقى وصولك متاحاً حتى $displayDate.'
                          : 'Your subscription will be cancelled in one step. Your access will continue until $displayDate.')
                      : (isArabic
                          ? 'سيتم إلغاء اشتراكك فوراً بخطوة واحدة دون أي تعقيد.'
                          : 'Your subscription will be cancelled immediately in one step.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: p.body,
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: MizanColors.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                PressableScale(
                  onTap: busy
                      ? null
                      : () async {
                          setSheetState(() {
                            busy = true;
                            error = null;
                          });
                          try {
                            await onConfirmCancel();
                            if (ctx.mounted) Navigator.of(ctx).pop(true);
                          } catch (e) {
                            setSheetState(() {
                              busy = false;
                              error = e.toString();
                            });
                          }
                        },
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: MizanColors.danger,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              isArabic ? 'تأكيد الإلغاء' : 'Confirm Cancel',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: busy ? null : () => Navigator.of(ctx).pop(false),
                  child: Text(
                    isArabic ? 'إبقاء الاشتراك' : 'Keep Subscription',
                    style: TextStyle(
                      color: p.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
  return result == true;
}
