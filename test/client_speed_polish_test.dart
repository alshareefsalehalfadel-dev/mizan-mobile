import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/cache/catalog_memory_cache.dart';
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/utils/debouncer.dart';

void main() {
  group('Debouncer', () {
    test('coalesces rapid Arabic/English keystrokes into 1 callback', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 60));
      final fired = <String>[];

      debouncer.run(() => fired.add('م'));
      debouncer.run(() => fired.add('مق'));
      debouncer.run(() => fired.add('مقل'));
      debouncer.run(() => fired.add('مقلوبة'));

      expect(fired, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(fired, ['مقلوبة']);
      debouncer.dispose();
    });

    test('cancel/dispose prevents pending callback from firing', () async {
      final debouncer = Debouncer(delay: const Duration(milliseconds: 50));
      var called = false;
      debouncer.run(() => called = true);
      expect(debouncer.isActive, isTrue);
      debouncer.dispose();
      expect(debouncer.isActive, isFalse);

      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(called, isFalse);
    });
  });

  group('CatalogMemoryCache', () {
    test('returns hits within TTL, expires after TTL, and evicts LRU past maxEntries', () {
      var now = DateTime.utc(2027, 1, 2, 12, 0, 0);
      final cache = CatalogMemoryCache<List<String>>(
        ttl: const Duration(minutes: 3),
        maxEntries: 2,
        clock: () => now,
      );

      cache.set('a', ['item-a']);
      cache.set('b', ['item-b']);
      // Touch 'a' so 'b' becomes LRU.
      expect(cache.get('a'), ['item-a']);
      cache.set('c', ['item-c']);

      expect(cache.length, 2);
      expect(cache.get('b'), isNull);
      expect(cache.get('a'), ['item-a']);
      expect(cache.get('c'), ['item-c']);

      now = now.add(const Duration(minutes: 3, seconds: 1));
      expect(cache.get('a'), isNull);
      expect(cache.get('c'), isNull);
      expect(cache.length, 0);
    });
  });

  group('MizanApiClient catalog cache, dedup & privacy boundary', () {
    test('deduplicates concurrent searchFoods calls, caches within TTL, and clears on logout', () async {
      var now = DateTime.utc(2027, 1, 2, 12, 0, 0);
      var calls = 0;
      String? token = 'tok-abc';
      final gate = Completer<void>();

      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        clock: () => now,
        catalogCacheTtl: const Duration(minutes: 3),
        httpClient: MockClient((req) async {
          if (req.url.path == '/api/foods') {
            calls += 1;
            if (calls == 1) {
              await gate.future;
            }
            return http.Response(
              jsonEncode({
                'foods': [
                  {'id': 'f-1', 'nameAr': 'حمص', 'nameEn': 'Hummus'},
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
        sleep: (_) async {},
        tokenReader: () async => token,
        tokenWriter: (v) async => token = v,
        tokenClearer: () async => token = null,
      );

      // Concurrent identical calls coalesce into 1 HTTP call.
      final f1 = client.searchFoods('حمص');
      final f2 = client.searchFoods(' حمص ');
      gate.complete();
      final results = await Future.wait([f1, f2]);
      expect(calls, 1);
      expect(results[0].first['nameAr'], 'حمص');
      expect(results[1].first['nameAr'], 'حمص');

      // Mutating caller copy does not corrupt cached entry.
      results[0].first['nameAr'] = 'mutated';
      final cachedHit = await client.searchFoods('حمص');
      expect(calls, 1);
      expect(cachedHit.first['nameAr'], 'حمص');

      // Advancing past TTL triggers a fresh fetch.
      now = now.add(const Duration(minutes: 3, seconds: 2));
      await client.searchFoods('حمص');
      expect(calls, 2);

      // clearToken (used by logout/delete/401) immediately clears catalog cache.
      await client.clearToken();
      await client.searchFoods('حمص');
      expect(calls, 3);
    });

    test('NEVER caches private endpoints such as /api/meals', () async {
      var mealCalls = 0;
      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        httpClient: MockClient((req) async {
          if (req.url.path == '/api/meals') {
            mealCalls += 1;
            return http.Response(jsonEncode({'meals': []}), 200);
          }
          return http.Response(jsonEncode({}), 200);
        }),
        sleep: (_) async {},
        tokenReader: () async => 'tok-priv',
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );

      await client.getMeals(date: '2027-01-02');
      await client.getMeals(date: '2027-01-02');
      expect(mealCalls, 2);
    });
  });

  group('MizanApiClient photo compression bounds', () {
    test('steps down dimension/quality ladder until <= 450 KB and caps edge at 1280px', () async {
      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        tokenReader: () async => null,
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );
      final attempts = <({int maxDimension, int quality, CompressFormat format})>[];

      final dataUrl = await client.compressImageToDataUrlWithBounds(
        File('virtual_meal.jpg'),
        compressor: ({
          required String filePath,
          required int maxDimension,
          required int quality,
          required CompressFormat format,
        }) async {
          attempts.add((maxDimension: maxDimension, quality: quality, format: format));
          expect(maxDimension, lessThanOrEqualTo(MizanApiClient.maxUploadEdgePx));
          if (attempts.length == 1) {
            return List<int>.filled(MizanConfig.maxUploadBytes + 1024, 1);
          }
          return List<int>.filled(120 * 1024, 2);
        },
        fallbackReader: () async => throw StateError('should not use fallback'),
      );

      expect(attempts.length, 2);
      expect(attempts.first.maxDimension, 1280);
      expect(attempts.first.format, CompressFormat.webp);
      expect(dataUrl.startsWith('data:image/webp;base64,'), isTrue);
    });

    test('falls back to JPEG when WebP returns null', () async {
      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        tokenReader: () async => null,
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );

      final dataUrl = await client.compressImageToDataUrlWithBounds(
        File('virtual_meal.png'),
        compressor: ({
          required String filePath,
          required int maxDimension,
          required int quality,
          required CompressFormat format,
        }) async {
          if (format == CompressFormat.webp) return null;
          return List<int>.filled(80 * 1024, 7);
        },
        fallbackReader: () async => throw StateError('should not use fallback'),
      );

      expect(dataUrl.startsWith('data:image/jpeg;base64,'), isTrue);
    });

    test('rejects uncompressible payloads larger than 450 KB with IMAGE_TOO_LARGE', () async {
      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        tokenReader: () async => null,
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );

      await expectLater(
        () => client.compressImageToDataUrlWithBounds(
          File('huge_meal.jpg'),
          compressor: ({
            required String filePath,
            required int maxDimension,
            required int quality,
            required CompressFormat format,
          }) async =>
              List<int>.filled(MizanConfig.maxUploadBytes + 5000, 3),
          fallbackReader: () async => throw StateError('should not use fallback'),
        ),
        throwsA(
          isA<MizanApiException>()
              .having((e) => e.statusCode, 'statusCode', 413)
              .having((e) => e.code, 'code', 'IMAGE_TOO_LARGE'),
        ),
      );
    });
  });

  group('MizanApiClient 429 Retry-After & local cooldown', () {
    test('honors integer Retry-After, zero retries, bilingual message, and local cooldown', () async {
      var now = DateTime.utc(2027, 1, 2, 12, 0, 0);
      var calls = 0;

      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        clock: () => now,
        httpClient: MockClient((req) async {
          calls += 1;
          if (calls == 1) {
            return http.Response(
              jsonEncode({'error': 'Rate limit exceeded'}),
              429,
              headers: {'retry-after': '45'},
            );
          }
          return http.Response(jsonEncode({'foods': []}), 200);
        }),
        sleep: (_) async {},
        tokenReader: () async => 'tok-rl',
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );

      // 1st call hits network, gets 429, zero retries.
      MizanApiException? caught;
      try {
        await client.searchFoods('shawarma');
      } on MizanApiException catch (e) {
        caught = e;
      }
      expect(calls, 1);
      expect(caught, isNotNull);
      expect(caught!.statusCode, 429);
      expect(caught.retryAfterSeconds, 45);
      expect(caught.localizedMessage(isArabic: true), contains('45'));
      expect(caught.localizedMessage(isArabic: true), contains('ثانية'));
      expect(caught.localizedMessage(isArabic: false), contains('45'));
      expect(caught.localizedMessage(isArabic: false), contains('seconds'));

      // 2nd call during cooldown short-circuits locally (0 extra network calls).
      now = now.add(const Duration(seconds: 20));
      await expectLater(
        () => client.searchFoods('kibbeh'),
        throwsA(
          isA<MizanApiException>()
              .having((e) => e.statusCode, 'statusCode', 429)
              .having((e) => e.retryAfterSeconds, 'retryAfterSeconds', 25),
        ),
      );
      expect(calls, 1);

      // After cooldown expires, request succeeds over the network.
      now = now.add(const Duration(seconds: 30));
      final foods = await client.searchFoods('kibbeh');
      expect(foods, isEmpty);
      expect(calls, 2);
    });

    test('parses RFC 9110 HTTP-date Retry-After headers', () {
      final now = DateTime.utc(2027, 1, 2, 12, 0, 0);
      final target = now.add(const Duration(seconds: 30));
      final header = HttpDate.format(target);

      expect(MizanApiClient.parseRetryAfterSeconds(header, now: now), 30);
      expect(MizanApiClient.parseRetryAfterSeconds('invalid-date', now: now), isNull);
      expect(MizanApiClient.parseRetryAfterSeconds('0', now: now), isNull);
      expect(MizanApiClient.parseRetryAfterSeconds('99999', now: now), 3600);
    });
  });
}
