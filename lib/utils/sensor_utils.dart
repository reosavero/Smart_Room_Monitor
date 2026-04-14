import 'package:flutter/material.dart';
import '../models/room_sensor.dart';
import 'app_theme.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Icon helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Mengembalikan [IconData] yang relevan berdasarkan nama sensor.
IconData sensorIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('suhu') || n.contains('temperatur')) return Icons.thermostat_rounded;
  if (n.contains('kelembapan') || n.contains('humidity')) return Icons.water_drop_rounded;
  if (n.contains('udara') || n.contains('air') || n.contains('aqi')) return Icons.air_rounded;
  if (n.contains('cahaya') || n.contains('lux')) return Icons.light_mode_rounded;
  if (n.contains('kebisingan') || n.contains('bising')) return Icons.graphic_eq_rounded;
  if (n.contains('co') || n.contains('karbon')) return Icons.cloud_rounded;
  if (n.contains('lampu')) return Icons.lightbulb_rounded;
  if (n.contains('kipas') || n.contains('fan')) return Icons.mode_fan_off_rounded;
  return Icons.sensors_rounded;
}

// ─────────────────────────────────────────────────────────────────────────────
// Status helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Mengembalikan label status sensor yang lebih ramah.
String sensorStatusLabel(RoomSensor sensor) =>
    sensor.status ? 'Aktif' : 'Tidak Aktif';

// ─────────────────────────────────────────────────────────────────────────────
// Color helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Mengembalikan warna untuk nilai suhu berdasarkan range normal.
Color temperatureColor(double value) {
  if (value < 18) return AppColors.accentBlue;
  if (value < 26) return AppColors.accentGreen;
  if (value < 30) return AppColors.accentYellow;
  return AppColors.accentOrange;
}

/// Mengembalikan warna untuk nilai kelembapan berdasarkan range normal.
Color humidityColor(double value) {
  if (value < 30) return AppColors.accentOrange;
  if (value <= 70) return AppColors.accentGreen;
  return AppColors.accentBlue;
}

/// Mengembalikan warna untuk nilai AQI (Air Quality Index).
Color aqiColor(double value) {
  if (value <= 50) return AppColors.accentGreen;
  if (value <= 100) return AppColors.accentYellow;
  if (value <= 150) return AppColors.accentOrange;
  return AppColors.error;
}

/// Mengembalikan warna untuk nilai intensitas cahaya (lux).
Color lightColor(double value) {
  if (value < 100) return AppColors.accentPurple;
  if (value <= 500) return AppColors.accentGreen;
  return AppColors.accentYellow;
}

/// Mengembalikan warna untuk nilai kebisingan (dB).
Color noiseColor(double value) {
  if (value <= 45) return AppColors.accentGreen;
  if (value <= 65) return AppColors.accentYellow;
  return AppColors.error;
}

/// Mengembalikan warna untuk nilai CO₂ (ppm).
Color co2Color(double value) {
  if (value <= 600) return AppColors.accentGreen;
  if (value <= 1000) return AppColors.accentYellow;
  return AppColors.error;
}

/// Mengembalikan warna nilai sensor berdasarkan tipe sensor.
Color sensorValueColor(RoomSensor sensor) {
  if (!sensor.status) return AppColors.textHint;
  final n = sensor.name.toLowerCase();
  if (n.contains('suhu') || n.contains('temperatur')) return temperatureColor(sensor.value);
  if (n.contains('kelembapan')) return humidityColor(sensor.value);
  if (n.contains('udara') || n.contains('aqi')) return aqiColor(sensor.value);
  if (n.contains('cahaya') || n.contains('lux')) return lightColor(sensor.value);
  if (n.contains('kebisingan') || n.contains('bising')) return noiseColor(sensor.value);
  if (n.contains('co')) return co2Color(sensor.value);
  if (n.contains('lampu') || n.contains('kipas')) return AppColors.accentGreen;
  return AppColors.accentGreen;
}

// ─────────────────────────────────────────────────────────────────────────────
// Description helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Mengembalikan deskripsi status nilai sensor.
String sensorValueDescription(RoomSensor sensor) {
  if (!sensor.status) return 'Mati / Tidak Aktif';
  final n = sensor.name.toLowerCase();
  if (n.contains('suhu') || n.contains('temperatur')) {
    final v = sensor.value;
    if (v < 18) return 'Terlalu Dingin';
    if (v < 26) return 'Normal';
    if (v < 30) return 'Hangat';
    return 'Terlalu Panas';
  }
  if (n.contains('kelembapan')) {
    final v = sensor.value;
    if (v < 30) return 'Terlalu Kering';
    if (v <= 70) return 'Normal';
    return 'Terlalu Lembap';
  }
  if (n.contains('lampu')) return 'Menyala Terang';
  if (n.contains('kipas')) return 'Berputar';
  return 'Normal';
}

/// Fungsi helper untuk menampilkan nilai di UI agar widget status lampu atau kipas
/// tidak menampilkan angka 0.0 jika aktif.
String sensorValueDisplay(RoomSensor sensor) {
  if (!sensor.status) return '--';
  final n = sensor.name.toLowerCase();
  if (n.contains('lampu') || n.contains('kipas')) return 'ON';
  return sensor.value.toStringAsFixed(1);
}

// ─────────────────────────────────────────────────────────────────────────────
// Gauge helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Data range untuk gauge per sensor.
class SensorGaugeRange {
  final double min;
  final double max;
  final double warningLow;
  final double warningHigh;
  final double criticalLow;
  final double criticalHigh;

  const SensorGaugeRange({
    required this.min,
    required this.max,
    required this.warningLow,
    required this.warningHigh,
    this.criticalLow = double.negativeInfinity,
    this.criticalHigh = double.infinity,
  });

  /// Menghitung posisi nilai sebagai progress (0.0 – 1.0).
  double progressFor(double value) {
    final clamped = value.clamp(min, max);
    return (clamped - min) / (max - min);
  }
}

/// Mengembalikan [SensorGaugeRange] berdasarkan nama sensor.
SensorGaugeRange gaugeRangeFor(String name) {
  final n = name.toLowerCase();
  if (n.contains('suhu') || n.contains('temperatur')) {
    return const SensorGaugeRange(
      min: 10, max: 40, warningLow: 18, warningHigh: 30,
      criticalLow: 14, criticalHigh: 35,
    );
  }
  if (n.contains('kelembapan')) {
    return const SensorGaugeRange(
      min: 0, max: 100, warningLow: 30, warningHigh: 70,
      criticalLow: 20, criticalHigh: 80,
    );
  }
  if (n.contains('lampu') || n.contains('kipas')) {
    return const SensorGaugeRange(
      min: 0, max: 1, warningLow: 0, warningHigh: 1,
    );
  }
  return const SensorGaugeRange(min: 0, max: 100, warningLow: 0, warningHigh: 80);
}
