import 'package:flutter/material.dart';
import 'package:mizan_mobile/core/api/mizan_api_client.dart';

class AppState extends ChangeNotifier {
  AppState({MizanApiClient? apiClient}) : api = apiClient ?? MizanApiClient();

  final MizanApiClient api;

  Locale _locale = const Locale('ar');
  bool _initialized = false;
  bool _loading = false;
  Map<String, dynamic>? _user;
  Map<String, dynamic>? _quota;
  List<Map<String, dynamic>> _meals = [];
  Map<String, dynamic> _summary = {
    'calories': 1245,
    'proteinG': 68.0,
    'carbsG': 142.0,
    'fatG': 42.0,
  };
  List<Map<String, dynamic>> _weights = [
    {'dateKey': '12-06', 'weightKg': 84.5},
    {'dateKey': '12-13', 'weightKg': 83.9},
    {'dateKey': '12-20', 'weightKg': 83.1},
    {'dateKey': '12-27', 'weightKg': 82.4},
  ];
  int _targetCalories = 2500;
  double _targetProteinG = 165;
  double _targetCarbsG = 260;
  double _targetFatG = 80;

  Locale get locale => _locale;
  bool get isArabic => _locale.languageCode == 'ar';
  bool get initialized => _initialized;
  bool get loading => _loading;
  bool get isAuthenticated => _user != null;
  Map<String, dynamic>? get user => _user;
  Map<String, dynamic>? get quota => _quota;
  List<Map<String, dynamic>> get meals => _meals;
  Map<String, dynamic> get summary => _summary;
  List<Map<String, dynamic>> get weights => _weights;
  int get targetCalories => _targetCalories;
  double get targetProteinG => _targetProteinG;
  double get targetCarbsG => _targetCarbsG;
  double get targetFatG => _targetFatG;

  void toggleLocale() {
    _locale = isArabic ? const Locale('en') : const Locale('ar');
    notifyListeners();
  }

  Future<void> bootstrap() async {
    _loading = true;
    notifyListeners();
    try {
      final token = await api.getToken();
      if (token != null && token.isNotEmpty) {
        final session = await api.getSession();
        if (session['user'] is Map) {
          _user = Map<String, dynamic>.from(session['user'] as Map);
          _quota = session['quota'] is Map
              ? Map<String, dynamic>.from(session['quota'] as Map)
              : null;
          await refreshDashboard();
        } else {
          await api.clearToken();
        }
      }
    } catch (_) {
      // Allow graceful preview / offline entry
    } finally {
      _initialized = true;
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> setAuthenticatedSession(Map<String, dynamic> data) async {
    if (data['user'] is Map) {
      _user = Map<String, dynamic>.from(data['user'] as Map);
    }
    notifyListeners();
    await refreshDashboard();
  }

  void updateTargets({
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) {
    _targetCalories = calories;
    _targetProteinG = proteinG;
    _targetCarbsG = carbsG;
    _targetFatG = fatG;
    notifyListeners();
  }

  Future<void> refreshDashboard() async {
    if (!isAuthenticated) return;
    try {
      final mealRes = await api.getMeals();
      _meals = ((mealRes['meals'] as List?) ?? const [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (mealRes['summary'] is Map) {
        _summary = Map<String, dynamic>.from(mealRes['summary'] as Map);
      }
      final weightLogs = await api.getWeights();
      if (weightLogs.isNotEmpty) _weights = weightLogs;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> signOut() async {
    await api.logout();
    _user = null;
    _quota = null;
    _meals = [];
    notifyListeners();
  }
}
