import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/services/app_update_service.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

Future<void> showMizanUpdateSheet(
  BuildContext context, {
  required AppUpdateCheckResult result,
  required bool isArabic,
  AppUpdateService? service,
}) {
  final reduce = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    isDismissible: !result.forceUpdate,
    enableDrag: !result.forceUpdate,
    sheetAnimationStyle: reduce
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 280),
            reverseDuration: Duration(milliseconds: 200),
          ),
    builder: (_) => PopScope(
      canPop: !result.forceUpdate,
      child: _UpdateAvailableSheetBody(
        result: result,
        isArabic: isArabic,
        service: service ?? AppUpdateService(),
      ),
    ),
  );
}

class _UpdateAvailableSheetBody extends StatefulWidget {
  const _UpdateAvailableSheetBody({
    required this.result,
    required this.isArabic,
    required this.service,
  });

  final AppUpdateCheckResult result;
  final bool isArabic;
  final AppUpdateService service;

  @override
  State<_UpdateAvailableSheetBody> createState() =>
      _UpdateAvailableSheetBodyState();
}

class _UpdateAvailableSheetBodyState extends State<_UpdateAvailableSheetBody> {
  bool _downloading = false;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _statusMessage;
  bool _isError = false;

  String _formatMb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  Future<void> _startUpdate() async {
    final isAr = widget.isArabic;
    setState(() {
      _downloading = true;
      _receivedBytes = 0;
      _totalBytes = 0;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final path = await widget.service.downloadApkWithProgress(
        widget.result.remote.apkUrl,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _receivedBytes = received;
            _totalBytes = total;
          });
        },
      );

      final installStatus = await widget.service.installApk(path);
      if (!mounted) return;
      if (installStatus == 'needs_permission') {
        setState(() {
          _downloading = false;
          _isError = false;
          _statusMessage = isAr
              ? 'يرجى السماح بتثبيت التحديثات من الإعدادات ثم اضغط "تحديث الآن" مجدداً.'
              : 'Please allow installing updates in Settings, then tap "Update Now" again.';
        });
      } else {
        setState(() => _downloading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _isError = true;
        _statusMessage = isAr
            ? 'تعذّر تحميل التحديث حالياً. حاول مرة أخرى.'
            : 'Could not download update right now. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isArabic;
    final remote = widget.result.remote;
    final progress = (_totalBytes > 0)
        ? (_receivedBytes / _totalBytes).clamp(0.0, 1.0)
        : null;
    final pctText =
        progress != null ? '${(progress * 100).round()}%' : '...';

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                MizanColors.background.withValues(alpha: 0.94),
                Colors.white.withValues(alpha: 0.97),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.9)),
            ),
            boxShadow: [
              BoxShadow(
                color: MizanColors.forest.withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: MizanColors.forest.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: MizanColors.forest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.system_update_rounded,
                        color: MizanColors.softMint,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'تحديث جديد متاح' : 'New Update Available',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: MizanColors.heading,
                            ),
                          ),
                          const SizedBox(height: 2),
                          LtrNumber(
                            'v${widget.result.currentVersion} → v${remote.latestVersion}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: MizanColors.mizanGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: MizanColors.softMint.withValues(alpha: 0.38),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: LtrNumber(
                        'v${remote.latestVersion}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: MizanColors.forest,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsetsDirectional.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: MizanColors.forest.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Text(
                    isAr ? remote.changelogAr : remote.changelogEn,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: MizanColors.text,
                    ),
                  ),
                ),
                if (_downloading) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      LtrNumber(
                        _totalBytes > 0
                            ? '${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)} MB'
                            : '${_formatMb(_receivedBytes)} MB',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: MizanColors.forest,
                        ),
                      ),
                      LtrNumber(
                        pctText,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: MizanColors.mizanGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor:
                          MizanColors.softMint.withValues(alpha: 0.35),
                      color: MizanColors.mizanGreen,
                    ),
                  ),
                ],
                if (_statusMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color:
                          _isError ? MizanColors.danger : MizanColors.mizanGreen,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                PressableScale(
                  onTap: _downloading ? null : _startUpdate,
                  child: Container(
                    padding: const EdgeInsetsDirectional.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: _downloading
                          ? MizanColors.mizanGreen.withValues(alpha: 0.65)
                          : MizanColors.mizanGreen,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Center(
                      child: Text(
                        _downloading
                            ? (isAr ? 'جارٍ التحميل...' : 'Downloading...')
                            : (isAr ? 'تحديث الآن' : 'Update Now'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ),
                if (!widget.result.forceUpdate && !_downloading) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      isAr ? 'لاحقاً' : 'Later',
                      style: const TextStyle(
                        color: MizanColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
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
