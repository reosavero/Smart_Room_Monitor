import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/room_sensor.dart';

/// Service untuk fetch data sensor dari Mock API.
///
/// Menggunakan [https://jsonplaceholder.typicode.com] sebagai endpoint
/// dan memodifikasi response-nya menjadi data sensor fiktif yang realistis.
///
/// Fitur tambahan:
/// - [simulateOffline]: Jika true, fetch akan selalu gagal (untuk testing
///   fitur cache fallback tanpa perlu mematikan internet).
/// - [delaySeconds]: Menambahkan delay buatan untuk simulasi latency.
class MockApiService {
  static const String _baseUrl = 'https://jsonplaceholder.typicode.com';

  /// Mode simulasi offline — set melalui SettingsScreen untuk menguji cache.
  bool simulateOffline;

  /// Delay tambahan dalam detik (0 = tanpa delay).
  int delaySeconds;

  MockApiService({
    this.simulateOffline = false,
    this.delaySeconds = 0,
  });

  /// Daftar template sensor yang akan diisi dengan data random realistis.
  static final List<Map<String, dynamic>> _sensorTemplates = [
    {
      'id': 'sensor-001',
      'name': 'Suhu',
      'unit': '°C',
      'baseValue': 26.0,
      'variance': 4.0,
    },
    {
      'id': 'sensor-002',
      'name': 'Kelembapan',
      'unit': '%',
      'baseValue': 65.0,
      'variance': 15.0,
    },
    {
      'id': 'sensor-003',
      'name': 'Status Lampu',
      'unit': '',
      'baseValue': 0.0,
      'variance': 0.0,
    },
    {
      'id': 'sensor-004',
      'name': 'Status Kipas',
      'unit': '',
      'baseValue': 0.0,
      'variance': 0.0,
    },
  ];

  final Random _random = Random();

  /// Fetch data sensor dari Mock API.
  ///
  /// Flow:
  /// 1. Jika [simulateOffline] aktif → langsung throw [Exception].
  /// 2. Tambahkan delay buatan jika [delaySeconds] > 0.
  /// 3. Lakukan HTTP GET ke JSONPlaceholder.
  /// 4. Transformasi response menjadi list [RoomSensor] realistis.
  /// 5. Throw [Exception] jika status code != 200.
  Future<List<RoomSensor>> fetchSensors() async {
    // Simulasi offline
    if (simulateOffline) {
      await Future.delayed(const Duration(seconds: 1));
      throw Exception(
        'Mode offline simulasi aktif. Data diambil dari cache.',
      );
    }

    // Delay buatan jika dikonfigurasi
    if (delaySeconds > 0) {
      await Future.delayed(Duration(seconds: delaySeconds));
    }

    final response = await http
        .get(Uri.parse('$_baseUrl/posts/1'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return _generateSensors();
    } else {
      throw Exception(
        'Gagal mengambil data dari server. Status: ${response.statusCode}',
      );
    }
  }

  int _fetchCount = 0;

  /// Menghasilkan list sensor dengan nilai random yang realistis.
  List<RoomSensor> _generateSensors() {
    final now = DateTime.now();
    _fetchCount++;
    return _sensorTemplates.map((template) {
      final id = template['id'] as String;
      final baseValue = template['baseValue'] as double;
      final variance = template['variance'] as double;

      double value;
      bool status;

      // Lampu dan Kipas: pilih ON/OFF berdasarkan pola fetch count
      if (id == 'sensor-003') {
        // Lampu: ON saat fetch count ganjil, OFF saat genap
        status = (_fetchCount % 2 == 1);
        value = status ? 1.0 : 0.0;
      } else if (id == 'sensor-004') {
        // Kipas: ON saat fetch count kelipatan 3, OFF lainnya
        status = (_fetchCount % 3 != 0);
        value = status ? 1.0 : 0.0;
      } else {
        // Suhu & Kelembapan: nilai random realistis, selalu ON
        value = baseValue + (_random.nextDouble() * variance * 2) - variance;
        value = double.parse(value.toStringAsFixed(1));
        status = true;
      }

      return RoomSensor(
        id: id,
        name: template['name'] as String,
        value: value,
        unit: template['unit'] as String,
        status: status,
        updatedAt: now,
      );
    }).toList();
  }

  /// Mendapatkan sensor tunggal berdasarkan ID (simulasi fetch detail).
  Future<RoomSensor> fetchSensorById(String id) async {
    final sensors = await fetchSensors();
    return sensors.firstWhere(
      (s) => s.id == id,
      orElse: () => throw Exception('Sensor dengan ID $id tidak ditemukan.'),
    );
  }

  /// Serialisasi list sensor ke JSON String untuk keperluan cache.
  static String encodeSensors(List<RoomSensor> sensors) {
    return jsonEncode(sensors.map((s) => s.toJson()).toList());
  }

  /// Deserialisasi JSON String menjadi list [RoomSensor] dari cache.
  static List<RoomSensor> decodeSensors(String jsonString) {
    final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
    return decoded
        .map((e) => RoomSensor.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
