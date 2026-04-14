import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/sensor_provider.dart';
import '../utils/app_theme.dart';

/// SettingsScreen — Halaman pengaturan pengguna.
///
/// Fitur:
/// - Form input username dengan validasi, disimpan ke SharedPreferences.
/// - Toggle simulasi offline untuk menguji fitur cache fallback.
/// - Tombol hapus cache sensor.
/// - Info versi dan metadata proyek.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _usernameController;
  bool _isSaving = false;
  bool _hasChanges = false;

  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    final username = context.read<SettingsProvider>().username;
    _usernameController = TextEditingController(text: username);
    _usernameController.addListener(() {
      final changed = _usernameController.text.trim() !=
          context.read<SettingsProvider>().username;
      if (changed != _hasChanges) {
        setState(() => _hasChanges = changed);
      }
    });

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  // ─── Actions ─────────────────────────────────────────────────────────────

  Future<void> _saveUsername() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_hasChanges) return;

    setState(() => _isSaving = true);
    await context
        .read<SettingsProvider>()
        .updateUsername(_usernameController.text);
    setState(() {
      _isSaving = false;
      _hasChanges = false;
    });

    if (mounted) {
      _showSnackBar(
        message: 'Username berhasil disimpan!',
        icon: Icons.check_circle_rounded,
        color: AppColors.primary,
      );
    }
  }

  Future<void> _clearCache() async {
    final confirmed = await _showConfirmDialog(
      title: 'Hapus Cache?',
      content:
          'Data sensor yang tersimpan secara lokal akan dihapus. '
          'Aplikasi akan memerlukan koneksi internet untuk memuat data baru.',
      confirmLabel: 'Hapus',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && mounted) {
      await context.read<SensorProvider>().clearCache();
      if (mounted) {
        _showSnackBar(
          message: 'Cache berhasil dihapus.',
          icon: Icons.delete_sweep_rounded,
          color: AppColors.error,
        );
      }
    }
  }

  Future<void> _toggleOfflineMode(bool value) async {
    if (value) {
      // Tampilkan konfirmasi sebelum mengaktifkan mode offline
      final confirmed = await _showConfirmDialog(
        title: 'Aktifkan Mode Offline?',
        content:
            'Mode ini akan mensimulasikan kegagalan jaringan. '
            'Semua fetch data akan gagal dan provider akan mengambil data dari cache. '
            'Berguna untuk menguji fitur fallback cache.',
        confirmLabel: 'Aktifkan',
        confirmColor: AppColors.warning,
      );
      if (confirmed != true) return;
    }

    if (!mounted) return;
    await context.read<SensorProvider>().setSimulateOffline(value);

    if (mounted) {
      _showSnackBar(
        message: value
            ? 'Mode offline diaktifkan — fetch akan gagal.'
            : 'Mode offline dinonaktifkan — kembali ke API nyata.',
        icon: value ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
        color: value ? AppColors.warning : AppColors.online,
      );
      // Trigger refresh agar perubahan langsung terlihat
      if (mounted) {
        final settingsProvider = context.read<SettingsProvider>();
        context.read<SensorProvider>().refresh(
          onRefreshSource: settingsProvider.updateLastRefreshSource,
        );
      }
    }
  }

  void _showSnackBar({
    required String message,
    required IconData icon,
    required Color color,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<bool?> _showConfirmDialog({
    required String title,
    required String content,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppStyle.radiusLg),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 17,
          ),
        ),
        content: Text(
          content,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            height: 1.55,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Batal',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: confirmColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppStyle.radiusSm),
              ),
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  // ─── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppStyle.spacingMd,
            AppStyle.spacingSm,
            AppStyle.spacingMd,
            AppStyle.spacingXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Profil Pengguna ────────────────────────────────────────
              _buildSectionTitle(
                'PROFIL PENGGUNA',
                Icons.person_rounded,
              ),
              const SizedBox(height: 10),
              _buildProfileCard(),
              const SizedBox(height: 24),

              // ── 2. Data & Jaringan ────────────────────────────────────────
              _buildSectionTitle(
                'DATA & JARINGAN',
                Icons.storage_rounded,
              ),
              const SizedBox(height: 10),
              _buildNetworkCard(),
              const SizedBox(height: 24),

              // ── 3. Tentang Aplikasi ───────────────────────────────────────
              _buildSectionTitle(
                'TENTANG APLIKASI',
                Icons.info_outline_rounded,
              ),
              const SizedBox(height: 10),
              _buildAboutCard(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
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
      title: const Text(
        'Pengaturan',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      centerTitle: true,
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }

  // ─── Profile Card ─────────────────────────────────────────────────────────

  Widget _buildProfileCard() {
    return Container(
      decoration: AppStyle.cardDecoration(),
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar + current name preview
            Consumer<SettingsProvider>(
              builder: (context, settings, _) {
                return Row(
                  children: [
                    // Avatar dengan inisial
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryLight],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Text(
                          settings.username.isNotEmpty
                              ? settings.username[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nama saat ini',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          settings.username,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 20),
            const Divider(color: AppColors.divider),
            const SizedBox(height: 16),

            // Label input
            const Text(
              'Ubah Username',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),

            // Text field
            TextFormField(
              controller: _usernameController,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 15,
              ),
              cursorColor: AppColors.primary,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _saveUsername(),
              decoration: InputDecoration(
                hintText: 'Masukkan nama Anda...',
                hintStyle: const TextStyle(
                  color: AppColors.textHint,
                  fontSize: 14,
                ),
                prefixIcon: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.textHint,
                  size: 20,
                ),
                filled: true,
                fillColor: AppColors.surfaceVariant,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppStyle.radiusMd),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppStyle.radiusMd),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppStyle.radiusMd),
                  borderSide:
                      const BorderSide(color: AppColors.error, width: 1.5),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppStyle.radiusMd),
                  borderSide:
                      const BorderSide(color: AppColors.error, width: 1.5),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Username tidak boleh kosong.';
                }
                if (value.trim().length < 2) {
                  return 'Username minimal 2 karakter.';
                }
                if (value.trim().length > 30) {
                  return 'Username maksimal 30 karakter.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Tombol Simpan
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_hasChanges && !_isSaving) ? _saveUsername : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.surfaceVariant,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: AppColors.textHint,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppStyle.radiusMd),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Simpan Perubahan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Network Card ─────────────────────────────────────────────────────────

  Widget _buildNetworkCard() {
    return Consumer<SensorProvider>(
      builder: (context, provider, _) {
        return Container(
          decoration: AppStyle.cardDecoration(),
          child: Column(
            children: [
              // Toggle simulasi offline
              _ToggleTile(
                icon: provider.simulateOffline
                    ? Icons.cloud_off_rounded
                    : Icons.cloud_rounded,
                iconColor: provider.simulateOffline
                    ? AppColors.warning
                    : AppColors.accentBlue,
                title: 'Simulasi Mode Offline',
                subtitle: provider.simulateOffline
                    ? 'Aktif — fetch API akan selalu gagal (test cache)'
                    : 'Nonaktif — menggunakan API sungguhan',
                value: provider.simulateOffline,
                onChanged: _toggleOfflineMode,
              ),

              const Divider(height: 1, color: AppColors.divider, indent: 60),

              // Hapus cache
              _buildSettingsTile(
                icon: Icons.delete_sweep_rounded,
                iconColor: AppColors.error,
                title: 'Hapus Cache Sensor',
                subtitle: 'Hapus data sensor yang tersimpan secara lokal',
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textHint,
                  size: 20,
                ),
                onTap: _clearCache,
                isLast: true,
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── About Card ───────────────────────────────────────────────────────────

  Widget _buildAboutCard() {
    return Consumer<SettingsProvider>(
      builder: (context, settings, _) {
        return Container(
          decoration: AppStyle.cardDecoration(),
          child: Column(
            children: [
              _buildSettingsTile(
                icon: Icons.sensors_rounded,
                iconColor: AppColors.primary,
                title: 'Smart Room Monitor',
                subtitle: 'Versi 1.0.0 (ETS Flutter)',
                trailing: null,
                onTap: null,
              ),
              const Divider(
                  height: 1, color: AppColors.divider, indent: 60),
              _buildSettingsTile(
                icon: Icons.school_rounded,
                iconColor: AppColors.accentPurple,
                title: 'Proyek',
                subtitle: 'Workshop Pemrograman Perangkat Bergerak',
                trailing: null,
                onTap: null,
              ),
              const Divider(
                  height: 1, color: AppColors.divider, indent: 60),
              _buildSettingsTile(
                icon: Icons.code_rounded,
                iconColor: AppColors.accentBlue,
                title: 'Framework',
                subtitle: 'Flutter 3.x · Provider · SharedPreferences',
                trailing: null,
                onTap: null,
              ),
              const Divider(
                  height: 1, color: AppColors.divider, indent: 60),
              _buildSettingsTile(
                icon: Icons.api_rounded,
                iconColor: AppColors.accentGreen,
                title: 'Data Source',
                subtitle: 'Mock API via JSONPlaceholder',
                trailing: null,
                onTap: null,
              ),
              const Divider(
                  height: 1, color: AppColors.divider, indent: 60),
              _buildSettingsTile(
                icon: Icons.sync_rounded,
                iconColor: settings.lastRefreshSource == 'Online Data'
                    ? AppColors.online
                    : settings.lastRefreshSource == 'Cached Data'
                        ? AppColors.cached
                        : AppColors.textHint,
                title: 'Sumber Refresh Terakhir',
                subtitle: settings.lastRefreshSource,
                trailing: null,
                onTap: null,
                isLast: true,
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Reusable tile builders ───────────────────────────────────────────────

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required Widget? trailing,
    required VoidCallback? onTap,
    bool isLast = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppStyle.radiusLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// _ToggleTile — tile settings dengan Switch
// ─────────────────────────────────────────────────────────────────────────────

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.warning,
            activeTrackColor: AppColors.warning.withValues(alpha: 0.3),
            inactiveThumbColor: AppColors.textHint,
            inactiveTrackColor: AppColors.surfaceVariant,
          ),
        ],
      ),
    );
  }
}
