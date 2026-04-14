import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/room_sensor.dart';
import '../providers/sensor_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_utils.dart';

/// DetailScreen — Menampilkan informasi lengkap satu sensor dengan animasi.
///
/// Menerima [sensorId] dan mencari sensor dari [SensorProvider].
/// Menampilkan:
/// - Hero value card dengan animasi fade + slide dari bawah
/// - Gauge bar animasi untuk visualisasi nilai relatif terhadap range
/// - Kartu kondisi saat ini dengan warna dinamis
/// - Metadata lengkap (ID, status, satuan, waktu update)
/// - Deskripsi informatif tentang sensor
class DetailScreen extends StatefulWidget {
  final String sensorId;

  const DetailScreen({super.key, required this.sensorId});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen>
    with TickerProviderStateMixin {
  late final AnimationController _slideController;
  late final AnimationController _gaugeController;

  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _gaugeAnimation;

  @override
  void initState() {
    super.initState();

    // Animasi slide + fade untuk konten
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));
    _fadeAnimation = CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
    );

    // Animasi gauge bar (delayed sedikit setelah konten muncul)
    _gaugeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _gaugeAnimation = CurvedAnimation(
      parent: _gaugeController,
      curve: Curves.easeOutCubic,
    );

    _slideController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _gaugeController.forward();
    });
  }

  @override
  void dispose() {
    _slideController.dispose();
    _gaugeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SensorProvider>();
    final sensor = provider.findById(widget.sensorId);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(sensor),
      body: sensor == null
          ? _buildNotFound()
          : _buildContent(context, sensor, provider),
    );
  }

  PreferredSizeWidget _buildAppBar(RoomSensor? sensor) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: AppColors.textSecondary,
          size: 20,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        sensor?.name ?? 'Detail Sensor',
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      centerTitle: true,
      actions: [
        // Refresh button untuk load ulang sensor terkini
        IconButton(
          icon: const Icon(
            Icons.refresh_rounded,
            color: AppColors.textSecondary,
            size: 22,
          ),
          onPressed: () {
            final settingsProvider = context.read<SettingsProvider>();
            context.read<SensorProvider>().refresh(
              onRefreshSource: settingsProvider.updateLastRefreshSource,
            );
            // Ulang animasi gauge
            _gaugeController
              ..reset()
              ..forward();
          },
          tooltip: 'Refresh',
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildNotFound() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.sensors_off_rounded,
              size: 32,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Sensor tidak ditemukan.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: const Text('Kembali'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    RoomSensor sensor,
    SensorProvider provider,
  ) {
    final index = provider.sensors.indexWhere((s) => s.id == sensor.id);
    final accentColor = AppColors.accentForIndex(index < 0 ? 0 : index);
    final valueColor = sensorValueColor(sensor);
    final gaugeRange = gaugeRangeFor(sensor.name);

    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppStyle.spacingMd,
            AppStyle.spacingSm,
            AppStyle.spacingMd,
            AppStyle.spacingXl,
          ),
          child: Column(
            children: [
              // ── 1. Hero value card ─────────────────────────────────────────
              _buildHeroValueCard(sensor, accentColor, valueColor),
              const SizedBox(height: 14),

              // ── 2. Gauge bar ───────────────────────────────────────────────
              _buildGaugeCard(sensor, accentColor, valueColor, gaugeRange),
              const SizedBox(height: 14),

              // ── 3. Kondisi saat ini ────────────────────────────────────────
              _buildConditionCard(sensor, valueColor),
              const SizedBox(height: 14),

              // ── 4. Metadata ────────────────────────────────────────────────
              _buildMetadataCard(sensor),
              const SizedBox(height: 14),

              // ── 5. Info sensor ─────────────────────────────────────────────
              _buildSensorInfoCard(sensor, accentColor),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Hero Value Card ────────────────────────────────────────────────────────

  Widget _buildHeroValueCard(
    RoomSensor sensor,
    Color accentColor,
    Color valueColor,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.cardBg, accentColor.withValues(alpha: 0.10)],
        ),
        borderRadius: BorderRadius.circular(AppStyle.radiusXl),
        border: Border.all(color: accentColor.withValues(alpha: 0.35), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // Icon
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              sensorIcon(sensor.name),
              color: accentColor,
              size: 34,
            ),
          ),
          const SizedBox(height: 16),

          // Nama sensor
          Text(
            sensor.name,
            style: const TextStyle(
              fontSize: 15,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),

          // Nilai besar
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                sensorValueDisplay(sensor),
                style: TextStyle(
                  fontSize: 68,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                  height: 1,
                  letterSpacing: -2,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 6),
                child: Text(
                  sensor.unit,
                  style: TextStyle(
                    fontSize: 22,
                    color: valueColor.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Status chip ON / OFF
          _StatusChip(isActive: sensor.status),
        ],
      ),
    );
  }

  // ─── Gauge Bar Card ──────────────────────────────────────────────────────────

  Widget _buildGaugeCard(
    RoomSensor sensor,
    Color accentColor,
    Color valueColor,
    SensorGaugeRange range,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AppStyle.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.speed_rounded, size: 16, color: accentColor),
              const SizedBox(width: 8),
              const Text(
                'Indikator Nilai',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (!sensor.status)
            const Center(
              child: Text(
                'Sensor tidak aktif — data tidak tersedia',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textHint,
                ),
              ),
            )
          else ...[
            // Label min / max
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${range.min.toStringAsFixed(0)} ${sensor.unit}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
                Text(
                  '${range.max.toStringAsFixed(0)} ${sensor.unit}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Gauge bar animasi
            AnimatedBuilder(
              animation: _gaugeAnimation,
              builder: (context, _) {
                final progress =
                    range.progressFor(sensor.value) * _gaugeAnimation.value;
                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Stack(
                        children: [
                          // Track
                          Container(
                            height: 12,
                            width: double.infinity,
                            color: AppColors.surfaceVariant,
                          ),
                          // Fill
                          FractionallySizedBox(
                            widthFactor: progress.clamp(0.0, 1.0),
                            child: Container(
                              height: 12,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    valueColor.withValues(alpha: 0.6),
                                    valueColor,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(100),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Nilai saat ini dengan persentase
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _GaugeDot(color: valueColor),
                        const SizedBox(width: 6),
                        Text(
                          '${sensorValueDisplay(sensor)} ${sensor.unit}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: valueColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '(${(range.progressFor(sensor.value) * 100).toStringAsFixed(0)}% dari max)',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 12),
            // Zona legenda
            _buildGaugeLegend(range, sensor),
          ],
        ],
      ),
    );
  }

  Widget _buildGaugeLegend(SensorGaugeRange range, RoomSensor sensor) {
    return const Row(
      children: [
        _LegendDot(color: AppColors.accentGreen, label: 'Normal'),
        SizedBox(width: 16),
        _LegendDot(color: AppColors.accentYellow, label: 'Perhatian'),
        SizedBox(width: 16),
        _LegendDot(color: AppColors.error, label: 'Kritis'),
      ],
    );
  }

  // ─── Condition Card ──────────────────────────────────────────────────────────

  Widget _buildConditionCard(RoomSensor sensor, Color valueColor) {
    final description = sensorValueDescription(sensor);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: AppStyle.cardDecoration(
        borderColor: valueColor.withValues(alpha: 0.3),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: valueColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              sensor.status
                  ? Icons.check_circle_outline_rounded
                  : Icons.highlight_off_rounded,
              color: valueColor,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kondisi Saat Ini',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textHint,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: valueColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Metadata Card ───────────────────────────────────────────────────────────

  Widget _buildMetadataCard(RoomSensor sensor) {
    final updatedStr = DateFormat(
      'dd MMM yyyy, HH:mm:ss',
      'id_ID',
    ).format(sensor.updatedAt);

    return Container(
      width: double.infinity,
      decoration: AppStyle.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Text(
              'Informasi Sensor',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const Divider(
            color: AppColors.divider,
            height: 24,
            indent: 20,
            endIndent: 20,
          ),
          _MetaRow(label: 'ID Sensor', value: sensor.id),
          _MetaRow(
            label: 'Status',
            value: sensor.status ? 'ON (Aktif)' : 'OFF (Tidak Aktif)',
            valueColor:
                sensor.status ? AppColors.online : AppColors.offline,
          ),
          _MetaRow(label: 'Satuan Ukur', value: sensor.unit),
          _MetaRow(
            label: 'Nilai Terkini',
            value: sensor.status
                ? '${sensorValueDisplay(sensor)} ${sensor.unit}'
                : 'Tidak tersedia',
          ),
          _MetaRow(
            label: 'Terakhir Diperbarui',
            value: updatedStr,
            isLast: true,
          ),
        ],
      ),
    );
  }

  // ─── Sensor Info Card ────────────────────────────────────────────────────────

  Widget _buildSensorInfoCard(RoomSensor sensor, Color accentColor) {
    final description = _getSensorDescription(sensor.name);
    final tips = _getSensorTips(sensor);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AppStyle.cardDecoration(
        borderColor: accentColor.withValues(alpha: 0.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: accentColor),
              const SizedBox(width: 8),
              const Text(
                'Tentang Sensor Ini',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          if (tips != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppStyle.radiusMd),
                border: Border.all(color: accentColor.withValues(alpha: 0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 15,
                    color: accentColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tips,
                      style: TextStyle(
                        fontSize: 12,
                        color: accentColor,
                        height: 1.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Helper texts ────────────────────────────────────────────────────────────

  String _getSensorDescription(String name) {
    final n = name.toLowerCase();
    if (n.contains('lampu')) {
      return 'Lampu ruangan dikontrol otomatis atau manual. Menunjukkan status daya pada perangkat pencahayaan saat ini.';
    }
    if (n.contains('kipas') || n.contains('fan')) {
      return 'Kipas angin atau exhaust memantau status sirkulasi udara di dalam ruangan.';
    }
    if (n.contains('suhu') || n.contains('temperatur')) {
      return 'Sensor suhu mengukur temperatur udara ruangan dalam satuan '
          'derajat Celsius (°C). Rentang kenyamanan manusia umumnya '
          'berada di antara 20°C hingga 26°C.';
    }
    if (n.contains('kelembapan')) {
      return 'Sensor kelembapan mengukur kadar uap air di udara (Relative '
          'Humidity). Tingkat kelembapan ideal untuk kenyamanan dan '
          'kesehatan adalah 40%–70%.';
    }
    if (n.contains('udara') || n.contains('aqi')) {
      return 'Sensor kualitas udara mengukur Air Quality Index (AQI). '
          'Nilai ≤50 dikategorikan Baik, 51–100 Sedang, '
          '101–150 Tidak Sehat bagi kelompok sensitif, >150 Berbahaya.';
    }
    if (n.contains('cahaya') || n.contains('lux')) {
      return 'Sensor cahaya mengukur intensitas pencahayaan dalam satuan lux. '
          'Pencahayaan ideal untuk ruang kerja/belajar adalah 300–500 lux. '
          'Pencahayaan yang buruk dapat menyebabkan kelelahan mata.';
    }
    if (n.contains('kebisingan') || n.contains('bising') ||
        n.contains('noise')) {
      return 'Sensor kebisingan mengukur tingkat intensitas suara dalam '
          'desibel (dB). Lingkungan yang nyaman umumnya berada di bawah '
          '55 dB. Paparan >85 dB dalam jangka panjang dapat merusak '
          'pendengaran.';
    }
    if (n.contains('co')) {
      return 'Sensor CO₂ mengukur konsentrasi karbon dioksida dalam udara (ppm). '
          'Konsentrasi normal di luar ruangan ±400 ppm. Di dalam ruangan '
          'yang berventilasi baik ≤1000 ppm. Level >1000 ppm dapat '
          'menyebabkan kantuk dan penurunan konsentrasi.';
    }
    return 'Sensor lingkungan yang memantau kondisi ruangan secara real-time '
        'untuk memastikan kenyamanan dan keselamatan penghuni.';
  }

  String? _getSensorTips(RoomSensor sensor) {
    if (!sensor.status) return null;
    final n = sensor.name.toLowerCase();
    if (n.contains('suhu') && sensor.value > 28) {
      return 'Suhu di atas 28°C — pertimbangkan untuk menyalakan AC atau '
          'membuka ventilasi ruangan.';
    }
    if (n.contains('kelembapan') && sensor.value > 75) {
      return 'Kelembapan terlalu tinggi — gunakan dehumidifier atau buka '
          'jendela untuk sirkulasi udara.';
    }
    if (n.contains('udara') && sensor.value > 100) {
      return 'Kualitas udara menurun — hindari aktivitas fisik berat di '
          'dalam ruangan dan pastikan ventilasi terbuka.';
    }
    if (n.contains('co') && sensor.value > 800) {
      return 'Kadar CO₂ mulai tinggi — segera buka ventilasi atau pintu '
          'untuk mendatangkan udara segar.';
    }
    if (n.contains('kebisingan') && sensor.value > 65) {
      return 'Tingkat kebisingan cukup tinggi — pertimbangkan penggunaan '
          'earplug atau peredam suara.';
    }
    return null;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private helper widgets
// ─────────────────────────────────────────────────────────────────────────────

/// Chip status ON / OFF dengan dot berpulsa (simulasi via AnimatedContainer).
class _StatusChip extends StatelessWidget {
  final bool isActive;
  const _StatusChip({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.online : AppColors.offline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(
            isActive ? 'Sensor Aktif — ON' : 'Sensor Tidak Aktif — OFF',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dot kecil berwarna untuk indikator gauge.
class _GaugeDot extends StatelessWidget {
  final Color color;
  const _GaugeDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Item legenda gauge (dot + label).
class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: AppColors.textHint),
        ),
      ],
    );
  }
}

/// Row metadata key-value dalam kartu informasi sensor.
class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isLast;

  const _MetaRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textHint,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 20),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(
            color: AppColors.divider,
            height: 1,
            indent: 20,
            endIndent: 20,
          ),
      ],
    );
  }
}
