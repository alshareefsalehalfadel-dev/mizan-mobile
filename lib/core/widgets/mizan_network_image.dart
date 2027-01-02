import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/theme/mizan_theme.dart';

/// Displays public catalog or private owner-gated MIZAN media (`/api/media/[id]`).
/// Attaches `Authorization: Bearer <token>` strictly when targeting the MIZAN API
/// origin so credentials are never leaked to third-party image hosts.
class MizanNetworkImage extends StatelessWidget {
  const MizanNetworkImage({
    super.key,
    required this.api,
    required this.mediaPathOrId,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.fallbackIcon = Icons.restaurant_rounded,
  });

  final MizanApiClient api;
  final String mediaPathOrId;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final IconData fallbackIcon;

  @override
  Widget build(BuildContext context) {
    final p = context.mizan;
    final uri = api.resolveMediaUri(mediaPathOrId);
    final isOwnMedia = api.isOwnApiUri(uri) && uri.path.startsWith('/api/media/');

    Widget fallback() => Container(
          width: width,
          height: height,
          color: p.accentSoftBg,
          alignment: Alignment.center,
          child: Icon(fallbackIcon, color: p.muted, size: 22),
        );

    Widget wrap(Widget child) {
      if (borderRadius != null) {
        return ClipRRect(borderRadius: borderRadius!, child: child);
      }
      return child;
    }

    if (!isOwnMedia) {
      return wrap(
        Image.network(
          uri.toString(),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => fallback(),
        ),
      );
    }

    return FutureBuilder<Map<String, String>>(
      future: api.mediaAuthHeaders(targetUri: uri),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return wrap(fallback());
        }
        final headers = snapshot.data ?? const <String, String>{};
        return wrap(
          Image.network(
            uri.toString(),
            width: width,
            height: height,
            fit: fit,
            headers: headers.isEmpty ? null : headers,
            errorBuilder: (_, __, ___) => fallback(),
          ),
        );
      },
    );
  }
}
