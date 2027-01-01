import 'dart:convert';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:mizan_mobile/core/config.dart';
import 'package:mizan_mobile/core/nutrition_engine.dart';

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
  })  : _baseUrl = _validateBaseUrl(baseUrl ?? MizanConfig.apiBaseUrl),
        _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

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
  static const _tokenKey = 'mizan_bearer_token';

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<Map<String, String>> _headers({bool includeJson = true}) async {
    final token = await getToken();
    return {
      if (includeJson) 'Content-Type': 'application/json',
      'X-Client-Platform': 'flutter',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> _handleResponse(http.Response res) async {
    Map<String, dynamic> decoded = {};
    try {
      final raw = jsonDecode(utf8.decode(res.bodyBytes));
      if (raw is Map<String, dynamic>) decoded = raw;
    } catch (_) {}

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }
    throw MizanApiException(
      (decoded['error'] ?? decoded['messageAr'] ?? 'HTTP ${res.statusCode}').toString(),
      statusCode: res.statusCode,
      code: decoded['code']?.toString(),
      messageAr: decoded['messageAr']?.toString(),
      retryAfterSeconds: decoded['retryAfterSeconds'] is num
          ? (decoded['retryAfterSeconds'] as num).toInt()
          : int.tryParse(res.headers['retry-after'] ?? ''),
    );
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/auth/login'),
          headers: await _headers(),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 15));
    final data = await _handleResponse(res);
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
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/auth/signup'),
          headers: await _headers(),
          body: jsonEncode({
            'dob': dob,
            'isAdultConfirmed': isAdultConfirmed,
            if (email != null) 'email': email.trim(),
            if (password != null) 'password': password,
            if (fullName != null) 'fullName': fullName.trim(),
            'preferredLanguage': preferredLanguage,
          }),
        )
        .timeout(const Duration(seconds: 15));
    final data = await _handleResponse(res);
    final token = data['token'];
    if (token is String && token.isNotEmpty) {
      await saveToken(token);
    }
    return data;
  }

  Future<void> logout() async {
    try {
      await http
          .post(Uri.parse('$_baseUrl/api/auth/logout'), headers: await _headers())
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
    await clearToken();
  }

  Future<Map<String, dynamic>> getSession() async {
    final res = await http
        .get(Uri.parse('$_baseUrl/api/auth/session'), headers: await _headers(includeJson: false))
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }

  Future<void> deleteAccount() async {
    final res = await http
        .delete(
          Uri.parse('$_baseUrl/api/auth/delete-account'),
          headers: await _headers(),
          body: jsonEncode({'confirmation': 'DELETE'}),
        )
        .timeout(const Duration(seconds: 15));
    await _handleResponse(res);
    await clearToken();
  }

  Future<Map<String, dynamic>> submitOnboarding(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/onboarding'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> getMeals({String? date, int days = 0}) async {
    final qp = <String, String>{};
    if (date != null) qp['date'] = date;
    if (days > 0) qp['days'] = '$days';
    final uri = Uri.parse('$_baseUrl/api/meals').replace(queryParameters: qp.isEmpty ? null : qp);
    final res = await http
        .get(uri, headers: await _headers(includeJson: false))
        .timeout(const Duration(seconds: 15));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> saveMeal(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/meals'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return _handleResponse(res);
  }

  Future<void> deleteMeal(String id) async {
    final uri = Uri.parse('$_baseUrl/api/meals').replace(queryParameters: {'id': id});
    final res = await http
        .delete(uri, headers: await _headers(includeJson: false))
        .timeout(const Duration(seconds: 12));
    await _handleResponse(res);
  }

  Future<String> compressImageToDataUrl(File file) async {
    var quality = 78;
    var format = CompressFormat.webp;
    List<int>? compressed = await FlutterImageCompress.compressWithFile(
      file.absolute.path,
      minWidth: 1024,
      minHeight: 1024,
      quality: quality,
      format: format,
      keepExif: false,
    );

    if (compressed == null || compressed.isEmpty) {
      format = CompressFormat.jpeg;
      compressed = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        minWidth: 1024,
        minHeight: 1024,
        quality: quality,
        format: format,
        keepExif: false,
      );
    }

    while (compressed != null && compressed.length > MizanConfig.maxUploadBytes && quality > 38) {
      quality -= 12;
      compressed = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        minWidth: 900,
        minHeight: 900,
        quality: quality,
        format: format,
        keepExif: false,
      );
    }

    final bytes = compressed ?? await file.readAsBytes();
    final mime = format == CompressFormat.webp ? 'image/webp' : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  Future<MealVisionResponse> analyzeMealPhotos({
    required List<String> photoDataUrls,
    String? note,
    String language = 'ar',
  }) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/ai/meal-vision'),
          headers: await _headers(),
          body: jsonEncode({
            'photos': photoDataUrls,
            if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
            'language': language,
          }),
        )
        .timeout(const Duration(seconds: 25));
    final data = await _handleResponse(res);
    return MealVisionResponse.fromJson(data);
  }

  Future<List<Map<String, dynamic>>> searchFoods(String query) async {
    final uri = Uri.parse('$_baseUrl/api/foods').replace(
      queryParameters: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        'limit': '25',
      },
    );
    final res = await http
        .get(uri, headers: await _headers(includeJson: false))
        .timeout(const Duration(seconds: 12));
    final data = await _handleResponse(res);
    return ((data['foods'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> discoverProducts({String? query, String? barcode}) async {
    final qp = <String, String>{'limit': '25'};
    if (query != null && query.trim().isNotEmpty) qp['q'] = query.trim();
    if (barcode != null && barcode.trim().isNotEmpty) qp['barcode'] = barcode.trim();
    final uri = Uri.parse('$_baseUrl/api/discover').replace(queryParameters: qp);
    final res = await http
        .get(uri, headers: await _headers(includeJson: false))
        .timeout(const Duration(seconds: 12));
    final data = await _handleResponse(res);
    return ((data['products'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> submitProduct(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/products/submit'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> reportProduct(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/products/report'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> getCoachHistory() async {
    final res = await http
        .get(Uri.parse('$_baseUrl/api/coach'), headers: await _headers(includeJson: false))
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> sendCoachMessage(String content, String language) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/coach'),
          headers: await _headers(),
          body: jsonEncode({'content': content, 'language': language}),
        )
        .timeout(const Duration(seconds: 20));
    return _handleResponse(res);
  }

  Future<List<Map<String, dynamic>>> getWeights() async {
    final res = await http
        .get(Uri.parse('$_baseUrl/api/weight'), headers: await _headers(includeJson: false))
        .timeout(const Duration(seconds: 12));
    final data = await _handleResponse(res);
    return ((data['logs'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> addWeight(double weightKg, {String? dateKey}) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/weight'),
          headers: await _headers(),
          body: jsonEncode({
            'weightKg': weightKg,
            if (dateKey != null) 'dateKey': dateKey,
          }),
        )
        .timeout(const Duration(seconds: 12));
    await _handleResponse(res);
  }

  Future<Map<String, dynamic>> redeemCode(String code) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/subscriptions/redeem'),
          headers: await _headers(),
          body: jsonEncode({'code': code.trim().toUpperCase(), 'arlConsent': true}),
        )
        .timeout(const Duration(seconds: 15));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> submitPaymentProof(Map<String, dynamic> payload) async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/subscriptions/payment'),
          headers: await _headers(),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> getSubscriptionStatus() async {
    final res = await http
        .get(
          Uri.parse('$_baseUrl/api/subscriptions/status'),
          headers: await _headers(includeJson: false),
        )
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }

  Future<Map<String, dynamic>> cancelSubscription() async {
    final res = await http
        .post(
          Uri.parse('$_baseUrl/api/subscriptions/cancel'),
          headers: await _headers(),
          body: jsonEncode({}),
        )
        .timeout(const Duration(seconds: 12));
    return _handleResponse(res);
  }
}
