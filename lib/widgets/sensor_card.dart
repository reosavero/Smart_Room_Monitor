import 'package:flutter/material.dart';
import '../models/room_sensor.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_utils.dart';

/// Widget kartu sensor yang ditampilkan di GridView pada HomeScreen.
///
/// Fitur:
/// - Warna accent unik per posisi index
/// - Animasi staggered fade+slide saat pertama tampil
/// - Status dot ON/OFF dengan badge
/// - Nilai sensor dengan warna dinamis berdasarkan range
/// - Deskripsi kondisi ringkas di bawah nilai
class SensorCard extends StatefulWidget {
  final RoomSensor sensor;
  final int index;
  final VoidCallback onTap;

  const SensorCard({
    super.key,
    required this.sensor,
    required this.index,
    required this.onTap,
  });

  @override
  State<SensorCard> createState() => _SensorCardState();
}

class _SensorCardState extends State<SensorCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fadeAnim = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    // Staggered delay berdasarkan index agar kartu muncul bergantian
    Future.delayed(Duration(milliseconds: 60 * widget.index), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = AppColors.accentForIndex(widget.index);
    final valueColor = sensorValueColor(widget.sensor);
    final icon = sensorIcon(widget.sensor.name);
    final isActive = widget.sensor.status;

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) {
            setState(() => _isPressed = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _isPressed = false),
          child: AnimatedScale(
            scale: _isPressed ? 0.96 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              decoration: BoxDecoration(
                color: AppColors.cardBg,
                borderRadius: BorderRadius.circular(AppStyle.radiusLg),
                border: Border.all(
                  color: isActive
                      ? accentColor.withValues(alpha: _isPressed ? 0.7 : 0.4)
                      : AppColors.divider,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isActive
                        ? accentColor.withValues(alpha: _isPressed ? 0.22 : 0.12)
                        : Colors.black.withValues(alpha: 0.15),
                    blurRadius: _isPressed ? 8 : 18,
                    offset: Offset(0, _isPressed ? 2 : 6),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Row: Icon + Status badge ────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.15),
                            borderRadius:
                                BorderRadius.circular(AppStyle.radiusMd),
                          ),
                          child: Icon(icon, color: accentColor, size: 23),
                        ),
                        _StatusBadge(isActive: isActive),
                      ],
                    ),
                    const Spacer(),

                    // ── Nama sensor ─────────────────────────────────────────
                    Text(
                      widget.sensor.name,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),

                    // ── Nilai ───────────────────────────────────────────────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          sensorValueDisplay(widget.sensor),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: valueColor,
                            letterSpacing: -0.5,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            widget.sensor.unit,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // ── Mini gauge bar ──────────────────────────────────────
                    const SizedBox(height: 6),
                    _MiniGaugeBar(
                      sensor: widget.sensor,
                      color: valueColor,
                    ),

                    // ── Deskripsi kondisi ────────────────────────────────────
                    const SizedBox(height: 5),
                    Text(
                      sensorValueDescription(widget.sensor),
                      style: TextStyle(
                        fontSize: 11,
                        color: valueColor.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

/// Badge status ON/OFF kecil di sudut kanan atas kartu.
class _StatusBadge extends StatelessWidget {
  final bool isActive;
  const _StatusBadge({required this.isActive});

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.online : AppColors.offline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            isActive ? 'ON' : 'OFF',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

/// Mini gauge bar yang menampilkan progress nilai terhadap range sensor.
class _MiniGaugeBar extends StatelessWidget {
  final RoomSensor sensor;
  final Color color;
  const _MiniGaugeBar({required this.sensor, required this.color});

  @override
  Widget build(BuildContext context) {
    if (!sensor.status) {
      return Container(
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(4),
        ),
      );
    }
    final range = gaugeRangeFor(sensor.name);
    final progress = range.progressFor(sensor.value).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Stack(
        children: [
          Container(height: 4, color: AppColors.surfaceVariant),
          FractionallySizedBox(
            widthFactor: progress,
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color.withValues(alpha: 0.5), color],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
