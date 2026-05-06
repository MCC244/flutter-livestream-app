import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/gesture_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'app_translations.dart'; // ← NOUVEAU

/// ─── App Store ────────────────────────────────────────────────────
/// État global de l'application (Provider)
class AppStore extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  // ─── State ─────────────────────────────────────────────────────
  bool _isInitialized = false;
  bool _isDarkMode = true;
  AppLanguage _appLanguage = AppLanguage.fr; // ← remplace String _language
  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _onboardingCompleted = false;

  // Coaching overlay
  String? _coachingMessage;
  String? _coachingType;

  // Gesture feedback
  bool _gestureDetected = false;
  GestureType? _gestureType;
  double _gestureConfidence = 0.0;
  double? _gestureX;
  double? _gestureY;

  // ─── Getters ───────────────────────────────────────────────────
  bool get isInitialized => _isInitialized;
  bool get isDarkMode => _isDarkMode;

  /// Langue courante (enum)
  AppLanguage get appLanguage => _appLanguage;

  /// Ancienne propriété conservée pour compatibilité (ex: SharedPrefs)
  String get language => _appLanguage.name;

  /// ★ Moteur de traduction — utilisable dans toutes les pages :
  ///     final t = context.watch<AppStore>().t;
  ///     Text(t('login'))
  AppTranslations get t => AppTranslations(_appLanguage);

  /// Raccourci RTL — wrappez vos Scaffold avec Directionality(textDirection: store.textDirection)
  TextDirection get textDirection =>
      _appLanguage == AppLanguage.ar ? TextDirection.rtl : TextDirection.ltr;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get onboardingCompleted => _onboardingCompleted;
  FirestoreService get firestore => _firestoreService;
  AuthService get auth => _authService;

  String? get coachingMessage => _coachingMessage;
  String? get coachingType => _coachingType;

  bool get gestureDetected => _gestureDetected;
  GestureType? get gestureType => _gestureType;
  double get gestureConfidence => _gestureConfidence;
  double? get gestureX => _gestureX;
  double? get gestureY => _gestureY;

  // ─── Initialisation ───────────────────────────────────────────
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? true;

    // Restaurer la langue sauvegardée
    final savedLang = prefs.getString('language') ?? 'fr';
    _appLanguage = AppLanguage.values.firstWhere(
      (l) => l.name == savedLang,
      orElse: () => AppLanguage.fr,
    );

    _onboardingCompleted = prefs.getBool('onboardingCompleted') ?? false;

    _authService.authStateChanges.listen((firebaseUser) async {
      if (firebaseUser != null) {
        final profile = await _authService.getUserProfile(firebaseUser.uid);
        _currentUser = profile;
      } else {
        _currentUser = null;
      }
      notifyListeners();
    });

    _isInitialized = true;
    notifyListeners();
  }

  // ─── Onboarding ───────────────────────────────────────────────
  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboardingCompleted', true);
    notifyListeners();
  }

  // ─── Coaching Overlay ─────────────────────────────────────────
  void showCoaching(String message, String type) {
    _coachingMessage = message;
    _coachingType = type;
    notifyListeners();
    Future.delayed(const Duration(seconds: 3), () {
      _coachingMessage = null;
      _coachingType = null;
      notifyListeners();
    });
  }

  void clearCoaching() {
    _coachingMessage = null;
    _coachingType = null;
    notifyListeners();
  }

  // ─── Gesture Feedback ─────────────────────────────────────────
  void updateGestureFeedback({
    required bool detected,
    GestureType? gesture,
    required double confidence,
    double? x,
    double? y,
  }) {
    _gestureDetected = detected;
    _gestureType = gesture;
    _gestureConfidence = confidence;
    _gestureX = x;
    _gestureY = y;
    notifyListeners();
  }

  // ─── Auth Actions ──────────────────────────────────────────────
  Future<bool> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final user = await _authService.register(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      );
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final user = await _authService.login(email: email, password: password);
      _currentUser = user;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _parseAuthError(e);
      notifyListeners();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    notifyListeners();
  }

  // ─── UI Preferences ────────────────────────────────────────────

  /// Définir le mode sombre
  Future<void> setDarkMode(bool value) async {
    _isDarkMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);
  }

  /// Basculer mode sombre / clair
  Future<void> toggleDarkMode() async => setDarkMode(!_isDarkMode);

  /// Changer la langue (accepte enum ou String)
  Future<void> setLanguage(AppLanguage lang) async {
    _appLanguage = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', lang.name);
  }

  /// Surcharge pratique : setLanguageByCode('fr') / ('en') / ('ar')
  Future<void> setLanguageByCode(String code) async {
    final lang = AppLanguage.values.firstWhere(
      (l) => l.name == code,
      orElse: () => AppLanguage.fr,
    );
    await setLanguage(lang);
  }

  // ─── Helpers ───────────────────────────────────────────────────
  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void setCurrentUser(AppUser? user) {
    _currentUser = user;
    notifyListeners();
  }

  /// Traduction des erreurs Firebase — utilise le moteur centralisé
  String _parseAuthError(dynamic e) {
    final msg = e.toString();
    if (msg.contains('user-not-found')) return t('auth_error_user_not_found');
    if (msg.contains('wrong-password')) return t('auth_error_wrong_password');
    if (msg.contains('email-already-in-use')) return t('auth_error_email_used');
    if (msg.contains('username-already-in-use'))
      return t('auth_error_username_used');
    if (msg.contains('weak-password')) return t('auth_error_weak_password');
    if (msg.contains('invalid-email')) return t('auth_error_invalid_email');
    if (msg.contains('network-request-failed')) return t('auth_error_network');
    return t('auth_error_generic');
  }
}
