import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider untuk mengelola pengaturan pengguna yang persisten.
///
/// Menyimpan ke [SharedPreferences]:
/// - [username]: nama pengguna
/// - [isDarkMode]: tema gelap (selalu true di app ini, tersimpan untuk referensi)
/// - [lastRefreshSource]: sumber data terakhir ("Online" / "Cache")
class SettingsProvider extends ChangeNotifier {
  static const String _usernameKey = 'username';
  static const String _darkModeKey = 'dark_mode';
  static const String _lastRefreshKey = 'last_refresh_source';

  String _username = 'Pengguna';
  bool _isDarkMode = true;
  String _lastRefreshSource = 'Belum ada data';

  String get username => _username;
  bool get isDarkMode => _isDarkMode;
  String get lastRefreshSource => _lastRefreshSource;

  /// Memuat semua pengaturan dari [SharedPreferences] saat aplikasi dimulai.
  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _username = prefs.getString(_usernameKey) ?? 'Pengguna';
    _isDarkMode = prefs.getBool(_darkModeKey) ?? true;
    _lastRefreshSource = prefs.getString(_lastRefreshKey) ?? 'Belum ada data';
    notifyListeners();
  }

  /// Memperbarui username dan menyimpannya ke [SharedPreferences].
  Future<void> updateUsername(String newUsername) async {
    if (newUsername.trim().isEmpty) return;
    _username = newUsername.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usernameKey, _username);
    notifyListeners();
  }

  /// Memperbarui sumber refresh terakhir ("Online Data" / "Cached Data").
  Future<void> updateLastRefreshSource(String source) async {
    _lastRefreshSource = source;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastRefreshKey, source);
    notifyListeners();
  }

  /// Toggle dark mode (tersimpan ke SharedPreferences sebagai state persisten).
  Future<void> toggleDarkMode(bool value) async {
    _isDarkMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_darkModeKey, value);
    notifyListeners();
  }
}
