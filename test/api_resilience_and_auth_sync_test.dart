import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';
import 'package:mizan_mobile/core/state/app_state.dart';

void main() {
  group('MizanApiClient resilience, 401 sync, private media & account deletion', () {
    test('retries idempotent GET up to 2 times on 503 and succeeds', () async {
      var calls = 0;
      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        httpClient: MockClient((req) async {
          calls += 1;
          if (calls < 3) {
            return http.Response('unavailable', 503);
          }
          return http.Response(jsonEncode({'foods': []}), 200);
        }),
        sleep: (_) async {},
        tokenReader: () async => 'tok-123',
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );

      final foods = await client.searchFoods('chicken');
      expect(foods, isEmpty);
      expect(calls, 3);
    });

    test('performs ZERO retries on 429 or 404 even for GET', () async {
      for (final code in [429, 404]) {
        var calls = 0;
        final client = MizanApiClient(
          baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
          httpClient: MockClient((req) async {
            calls += 1;
            return http.Response(jsonEncode({'error': 'err'}), code);
          }),
          sleep: (_) async {},
          tokenReader: () async => 'tok-123',
          tokenWriter: (_) async {},
          tokenClearer: () async {},
        );

        await expectLater(
          () => client.searchFoods('rice'),
          throwsA(isA<MizanApiException>().having((e) => e.statusCode, 'statusCode', code)),
        );
        expect(calls, 1);
      }
    });

    test('performs ZERO retries on POST and DELETE mutations even on 503', () async {
      var postCalls = 0;
      var deleteCalls = 0;
      final client = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        httpClient: MockClient((req) async {
          if (req.method == 'POST') postCalls += 1;
          if (req.method == 'DELETE') deleteCalls += 1;
          return http.Response(jsonEncode({'error': 'down'}), 503);
        }),
        sleep: (_) async {},
        tokenReader: () async => 'tok-123',
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );

      await expectLater(() => client.saveMeal({'title': 'x'}), throwsA(isA<MizanApiException>()));
      await expectLater(() => client.deleteAccount(), throwsA(isA<MizanApiException>()));
      expect(postCalls, 1);
      expect(deleteCalls, 1);
    });

    test('handles 401 by clearing token, notifying AppState, and never retrying', () async {
      String? storedToken = 'expired-token';
      var calls = 0;
      final api = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        httpClient: MockClient((req) async {
          calls += 1;
          return http.Response(jsonEncode({'error': 'Unauthorized'}), 401);
        }),
        sleep: (_) async {},
        tokenReader: () async => storedToken,
        tokenWriter: (v) async => storedToken = v,
        tokenClearer: () async => storedToken = null,
      );
      final appState = AppState(apiClient: api);
      await appState.setAuthenticatedSession({
        'user': {'id': 'u-1', 'email': 'u@mizan.sy', 'fullName': 'Test User'},
      });

      expect(calls, 1);
      expect(storedToken, isNull);
      expect(appState.isAuthenticated, isFalse);
      expect(appState.consumeSessionExpiredNotice(), isNotNull);
    });

    test('attaches Authorization Bearer header ONLY for MIZAN API media URIs', () async {
      final api = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        tokenReader: () async => 'bearer-xyz',
        tokenWriter: (_) async {},
        tokenClearer: () async {},
      );

      final ownUri = api.resolveMediaUri('/api/media/meals-u1-abc123');
      final ownHeaders = await api.mediaAuthHeaders(targetUri: ownUri);
      expect(ownHeaders['Authorization'], 'Bearer bearer-xyz');

      final externalHeaders = await api.mediaAuthHeaders(
        targetUri: Uri.parse('https://example.com/photo.jpg'),
      );
      expect(externalHeaders, isEmpty);
    });

    test('deleteAccountAndReset sends DELETE confirmation and clears state only on 200', () async {
      String? storedToken = 'tok-live';
      var statusToReturn = 503;
      String? capturedBody;

      final api = MizanApiClient(
        baseUrl: 'https://mizan-web.alshareefsalehalfadel.workers.dev',
        httpClient: MockClient((req) async {
          if (req.method == 'DELETE' && req.url.path == '/api/auth/delete-account') {
            capturedBody = req.body;
            return http.Response(
              jsonEncode(statusToReturn == 200 ? {'ok': true} : {'code': 'MEDIA_CLEANUP_FAILED'}),
              statusToReturn,
            );
          }
          return http.Response(jsonEncode({'meals': [], 'logs': []}), 200);
        }),
        sleep: (_) async {},
        tokenReader: () async => storedToken,
        tokenWriter: (v) async => storedToken = v,
        tokenClearer: () async => storedToken = null,
      );

      final appState = AppState(apiClient: api);
      await appState.setAuthenticatedSession({
        'user': {'id': 'u-2', 'email': 'u2@mizan.sy', 'fullName': 'User Two'},
      });

      // 503 keeps token & auth state intact
      await expectLater(() => appState.deleteAccountAndReset(), throwsA(isA<MizanApiException>()));
      expect(jsonDecode(capturedBody!), {'confirmation': 'DELETE'});
      expect(storedToken, 'tok-live');
      expect(appState.isAuthenticated, isTrue);

      // 200 clears token & auth state cleanly
      statusToReturn = 200;
      await appState.deleteAccountAndReset();
      expect(storedToken, isNull);
      expect(appState.isAuthenticated, isFalse);
    });
  });
}
