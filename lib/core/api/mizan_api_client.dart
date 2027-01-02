import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:mizan_mobile/core/cache/catalog_memory_cache.dart';
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';

typedef ImageByteCompressor = Future<List<int>?> Function({
  required String filePath,
  required int maxDimension,
  required int quality,
  required CompressFormat format,
});

class MizanApiException implements Exception {
  MizanApiException(
    this.message, {
    this.statusCode,
    this.code,
    this.messageAr,
    this.retryAfterSeconds,
  });

  final String message;
  final int? statusCode;
  final String? code;
  final String? messageAr;
  final int? retryAfterSeconds;

  String localizedMessage({required bool isArabic}) {
    if (statusCode == 429) {
      final wait = retryAfterSeconds;
      if (wait != null && wait > 0) {
        return isArabic
            ? 'طلبات كثيرة مؤقتاً. يرجى الانتظار $wait ثانية قبل المحاولة مجدداً.'
            : 'Too many requests. Please wait $wait seconds before trying again.';
      }
      if (isArabic) {
        if (messageAr != null && messageAr!.trim().isNotEmpty) {
          return messageAr!;
        }
        return 'طلبات كثيرة مؤقتاً. يرجى الانتظار قليلاً ثم المحاولة مجدداً.';
      }
      return 'Too many requests. Please wait a moment before trying again.';
    }
    if (isArabic && messageAr != null && messageAr!.trim().isNotEmpty) {
      return messageAr!;
    }
    return message;
  }

  @override
  String toString() => message;
}

class MealVisionResponse {
  const MealVisionResponse({
    required this.mode,
    required this.mealSuggestionAr,
    required this.mealSuggestionEn,
    required this.items,
    required this.hiddenIngredients,
    required this.disclaimerAr,
    required this.disclaimerEn,
    this.lowConfidenceWarning = false,
  });

  final String mode;
  final String mealSuggestionAr;
  final String mealSuggestionEn;
  final List<MealVisionItem> items;
  final List<HiddenIngredientPrompt> hiddenIngredients;
  final String disclaimerAr;
  final String disclaimerEn;
  final bool lowConfidenceWarning;

  factory MealVisionResponse.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    final rawHidden = (json['hidden_ingredients_prompts'] as List?) ?? const [];
    return MealVisionResponse(
      mode: (json['mode'] ?? 'deterministic_fallback').toString(),
      mealSuggestionAr: (json['meal_suggestion_ar'] ?? 'وجبة').toString(),
      mealSuggestionEn: (json['meal_suggestion_en'] ?? 'Meal').toString(),
      items: rawItems
          .map((e) => MealVisionItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      hiddenIngredients: rawHidden
          .map((e) => HiddenIngredientPrompt.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      disclaimerAr: (json['disclaimer_ar'] ?? '').toString(),
      disclaimerEn: (json['disclaimer_en'] ?? '').toString(),
      lowConfidenceWarning: json['lowConfidenceWarning'] == true,
    );
  }
}

class MizanApiClient {
  MizanApiClient({
    String? baseUrl,
    FlutterSecureStorage? storage,
    http.Client? httpClient,
    Future<void> Function(Duration)? sleep,
    DateTime Function()? clock,
    Duration catalogCacheTtl = const Duration(minutes: 3),
    int catalogCacheMaxEntries = 50,
    this.onUnauthorized,
    Future<String?> Function()? tokenReader,
    Future<void> Function(String)? tokenWriter,
    Future<void> Function()? tokenClearer,
  })  : _baseUrl = _validateBaseUrl(baseUrl ?? MizanConfig.apiBaseUrl),
        _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _httpClient = httpClient ?? http.Client(),
        _sleep = sleep ?? Future<void>.delayed,
        _now = clock ?? DateTime.now,
        _tokenReader = tokenReader,
        _tokenWriter = tokenWriter,
        _tokenClearer = tokenClearer {
    _catalogCache = CatalogMemoryCache<List<Map<String, dynamic>>>(
      ttl: catalogCacheTtl,
      maxEntries: catalogCacheMaxEntries,
      clock: _now,
    );
  }

  static const Duration standardTimeout = Duration(seconds: 8);
  static const Duration visionTimeout = Duration(seconds: 25);
  static const int maxUploadEdgePx = 1280;
  static const List<({int maxDimension, int quality})> _compressionLadder = [
    (maxDimension: 1280, quality: 78),
    (maxDimension: 1024, quality: 68),
    (maxDimension: 1024, quality: 54),
    (maxDimension: 800, quality: 44),
    (maxDimension: 640, quality: 36),
  ];
  static const int _maxIdempotentGetRetries = 2;
  static const Set<int> _retryableStatusCodes = {502, 503, 504};

  /// Parses an HTTP `Retry-After` header (delta-seconds or RFC 9110 HTTP-date).
  static int? parseRetryAfterSeconds(String? rawHeader, {DateTime? now}) {
    if (rawHeader == null) return null;
    final trimmed = rawHeader.trim();
    if (trimmed.isEmpty) return null;

    final seconds = int.tryParse(trimmed);
    if (seconds != null) {
      return seconds > 0 ? seconds.clamp(1, 3600) : null;
    }

    try {
      final targetDate = HttpDate.parse(trimmed);
      final diffMs = targetDate.difference(now ?? DateTime.now()).inMilliseconds;
      if (diffMs <= 0) return null;
      return ((diffMs + 999) ~/ 1000).clamp(1, 3600);
    } catch (_) {
      return null;
    }
  }

  static String _validateBaseUrl(String raw) {
    final cleaned = raw.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(cleaned);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      throw const FormatException('Invalid MIZAN API base URL.');
    }
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final isLocalDev = host == 'localhost' || host == '127.0.0.1';
    if (scheme != 'https' && !(scheme == 'http' && isLocalDev)) {
      throw const FormatException('MIZAN API base URL must use HTTPS.');
    }
    return cleaned;
  }

  final String _baseUrl;
  final FlutterSecureStorage _storage;
  final http.Client _httpClient;
  final Future<void> Function(Duration) _sleep;
  final DateTime Function() _now;
  final Future<String?> Function()? _tokenReader;
  final Future<void> Function(String)? _tokenWriter;
  final Future<void> Function()? _tokenClearer;
  Future<void> Function()? onUnauthorized;
  bool _handlingUnauthorized = false;
  final Random _rng = Random();
  late final CatalogMemoryCache<List<Map<String, dynamic>>> _catalogCache;
  final Map<String, Future<List<Map<String, dynamic>>>> _inflightCatalog = {};
  final Map<String, DateTime> _rateLimitCooldownUntil = {};
  int _cacheEpoch = 0;

  static const _tokenKey = 'mizan_bearer_token';

  String get baseUrl => _baseUrl;

  /// Clears public catalog in-memory cache and pending deduplication entries.
  void clearCatalogCache() {
    _cacheEpoch += 1;
    _catalogCache.clear();
    _inflightCatalog.clear();
  }

  Future<String?> getToken() {
    final reader = _tokenReader;
    if (reader != null) return reader();
    return _storage.read(key: _tokenKey);
  }

  Future<void> saveToken(String token) {
    final writer = _tokenWriter;
    if (writer != null) return writer(token);
    return _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clearToken() {
    clearCatalogCache();
    _rateLimitCooldownUntil.clear();
    final clearer = _tokenClearer;
    if (clearer != null) return clearer();
    return _storage.delete(key: _tokenKey);
  }

  Future<Map<String, String>> _headers({bool includeJson = true}) async {
    final token = await getToken();
    return {
      if (includeJson) 'Content-Type': 'application/json',
      'X-Client-Platform': 'flutter',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Resolves a raw media ID or relative `/api/media/<id>` path against the MIZAN API base URL.
  Uri resolveMediaUri(String pathOrId) {
    final trimmed = pathOrId.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.parse(trimmed);
    }
    if (trimmed.startsWith('/api/media/')) {
      return Uri.parse('$_baseUrl$trimmed');
    }
    return Uri.parse('$_baseUrl/api/media/${Uri.encodeComponent(trimmed)}');
  }

  /// Returns `Authorization: Bearer` headers ONLY when targeting the MIZAN API host.
  bool isOwnApiUri(Uri uri) {
    final apiUri = Uri.parse(_baseUrl);
    return uri.scheme == apiUri.scheme &&
        uri.host.toLowerCase() == apiUri.host.toLowerCase() &&
        uri.port == apiUri.port;
  }

  Future<Map<String, String>> mediaAuthHeaders({Uri? targetUri}) async {
    if (targetUri != null && !isOwnApiUri(targetUri)) {
      return const {};
    }
    final token = await getToken();
    if (token == null || token.isEmpty) {
      return const {};
    }
    return {
      'Authorization': 'Bearer $token',
      'X-Client-Platform': 'flutter',
    };
  }

  Future<http.Response> _sendResilient({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Object? body,
    Duration timeout = standardTimeout,
    int maxRetries = _maxIdempotentGetRetries,
  }) async {
    final upper = method.toUpperCase();
    final cooldownKey = '$upper:${uri.path}';
    final cooldownUntil = _rateLimitCooldownUntil[cooldownKey];
    if (cooldownUntil != null) {
      final remainingMs = cooldownUntil.difference(_now()).inMilliseconds;
      if (remainingMs > 0) {
        final remainingSec = ((remainingMs + 999) ~/ 1000).clamp(1, 3600);
        throw MizanApiException(
          'Too many requests. Please wait $remainingSec seconds before trying again.',
          statusCode: 429,
          code: 'RATE_LIMITED',
          messageAr: 'طلبات كثيرة مؤقتاً. يرجى الانتظار $remainingSec ثانية قبل المحاولة مجدداً.',
          retryAfterSeconds: remainingSec,
        );
      }
      _rateLimitCooldownUntil.remove(cooldownKey);
    }

    final canRetry = upper == 'GET';
    final boundedRetries = canRetry ? maxRetries.clamp(0, _maxIdempotentGetRetries) : 0;

    for (var attempt = 0; attempt <= boundedRetries; attempt++) {
      try {
        late final http.Response res;
        switch (upper) {
          case 'GET':
            res = await _httpClient.get(uri, headers: headers).timeout(timeout);
            break;
          case 'POST':
            res = await _httpClient
                .post(uri, headers: headers, body: body)
                .timeout(timeout);
            break;
          case 'DELETE':
            res = await _httpClient
                .delete(uri, headers: headers, body: body)
                .timeout(timeout);
            break;
          default:
            throw UnsupportedError('Unsupported HTTP method: $upper');
        }

        if (res.statusCode == 429) {
          final retryAfter = _extractRetryAfterSeconds(res);
          if (retryAfter != null && retryAfter > 0) {
            _rateLimitCooldownUntil[cooldownKey] =
                _now().add(Duration(seconds: retryAfter));
          }
          return res;
        }

        if (canRetry && _retryableStatusCodes.contains(res.statusCode) && attempt < boundedRetries) {
          final expMs = 250 * (1 << attempt);
          final jitterMs = _rng.nextInt((expMs * 0.25).round().clamp(1, 500));
          await _sleep(Duration(milliseconds: expMs + jitterMs));
          continue;
        }
        return res;
      } on SocketException {
        if (canRetry && attempt < boundedRetries) {
          final expMs = 250 * (1 << attempt);
          await _sleep(Duration(milliseconds: expMs));
          continue;
        }
        rethrow;
      } on TimeoutException {
        if (canRetry && attempt < boundedRetries) {
          final expMs = 250 * (1 << attempt);
          await _sleep(Duration(milliseconds: expMs));
          continue;
        }
        rethrow;
      } on http.ClientException {
        if (canRetry && attempt < boundedRetries) {
          final expMs = 250 * (1 << attempt);
          await _sleep(Duration(milliseconds: expMs));
          continue;
        }
        rethrow;
      }
    }

    throw StateError('Unreachable retry state');
  }

  int? _extractRetryAfterSeconds(http.Response res, [Map<String, dynamic>? decoded]) {
    Map<String, dynamic>? body = decoded;
    if (body == null) {
      try {
        final raw = jsonDecode(utf8.decode(res.bodyBytes));
        if (raw is Map<String, dynamic>) body = raw;
      } catch (_) {}
    }
    final rawNum = body?['retryAfterSeconds'];
    if (rawNum is num && rawNum > 0) {
      return rawNum.ceil().clamp(1, 3600);
    }
    return parseRetryAfterSeconds(res.headers['retry-after'], now: _now());
  }

  Future<Map<String, dynamic>> _handleResponse(
    http.Response res, {
    bool triggerUnauthorizedHandler = true,
  }) async {
    Map<String, dynamic> decoded = {};
    try {
      final raw = jsonDecode(utf8.decode(res.bodyBytes));
      if (raw is Map<String, dynamic>) decoded = raw;
    } catch (_) {}

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }

    if (res.statusCode == 401 && triggerUnauthorizedHandler) {
      await clearToken();
      if (!_handlingUnauthorized && onUnauthorized != null) {
        _handlingUnauthorized = true;
        try {
          await onUnauthorized!.call();
        } finally {
          _handlingUnauthorized = false;
        }
      }
      throw MizanApiException(
        (decoded['error'] ?? 'Your session expired. Please sign in again.').toString(),
        statusCode: 401,
        code: (decoded['code'] ?? 'SESSION_EXPIRED').toString(),
        messageAr: (decoded['messageAr'] ?? 'انتهت جلستك، يرجى تسجيل الدخول مجدداً.').toString(),
      );
    }

    throw MizanApiException(
      (decoded['error'] ?? decoded['messageAr'] ?? 'HTTP ${res.statusCode}').toString(),
      statusCode: res.statusCode,
      code: decoded['code']?.toString(),
      messageAr: decoded['messageAr']?.toString(),
      retryAfterSeconds: _extractRetryAfterSeconds(res, decoded),
    );
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/auth/login'),
      headers: await _headers(),
      body: jsonEncode({'email': email.trim(), 'password': password}),
    );
    final data = await _handleResponse(res, triggerUnauthorizedHandler: false);
    final token = data['token'];
    if (token is String && token.isNotEmpty) {
      await saveToken(token);
    }
    return data;
  }

  Future<Map<String, dynamic>> signup({
    required String dob,
    bool isAdultConfirmed = true,
    String? email,
    String? password,
    String? fullName,
    String preferredLanguage = 'ar',
  }) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/auth/signup'),
      headers: await _headers(),
      body: jsonEncode({
        'dob': dob,
        'isAdultConfirmed': isAdultConfirmed,
        if (email != null) 'email': email.trim(),
        if (password != null) 'password': password,
        if (fullName != null) 'fullName': fullName.trim(),
        'preferredLanguage': preferredLanguage,
      }),
    );
    final data = await _handleResponse(res, triggerUnauthorizedHandler: false);
    final token = data['token'];
    if (token is String && token.isNotEmpty) {
      await saveToken(token);
    }
    return data;
  }

  Future<void> logout() async {
    try {
      await _sendResilient(
        method: 'POST',
        uri: Uri.parse('$_baseUrl/api/auth/logout'),
        headers: await _headers(),
      );
    } catch (_) {}
    await clearToken();
  }

  Future<Map<String, dynamic>> getSession() async {
    final res = await _sendResilient(
      method: 'GET',
      uri: Uri.parse('$_baseUrl/api/auth/session'),
      headers: await _headers(includeJson: false),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> deleteAccount() async {
    final res = await _sendResilient(
      method: 'DELETE',
      uri: Uri.parse('$_baseUrl/api/auth/delete-account'),
      headers: await _headers(),
      body: jsonEncode({'confirmation': 'DELETE'}),
    );
    final data = await _handleResponse(res);
    await clearToken();
    return data;
  }

  Future<Map<String, dynamic>> submitOnboarding(Map<String, dynamic> payload) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/onboarding'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> getMeals({String? date, int days = 0}) async {
    final qp = <String, String>{};
    if (date != null) qp['date'] = date;
    if (days > 0) qp['days'] = '$days';
    final uri = Uri.parse('$_baseUrl/api/meals').replace(queryParameters: qp.isEmpty ? null : qp);
    final res = await _sendResilient(
      method: 'GET',
      uri: uri,
      headers: await _headers(includeJson: false),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> saveMeal(Map<String, dynamic> payload) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/meals'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    return _handleResponse(res);
  }

  Future<void> deleteMeal(String id) async {
    final uri = Uri.parse('$_baseUrl/api/meals').replace(queryParameters: {'id': id});
    final res = await _sendResilient(
      method: 'DELETE',
      uri: uri,
      headers: await _headers(includeJson: false),
    );
    await _handleResponse(res);
  }

  Future<String> compressImageToDataUrl(File file) =>
      compressImageToDataUrlWithBounds(file);

  Future<String> compressImageToDataUrlWithBounds(
    File file, {
    ImageByteCompressor? compressor,
    Future<List<int>> Function()? fallbackReader,
  }) async {
    final compress = compressor ??
        ({
          required String filePath,
          required int maxDimension,
          required int quality,
          required CompressFormat format,
        }) =>
            FlutterImageCompress.compressWithFile(
              filePath,
              minWidth: maxDimension,
              minHeight: maxDimension,
              quality: quality,
              format: format,
              keepExif: false,
            );

    var selectedFormat = CompressFormat.webp;
    List<int>? bestBytes;

    for (final format in [CompressFormat.webp, CompressFormat.jpeg]) {
      var formatUnsupported = false;
      for (var i = 0; i < _compressionLadder.length; i++) {
        final step = _compressionLadder[i];
        final candidate = await compress(
          filePath: file.absolute.path,
          maxDimension: step.maxDimension,
          quality: step.quality,
          format: format,
        );
        if (candidate == null || candidate.isEmpty) {
          if (i == 0) {
            formatUnsupported = true;
          }
          break;
        }
        bestBytes = candidate;
        selectedFormat = format;
        if (candidate.length <= MizanConfig.maxUploadBytes) {
          break;
        }
      }
      if (bestBytes != null && bestBytes.length <= MizanConfig.maxUploadBytes) {
        break;
      }
      if (!formatUnsupported) {
        break;
      }
    }

    final bytes = bestBytes ?? await (fallbackReader ?? file.readAsBytes)();
    if (bytes.length > MizanConfig.maxUploadBytes) {
      throw MizanApiException(
        'Photo is still larger than 450 KB after compression. Please pick a smaller image.',
        statusCode: 413,
        code: 'IMAGE_TOO_LARGE',
        messageAr:
            'حجم الصورة لا يزال أكبر من 450 كيلوبايت بعد الضغط. يرجى اختيار صورة أصغر.',
      );
    }

    final mime = selectedFormat == CompressFormat.webp ? 'image/webp' : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  Future<MealVisionResponse> analyzeMealPhotos({
    required List<String> photoDataUrls,
    String? note,
    String language = 'ar',
  }) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/ai/meal-vision'),
      headers: await _headers(),
      body: jsonEncode({
        'photos': photoDataUrls,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        'language': language,
      }),
      timeout: visionTimeout,
      maxRetries: 0,
    );
    final data = await _handleResponse(res);
    return MealVisionResponse.fromJson(data);
  }

  List<Map<String, dynamic>> _cloneRows(List<Map<String, dynamic>> rows) =>
      rows.map((e) => Map<String, dynamic>.from(e)).toList();

  Future<List<Map<String, dynamic>>> _fetchPublicCatalog({
    required String cacheKey,
    required Uri uri,
    required String listField,
    bool bypassCache = false,
  }) async {
    if (!bypassCache) {
      final cached = _catalogCache.get(cacheKey);
      if (cached != null) {
        return _cloneRows(cached);
      }
      final inflight = _inflightCatalog[cacheKey];
      if (inflight != null) {
        final list = await inflight;
        return _cloneRows(list);
      }
    }

    final epoch = _cacheEpoch;
    late final Future<List<Map<String, dynamic>>> future;
    future = () async {
      final res = await _sendResilient(
        method: 'GET',
        uri: uri,
        headers: await _headers(includeJson: false),
      );
      final data = await _handleResponse(res);
      final rows = ((data[listField] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (epoch == _cacheEpoch) {
        _catalogCache.set(cacheKey, _cloneRows(rows));
      }
      return rows;
    }();

    _inflightCatalog[cacheKey] = future;
    try {
      final list = await future;
      return _cloneRows(list);
    } finally {
      if (identical(_inflightCatalog[cacheKey], future)) {
        _inflightCatalog.remove(cacheKey);
      }
    }
  }

  Future<List<Map<String, dynamic>>> searchFoods(
    String query, {
    bool bypassCache = false,
  }) async {
    final trimmed = query.trim();
    final uri = Uri.parse('$_baseUrl/api/foods').replace(
      queryParameters: {
        if (trimmed.isNotEmpty) 'q': trimmed,
        'limit': '25',
      },
    );
    return _fetchPublicCatalog(
      cacheKey: 'foods:${trimmed.toLowerCase()}',
      uri: uri,
      listField: 'foods',
      bypassCache: bypassCache,
    );
  }

  Future<List<Map<String, dynamic>>> discoverProducts({
    String? query,
    String? barcode,
    bool bypassCache = false,
  }) async {
    final trimmedQuery = (query ?? '').trim();
    final trimmedBarcode = (barcode ?? '').trim();
    final qp = <String, String>{'limit': '25'};
    if (trimmedQuery.isNotEmpty) qp['q'] = trimmedQuery;
    if (trimmedBarcode.isNotEmpty) qp['barcode'] = trimmedBarcode;
    final uri = Uri.parse('$_baseUrl/api/discover').replace(queryParameters: qp);
    return _fetchPublicCatalog(
      cacheKey: 'discover:${trimmedQuery.toLowerCase()}|${trimmedBarcode.toLowerCase()}',
      uri: uri,
      listField: 'products',
      bypassCache: bypassCache,
    );
  }

  Future<Map<String, dynamic>> submitProduct(Map<String, dynamic> payload) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/products/submit'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> reportProduct(Map<String, dynamic> payload) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/products/report'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> getCoachHistory() async {
    final res = await _sendResilient(
      method: 'GET',
      uri: Uri.parse('$_baseUrl/api/coach'),
      headers: await _headers(includeJson: false),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> sendCoachMessage(String content, String language) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/coach'),
      headers: await _headers(),
      body: jsonEncode({'content': content, 'language': language}),
    );
    return _handleResponse(res);
  }

  Future<List<Map<String, dynamic>>> getWeights() async {
    final res = await _sendResilient(
      method: 'GET',
      uri: Uri.parse('$_baseUrl/api/weight'),
      headers: await _headers(includeJson: false),
    );
    final data = await _handleResponse(res);
    return ((data['logs'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> addWeight(double weightKg, {String? dateKey}) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/weight'),
      headers: await _headers(),
      body: jsonEncode({
        'weightKg': weightKg,
        if (dateKey != null) 'dateKey': dateKey,
      }),
    );
    await _handleResponse(res);
  }

  Future<Map<String, dynamic>> redeemCode(String code) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/subscriptions/redeem'),
      headers: await _headers(),
      body: jsonEncode({'code': code.trim().toUpperCase(), 'arlConsent': true}),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> submitPaymentProof(Map<String, dynamic> payload) async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/subscriptions/payment'),
      headers: await _headers(),
      body: jsonEncode(payload),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> getSubscriptionStatus() async {
    final res = await _sendResilient(
      method: 'GET',
      uri: Uri.parse('$_baseUrl/api/subscriptions/status'),
      headers: await _headers(includeJson: false),
    );
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> cancelSubscription() async {
    final res = await _sendResilient(
      method: 'POST',
      uri: Uri.parse('$_baseUrl/api/subscriptions/cancel'),
      headers: await _headers(),
      body: jsonEncode({}),
    );
    return _handleResponse(res);
  }
}
