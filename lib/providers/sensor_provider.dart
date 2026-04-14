import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/room_sensor.dart';
import '../services/mock_api_service.dart';

/// Enum untuk merepresentasikan status loading provider.
enum SensorStatus { initial, loading, loaded, error }

/// Provider utama untuk mengelola data sensor ruangan.
///
/// Bertanggung jawab untuk:
/// - Fetch data dari [MockApiService]
/// - Menyimpan data ke cache ([SharedPreferences])
/// - Fallback ke cache saat fetch API gagal
/// - Mengelola status [isCached] dan [errorMessage]
/// - Mode simulasi offline untuk testing fitur cache
class SensorProvider extends ChangeNotifier {
  late MockApiService _apiService;

  // ─── State ───────────────────────────────────────────────────────────────
  List<RoomSensor> _sensors = [];
  SensorStatus _status = SensorStatus.initial;
  bool _isCached = false;
  String _errorMessage = '';
  DateTime? _lastFetchTime;
  bool _simulateOffline = false;

  // ─── Cache keys ───────────────────────────────────────────────────────────
  static const String _cacheKey = 'cached_sensors';
  static const String _cacheDateKey = 'cache_date';
  static const String _offlineKey = 'simulate_offline';

  // ─── Constructor ─────────────────────────────────────────────────────────
  SensorProvider() {
    _apiService = MockApiService(simulateOffline: _simulateOffline);
  }

  // ─── Getters ──────────────────────────────────────────────────────────────
  List<RoomSensor> get sensors => List.unmodifiable(_sensors);
  SensorStatus get status => _status;
  bool get isCached => _isCached;
  String get errorMessage => _errorMessage;
  DateTime? get lastFetchTime => _lastFetchTime;
  bool get isLoading => _status == SensorStatus.loading;
  bool get hasError => _status == SensorStatus.error;
  bool get hasData => _sensors.isNotEmpty;
  bool get simulateOffline => _simulateOffline;

  /// Menghitung jumlah sensor yang aktif (status ON).
  int get activeSensors => _sensors.where((s) => s.status).length;

  /// Mencari sensor berdasarkan ID dari daftar yang sudah di-load.
  RoomSensor? findById(String id) {
    try {
      return _sensors.firstWhere((s) => s.id == id);
    } catch (_) {
      return null;
    }
  }

  // ─── Methods ──────────────────────────────────────────────────────────────

  /// Memuat preferensi simulasi offline dari SharedPreferences.
  Future<void> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _simulateOffline = prefs.getBool(_offlineKey) ?? false;
    _apiService = MockApiService(simulateOffline: _simulateOffline);
    notifyListeners();
  }

  /// Toggle mode simulasi offline dan simpan ke SharedPreferences.
  Future<void> setSimulateOffline(bool value) async {
    _simulateOffline = value;
    _apiService = MockApiService(simulateOffline: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_offlineKey, value);
    notifyListeners();
  }

  /// Memuat data sensor dari API. Jika gagal, gunakan cache lokal.
  ///
  /// Flow:
  /// 1. Set status ke [SensorStatus.loading]
  /// 2. Coba fetch dari API via [MockApiService]
  /// 3. Jika berhasil → simpan ke cache, set [isCached] = false
  /// 4. Jika gagal → coba muat dari [SharedPreferences], set [isCached] = true
  /// 5. Jika cache juga kosong → set status [SensorStatus.error]
  ///
  /// [onRefreshSource] dipanggil setelah fetch selesai dengan label sumber data.
  Future<void> fetchSensors({
    void Function(String source)? onRefreshSource,
  }) async {
    _setLoading();

    try {
      final sensors = await _apiService.fetchSensors();
      _sensors = sensors;
      _isCached = false;
      _lastFetchTime = DateTime.now();
      _status = SensorStatus.loaded;
      _errorMessage = '';

      // Simpan ke cache untuk fallback berikutnya
      await _saveToCache(sensors);
      onRefreshSource?.call('Online Data');
    } catch (e) {
      // API gagal — coba load dari cache
      final cached = await _loadFromCache();
      if (cached != null && cached.isNotEmpty) {
        _sensors = cached;
        _isCached = true;
        _status = SensorStatus.loaded;
        _errorMessage = _simulateOffline
            ? 'Mode offline diaktifkan. Menampilkan data cache.'
            : 'Koneksi gagal. Menampilkan data cache terakhir.';
        onRefreshSource?.call('Cached Data');
      } else {
        // Cache juga tidak ada
        _status = SensorStatus.error;
        _errorMessage = _simulateOffline
            ? 'Mode offline aktif dan belum ada data cache tersimpan.\n'
                'Nonaktifkan mode offline atau tunggu hingga data ter-cache.'
            : 'Gagal mengambil data dan tidak ada cache tersedia.\n'
                'Periksa koneksi internet Anda lalu coba lagi.';
        onRefreshSource?.call('Error');
      }
    }

    notifyListeners();
  }

  /// Refresh data — alias untuk [fetchSensors] yang lebih eksplisit.
  Future<void> refresh({
    void Function(String source)? onRefreshSource,
  }) => fetchSensors(onRefreshSource: onRefreshSource);

  // ─── Private helpers ──────────────────────────────────────────────────────

  void _setLoading() {
    _status = SensorStatus.loading;
    notifyListeners();
  }

  /// Menyimpan list sensor ke [SharedPreferences] sebagai JSON string.
  Future<void> _saveToCache(List<RoomSensor> sensors) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = MockApiService.encodeSensors(sensors);
      await prefs.setString(_cacheKey, encoded);
      await prefs.setString(_cacheDateKey, DateTime.now().toIso8601String());
    } catch (_) {
      // Gagal menyimpan cache tidak kritis — abaikan
    }
  }

  /// Memuat list sensor dari [SharedPreferences].
  ///
  /// Mengembalikan [null] jika cache tidak tersedia atau rusak.
  Future<List<RoomSensor>?> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = prefs.getString(_cacheKey);
      final dateStr = prefs.getString(_cacheDateKey);

      if (encoded == null) return null;

      if (dateStr != null) {
        _lastFetchTime = DateTime.tryParse(dateStr);
      }

      return MockApiService.decodeSensors(encoded);
    } catch (_) {
      return null;
    }
  }

  /// Menghapus cache dari [SharedPreferences].
  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    await prefs.remove(_cacheDateKey);
  }
}
