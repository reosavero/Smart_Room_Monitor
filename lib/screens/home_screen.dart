import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/sensor_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';
import '../widgets/sensor_card.dart';
import '../widgets/status_widgets.dart';
import 'detail_screen.dart';
import 'settings_screen.dart';
import 'profile_screen.dart';

/// HomeScreen — Dashboard utama Smart Room Monitor.
///
/// Menampilkan:
/// - Greeting pengguna
/// - Banner status data (Online/Cached)
/// - Ringkasan statistik (total sensor & yang aktif)
/// - GridView kartu sensor
/// - Navigasi ke DetailScreen dan SettingsScreen
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Animasi fade-in saat screen pertama kali muncul
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();

    // Fetch data saat screen pertama kali dimuat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final settingsProvider = context.read<SettingsProvider>();
      context.read<SensorProvider>().fetchSensors(
        onRefreshSource: settingsProvider.updateLastRefreshSource,
      );
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Consumer<SensorProvider>(
          builder: (context, provider, _) {
            return RefreshIndicator(
              onRefresh: () {
                final settingsProvider = context.read<SettingsProvider>();
                return provider.refresh(
                  onRefreshSource: settingsProvider.updateLastRefreshSource,
                );
              },
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              child: _buildBody(context, provider),
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.background,
      elevation: 0,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.sensors_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Smart Room Monitor',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.person_rounded, color: AppColors.textSecondary),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            );
          },
          tooltip: 'Profil',
        ),
        IconButton(
          icon: const Icon(Icons.settings_rounded, color: AppColors.textSecondary),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          },
          tooltip: 'Pengaturan',
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildBody(BuildContext context, SensorProvider provider) {
    // ── Loading state ─────────────────────────────────────────────────────
    if (provider.isLoading) {
      return const LoadingStateWidget(message: 'Mengambil data sensor...');
    }

    // ── Error state (tanpa cache) ─────────────────────────────────────────
    if (provider.hasError && !provider.hasData) {
      return ErrorStateWidget(
        message: provider.errorMessage,
        onRetry: provider.refresh,
      );
    }

    // ── Data loaded (dari API atau cache) ─────────────────────────────────
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _buildHeader(context, provider),
        ),
        if (provider.sensors.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStateWidget(onRefresh: provider.refresh),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(AppStyle.spacingMd),
            sliver: _buildSensorGrid(context, provider),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, SensorProvider provider) {
    final username = context.watch<SettingsProvider>().username;
    final now = DateTime.now();
    final greeting = _getGreeting(now.hour);
    final lastUpdated = provider.lastFetchTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Data status banner ─────────────────────────────────────────────
        DataStatusBanner(
          isCached: provider.isCached,
          errorMessage: provider.isCached ? provider.errorMessage : null,
        ),

        // ── Greeting ──────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppStyle.spacingMd,
            AppStyle.spacingMd,
            AppStyle.spacingMd,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, $username 👋',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                lastUpdated != null
                    ? 'Diperbarui: ${DateFormat('dd MMM yyyy, HH:mm').format(lastUpdated)}'
                    : 'Belum ada data terbaru',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
        ),

        // ── Statistics row ────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppStyle.spacingMd,
            AppStyle.spacingMd,
            AppStyle.spacingMd,
            0,
          ),
          child: Row(
            children: [
              Expanded(
                child: _StatCard(
                  label: 'Total Sensor',
                  value: provider.sensors.length.toString(),
                  icon: Icons.sensors_rounded,
                  color: AppColors.accentBlue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Sensor Aktif',
                  value: provider.activeSensors.toString(),
                  icon: Icons.check_circle_rounded,
                  color: AppColors.accentGreen,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  label: 'Tidak Aktif',
                  value: (provider.sensors.length - provider.activeSensors)
                      .toString(),
                  icon: Icons.cancel_rounded,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
        ),

        // ── Section title ─────────────────────────────────────────────────
        const Padding(
          padding: EdgeInsets.fromLTRB(
            AppStyle.spacingMd,
            AppStyle.spacingLg,
            AppStyle.spacingMd,
            0,
          ),
          child: Row(
            children: [
              Text(
                'Monitor Sensor',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Spacer(),
              Text(
                'Ketuk kartu untuk detail',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textHint,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSensorGrid(BuildContext context, SensorProvider provider) {
    final sensors = provider.sensors;

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.88,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final sensor = sensors[index];
          return SensorCard(
            sensor: sensor,
            index: index,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DetailScreen(sensorId: sensor.id),
                ),
              );
            },
          );
        },
        childCount: sensors.length,
      ),
    );
  }

  String _getGreeting(int hour) {
    if (hour < 12) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }
}

/// Widget kartu statistik kecil di header Home.
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppStyle.radiusMd),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textHint,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
