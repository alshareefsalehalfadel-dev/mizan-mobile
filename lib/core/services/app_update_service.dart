import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:mizan_mobile/core/config.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppVersionInfo {
  const AppVersionInfo({
    required this.latestVersion,
    required this.latestBuild,
    required this.minSupportedVersion,
    required this.apkUrl,
    required this.changelogAr,
    required this.changelogEn,
  });

  final String latestVersion;
  final int latestBuild;
  final String minSupportedVersion;
  final String apkUrl;
  final String changelogAr;
  final String changelogEn;

  factory AppVersionInfo.fromJson(Map<String, dynamic> json) {
    return AppVersionInfo(
      latestVersion: (json['latestVersion'] ?? '1.0.0').toString(),
      latestBuild: (json['latestBuild'] is num)
          ? (json['latestBuild'] as num).toInt()
          : int.tryParse('${json['latestBuild'] ?? 1}') ?? 1,
      minSupportedVersion: (json['minSupportedVersion'] ?? '1.0.0').toString(),
      apkUrl: (json['apkUrl'] ?? '').toString(),
      changelogAr: (json['changelogAr'] ?? '').toString(),
      changelogEn: (json['changelogEn'] ?? '').toString(),
    );
  }
}

class AppUpdateCheckResult {
  const AppUpdateCheckResult({
    required this.currentVersion,
    required this.currentBuild,
    required this.remote,
    required this.updateAvailable,
    required this.forceUpdate,
  });

  final String currentVersion;
  final int currentBuild;
  final AppVersionInfo remote;
  final bool updateAvailable;
  final bool forceUpdate;
}

class AppUpdateService {
  AppUpdateService({
    http.Client? client,
    String? apiBaseUrl,
  })  : _client = client,
        _apiBaseUrl = (apiBaseUrl ?? MizanConfig.apiBaseUrl).replaceAll(RegExp(r'/+$'), '');

  final http.Client? _client;
  final String _apiBaseUrl;

  static const String _trustedOwnerRepoPath =
      '/alshareefsalehalfadel-dev/mizan-mobile/releases/';
  static const Set<String> _trustedCdnHosts = {
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
  };
  static const MethodChannel _updaterChannel =
      MethodChannel('com.mizan.nutrition/updater');

  static List<int> _parseSemverParts(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^v', caseSensitive: false), '');
    final core = cleaned.split('+').first.split('-').first;
    final parts = core.split('.');
    return [
      for (var i = 0; i < 3; i++)
        i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
    ];
  }

  /// Returns > 0 if [a] > [b], < 0 if [a] < [b], and 0 if equal.
  static int compareSemver(String a, String b) {
    final pa = _parseSemverParts(a);
    final pb = _parseSemverParts(b);
    for (var i = 0; i < 3; i++) {
      if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
    }
    return 0;
  }

  static bool isUpdateAvailable({
    required String currentVersion,
    required int currentBuild,
    required AppVersionInfo remote,
  }) {
    final cmp = compareSemver(remote.latestVersion, currentVersion);
    if (cmp > 0) return true;
    if (cmp == 0 && remote.latestBuild > currentBuild) return true;
    return false;
  }

  static bool isForceUpdateRequired({
    required String currentVersion,
    required AppVersionInfo remote,
  }) {
    return compareSemver(currentVersion, remote.minSupportedVersion) < 0;
  }

  /// Strictly enforces HTTPS official MIZAN GitHub Releases URL.
  static bool isTrustedApkUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) return false;
    if (uri.scheme.toLowerCase() != 'https') return false;
    if (uri.host.toLowerCase() != 'github.com') return false;
    return uri.path.startsWith(_trustedOwnerRepoPath);
  }

  /// Validates every HTTP redirect hop during APK download.
  static bool isTrustedRedirectUrl(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https') return false;
    final host = uri.host.toLowerCase();
    if (host == 'github.com') {
      return uri.path.startsWith(_trustedOwnerRepoPath);
    }
    return _trustedCdnHosts.contains(host);
  }

  Future<AppUpdateCheckResult?> checkForUpdate({
    bool? enabledOverride,
    String? currentVersionOverride,
    int? currentBuildOverride,
  }) async {
    final enabled = enabledOverride ?? MizanConfig.enableExternalSyriaPayments;
    if (!enabled) return null;

    String currentVersion;
    int currentBuild;
    if (currentVersionOverride != null && currentBuildOverride != null) {
      currentVersion = currentVersionOverride;
      currentBuild = currentBuildOverride;
    } else {
      final info = await PackageInfo.fromPlatform();
      currentVersion = info.version;
      currentBuild = int.tryParse(info.buildNumber) ?? 0;
    }

    final ownsClient = _client == null;
    final client = _client ?? http.Client();
    try {
      final res = await client
          .get(
            Uri.parse('$_apiBaseUrl/api/app/version'),
            headers: const {
              'Accept': 'application/json',
              'X-Client-Platform': 'flutter',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode < 200 || res.statusCode >= 300) return null;

      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final remote = AppVersionInfo.fromJson(decoded);
      if (!isTrustedApkUrl(remote.apkUrl)) return null;

      final available = isUpdateAvailable(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        remote: remote,
      );
      final force = isForceUpdateRequired(
        currentVersion: currentVersion,
        remote: remote,
      );

      return AppUpdateCheckResult(
        currentVersion: currentVersion,
        currentBuild: currentBuild,
        remote: remote,
        updateAvailable: available,
        forceUpdate: force,
      );
    } finally {
      if (ownsClient) client.close();
    }
  }

  Future<String> downloadApkWithProgress(
    String url, {
    required void Function(int receivedBytes, int totalBytes) onProgress,
    bool? enabledOverride,
  }) async {
    final enabled = enabledOverride ?? MizanConfig.enableExternalSyriaPayments;
    if (!enabled) {
      throw StateError('External APK updates are disabled for this build.');
    }
    if (!isTrustedApkUrl(url)) {
      throw const FormatException('Untrusted APK download URL rejected.');
    }

    final ownsClient = _client == null;
    final client = _client ?? http.Client();
    IOSink? sink;
    try {
      var currentUri = Uri.parse(url.trim());
      http.StreamedResponse? streamed;

      for (var hop = 0; hop < 6; hop++) {
        final req = http.Request('GET', currentUri)..followRedirects = false;
        req.headers['User-Agent'] = 'mizan-mobile-updater';
        final resp = await client.send(req).timeout(const Duration(seconds: 25));

        if (resp.statusCode >= 300 && resp.statusCode < 400) {
          await resp.stream.drain<void>();
          final location = resp.headers['location'];
          if (location == null || location.isEmpty) {
            throw HttpException('Redirect missing Location header', uri: currentUri);
          }
          final nextUri = currentUri.resolve(location);
          if (!isTrustedRedirectUrl(nextUri)) {
            throw FormatException('Untrusted redirect host blocked: ${nextUri.host}');
          }
          currentUri = nextUri;
          continue;
        }

        if (resp.statusCode != 200) {
          await resp.stream.drain<void>();
          throw HttpException('HTTP ${resp.statusCode} downloading update', uri: currentUri);
        }
        streamed = resp;
        break;
      }

      if (streamed == null) {
        throw const HttpException('Too many redirects downloading update.');
      }

      final tempDir = await getTemporaryDirectory();
      final outFile = File('${tempDir.path}/mizan-update.apk');
      if (await outFile.exists()) {
        await outFile.delete();
      }
      sink = outFile.openWrite();

      final total = streamed.contentLength ?? 0;
      var received = 0;
      await for (final chunk in streamed.stream.timeout(const Duration(seconds: 60))) {
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, total);
      }
      await sink.flush();
      await sink.close();
      sink = null;

      // Verify ZIP/APK magic header (PK\x03\x04)
      final headerBytes = await outFile.openRead(0, 4).fold<List<int>>(
            <int>[],
            (acc, chunk) => acc..addAll(chunk),
          );
      if (headerBytes.length < 4 ||
          headerBytes[0] != 0x50 ||
          headerBytes[1] != 0x4B ||
          headerBytes[2] != 0x03 ||
          headerBytes[3] != 0x04) {
        await outFile.delete();
        throw const FormatException('Downloaded file is not a valid APK package.');
      }

      return outFile.path;
    } finally {
      if (sink != null) {
        await sink.close();
      }
      if (ownsClient) client.close();
    }
  }

  Future<String> installApk(String filePath) async {
    final res = await _updaterChannel.invokeMethod<String>(
      'installApk',
      {'filePath': filePath},
    );
    return res ?? 'launched';
  }
}
