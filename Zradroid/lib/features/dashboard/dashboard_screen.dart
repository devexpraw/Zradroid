import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/pairing_service.dart';
import '../location/map/location_map_section.dart';

class DashboardScreen extends StatelessWidget {
  final LanguageController languageController;

  const DashboardScreen({
    super.key,
    required this.languageController,
  });

  static const Map<String, String> languages = {
    'en': 'English',
    'id': 'Bahasa Indonesia',
    'hi': 'हिन्दी',
    'th': 'ไทย',
    'vi': 'Tiếng Việt',
    'ar': 'العربية',
  };

  void _showAddDeviceDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            PairingCodeResult? pairingResult;
            String? errorMessage;
            bool loading = false;

            Future<void> generateCode() async {
              setDialogState(() {
                loading = true;
                errorMessage = null;
              });

              try {
                final result =
                    await PairingService.generateCode();

                if (!dialogContext.mounted) return;

                setDialogState(() {
                  pairingResult = result;
                  loading = false;
                });
              } on PairingException catch (error) {
                if (!dialogContext.mounted) return;

                setDialogState(() {
                  errorMessage = error.message;
                  loading = false;
                });
              } catch (_) {
                if (!dialogContext.mounted) return;

                setDialogState(() {
                  errorMessage =
                      'Terjadi kesalahan. Silakan coba lagi.';
                  loading = false;
                });
              }
            }

            return AlertDialog(
              backgroundColor: AppTheme.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.link_rounded,
                    color: AppTheme.cyan,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pair Zredroid',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Buat kode penghubung untuk aplikasi Zredroid '
                      'di perangkat yang ingin dihubungkan.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 22),

                    if (pairingResult == null && !loading)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppTheme.navy,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.cyan.withValues(
                              alpha: 0.25,
                            ),
                          ),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.password_rounded,
                              color: AppTheme.cyan,
                              size: 38,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Belum ada kode pairing',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Tekan tombol di bawah untuk membuat '
                              'kode penghubung.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 25),
                        child: Column(
                          children: [
                            CircularProgressIndicator(
                              color: AppTheme.cyan,
                            ),
                            SizedBox(height: 14),
                            Text(
                              'Membuat kode pairing...',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (pairingResult != null && !loading) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 22,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.navy,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.cyan.withValues(
                              alpha: 0.4,
                            ),
                          ),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'YOUR PAIRING CODE',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SelectableText(
                              pairingResult!.code,
                              style: const TextStyle(
                                color: AppTheme.cyan,
                                fontSize: 34,
                                letterSpacing: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Masukkan kode ini di aplikasi Zredroid.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: AppTheme.navy.withValues(
                            alpha: 0.7,
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.devices_rounded,
                              color: AppTheme.cyan,
                              size: 21,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Perangkat terhubung: '
                                '${pairingResult!.activeDevices}'
                                ' / ${pairingResult!.maxDevices}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    if (errorMessage != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.redAccent.withValues(
                              alpha: 0.3,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                errorMessage!,
                                style: const TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: loading
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Close',
                    style: TextStyle(
                      color: Colors.white54,
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: loading ? null : generateCode,
                  icon: Icon(
                    pairingResult == null
                        ? Icons.add_link
                        : Icons.refresh,
                    size: 18,
                  ),
                  label: Text(
                    pairingResult == null
                        ? 'Buat Kode'
                        : 'Ganti Kode',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.cyan,
                    foregroundColor: AppTheme.navy,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppTheme.cyan,
                    AppTheme.purple,
                  ],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Zradroid',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: lang.text('choose_language'),
            icon: const Icon(
              Icons.language,
              color: AppTheme.cyan,
            ),
            color: AppTheme.card,
            onSelected: languageController.changeLanguage,
            itemBuilder: (context) {
              return languages.entries.map((entry) {
                final selected =
                    languageController.locale.languageCode ==
                        entry.key;

                return PopupMenuItem<String>(
                  value: entry.key,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            color: selected
                                ? AppTheme.cyan
                                : Colors.white,
                            fontWeight: selected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (selected)
                        const Icon(
                          Icons.check,
                          color: AppTheme.cyan,
                          size: 18,
                        ),
                    ],
                  ),
                );
              }).toList();
            },
          ),
          IconButton(
            onPressed: () {},
            tooltip: lang.text('notifications'),
            icon: const Icon(Icons.notifications_none),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lang.text('dashboard'),
              style: Theme.of(context)
                  .textTheme
                  .headlineMedium
                  ?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
            ),
            const SizedBox(height: 5),
            Text(
              lang.text('manage_devices'),
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),

            _sectionTitle(lang.text('live_location')),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: const LocationMapSection(),
            ),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionTitle(lang.text('connected_devices')),
                TextButton.icon(
                  onPressed: () => _showAddDeviceDialog(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(lang.text('add_device')),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.cyan,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildDeviceCard(context, lang),

            const SizedBox(height: 24),

            _sectionTitle(lang.text('monitoring_features')),
            const SizedBox(height: 5),
            Text(
              lang.text('monitoring_instruction'),
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),

            _buildFeatureGrid(lang),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildDeviceCard(
    BuildContext context,
    AppLocalizations lang,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.card,
            AppTheme.card.withValues(alpha: 0.65),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.cyan.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppTheme.cyan.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.devices_other,
              color: AppTheme.cyan,
              size: 30,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            lang.text('no_device_connected'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            lang.text('add_zredroid_instruction'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showAddDeviceDialog(context),
              icon: const Icon(Icons.add_link),
              label: Text(lang.text('add_device')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.cyan,
                side: const BorderSide(color: AppTheme.cyan),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureGrid(AppLocalizations lang) {
    final features = [
      ('remote_camera', Icons.camera_alt_outlined, AppTheme.cyan),
      ('sound_around', Icons.mic_none_rounded, AppTheme.purple),
      ('live_screen', Icons.screen_share_outlined, AppTheme.blue),
      ('typed_text', Icons.keyboard_alt_outlined, AppTheme.cyan),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: features.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.12,
      ),
      itemBuilder: (context, index) {
        final feature = features[index];

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: feature.$3.withValues(alpha: 0.25),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: feature.$3.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  feature.$2,
                  color: feature.$3,
                  size: 29,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                lang.text(feature.$1),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
