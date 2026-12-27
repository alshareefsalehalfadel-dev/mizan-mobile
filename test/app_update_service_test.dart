import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mizan_mobile/core/services/app_update_service.dart';

void main() {
  group('AppUpdateService semver & security validation', () {
    test('compares semver versions numerically including v prefix and build metadata', () {
      expect(AppUpdateService.compareSemver('1.1.0', '1.0.9'), greaterThan(0));
      expect(AppUpdateService.compareSemver('v2.0.0', '1.99.99'), greaterThan(0));
      expect(AppUpdateService.compareSemver('1.1.0+5', '1.1.0'), equals(0));
      expect(AppUpdateService.compareSemver('1.0.0', '1.0.1'), lessThan(0));
    });

    test('detects available updates and forced minimum version updates', () {
      const info = AppVersionInfo(
        latestVersion: '1.2.0',
        latestBuild: 4,
        minSupportedVersion: '1.1.0',
        apkUrl:
            'https://github.com/alshareefsalehalfadel-dev/mizan-mobile/releases/latest/download/mizan-latest.apk',
        changelogAr: 'تحسينات',
        changelogEn: 'Improvements',
      );

      expect(
        AppUpdateService.isUpdateAvailable(
          currentVersion: '1.1.0',
          currentBuild: 2,
          remote: info,
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isUpdateAvailable(
          currentVersion: '1.2.0',
          currentBuild: 3,
          remote: info,
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isUpdateAvailable(
          currentVersion: '1.2.0',
          currentBuild: 4,
          remote: info,
        ),
        isFalse,
      );
      expect(
        AppUpdateService.isForceUpdateRequired(
          currentVersion: '1.0.9',
          remote: info,
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isForceUpdateRequired(
          currentVersion: '1.1.0',
          remote: info,
        ),
        isFalse,
      );
    });

    test('accepts only official HTTPS GitHub release URLs and trusted CDN redirects', () {
      expect(
        AppUpdateService.isTrustedApkUrl(
          'https://github.com/alshareefsalehalfadel-dev/mizan-mobile/releases/latest/download/mizan-latest.apk',
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isTrustedApkUrl(
          'http://github.com/alshareefsalehalfadel-dev/mizan-mobile/releases/latest/download/mizan-latest.apk',
        ),
        isFalse,
      );
      expect(
        AppUpdateService.isTrustedApkUrl(
          'https://github.com/evil-org/mizan-mobile/releases/latest/download/mizan-latest.apk',
        ),
        isFalse,
      );
      expect(
        AppUpdateService.isTrustedApkUrl('https://evil.example/mizan-latest.apk'),
        isFalse,
      );
      expect(
        AppUpdateService.isTrustedRedirectUrl(
          Uri.parse('https://objects.githubusercontent.com/github-production-release-asset-123/file.apk'),
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isTrustedRedirectUrl(
          Uri.parse('https://release-assets.githubusercontent.com/abc/mizan-latest.apk'),
        ),
        isTrue,
      );
      expect(
        AppUpdateService.isTrustedRedirectUrl(
          Uri.parse('https://evil.example/mizan-latest.apk'),
        ),
        isFalse,
      );
    });

    test('no-ops without making HTTP calls when external updater flag is false', () async {
      var called = false;
      final client = MockClient((req) async {
        called = true;
        return http.Response('{}', 200);
      });

      final service = AppUpdateService(client: client);
      final result = await service.checkForUpdate(
        enabledOverride: false,
        currentVersionOverride: '1.0.0',
        currentBuildOverride: 1,
      );
      expect(result, isNull);
      expect(called, isFalse);
    });

    test('parses valid version response when enabled and rejects untrusted apkUrl', () async {
      final goodClient = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'latestVersion': '1.2.0',
            'latestBuild': 3,
            'minSupportedVersion': '1.0.0',
            'apkUrl':
                'https://github.com/alshareefsalehalfadel-dev/mizan-mobile/releases/latest/download/mizan-latest.apk',
            'changelogAr': 'جديد',
            'changelogEn': 'New',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final goodResult = await AppUpdateService(client: goodClient).checkForUpdate(
        enabledOverride: true,
        currentVersionOverride: '1.1.0',
        currentBuildOverride: 2,
      );
      expect(goodResult, isNotNull);
      expect(goodResult!.updateAvailable, isTrue);
      expect(goodResult.forceUpdate, isFalse);

      final evilClient = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'latestVersion': '9.9.9',
            'latestBuild': 99,
            'minSupportedVersion': '1.0.0',
            'apkUrl': 'https://evil.example/malware.apk',
            'changelogAr': 'x',
            'changelogEn': 'x',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final evilResult = await AppUpdateService(client: evilClient).checkForUpdate(
        enabledOverride: true,
        currentVersionOverride: '1.1.0',
        currentBuildOverride: 2,
      );
      expect(evilResult, isNull);
    });
  });
}
