import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/localization/language_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/pairing_service.dart';
import '../../core/device_service.dart';
import '../../core/remote_camera_service.dart';
import '../location/map/location_map_section.dart';

class DashboardScreen extends StatefulWidget {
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

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<ConnectedDevice> devices = [];
  bool isLoadingDevices = true;
  String? deviceError;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Future<void> _loadDevices() async {
    if (mounted) {
      setState(() {
        isLoadingDevices = true;
        deviceError = null;
      });
    }

    try {
      final result = await DeviceService.getConnectedDevices();

      if (!mounted) return;

      setState(() {
        devices = result;
        isLoadingDevices = false;
      });
    } on DeviceException catch (error) {
      if (!mounted) return;

      setState(() {
        deviceError = error.message;
        isLoadingDevices = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        deviceError = 'Unable to load connected devices.';
        isLoadingDevices = false;
      });
    }
  }

  Future<void> _requestRemoteCamera(BuildContext context) async {
    if (isLoadingDevices) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sedang memuat daftar perangkat.'),
        ),
      );
      return;
    }

    if (devices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada perangkat Child yang terhubung.'),
        ),
      );
      return;
    }

    ConnectedDevice selectedDevice = devices.first;
    bool loading = false;
    String? errorMessage;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> submitRequest() async {
              setDialogState(() {
                loading = true;
                errorMessage = null;
              });

              try {
                final session =
                    await RemoteCameraService.createSession(
                  selectedDevice.deviceId,
                );

                if (!dialogContext.mounted) return;

                Navigator.pop(dialogContext);

                if (!mounted) return;

                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Permintaan Remote Camera berhasil dibuat. '
                      'Status: ${session.status}',
                    ),
                    duration: const Duration(seconds: 5),
                  ),
                );
              } on RemoteCameraException catch (error) {
                if (!dialogContext.mounted) return;

                setDialogState(() {
                  loading = false;
                  errorMessage = error.message;
                });
              } catch (_) {
                if (!dialogContext.mounted) return;

                setDialogState(() {
                  loading = false;
                  errorMessage =
                      'Terjadi kesalahan saat menghubungi server.';
                });
              }
            }

            return AlertDialog(
              backgroundColor: AppTheme.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Row(
                children: [
                  Icon(
                    Icons.camera_alt_outlined,
                    color: AppTheme.cyan,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Remote Camera',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pilih perangkat Child tujuan:',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ConnectedDevice>(
                    value: selectedDevice,
                    dropdownColor: AppTheme.card,
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.navy,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Colors.white24,
                        ),
                      ),
                    ),
                    items: devices.map((device) {
                      return DropdownMenuItem<ConnectedDevice>(
                        value: device,
                        child: Text(
                          device.deviceName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: loading
                        ? null
                        : (device) {
                            if (device != null) {
                              setDialogState(() {
                                selectedDevice = device;
                              });
                            }
                          },
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.redAccent.withValues(
                            alpha: 0.3,
                          ),
                        ),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: loading
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Batal',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
                FilledButton(
                  onPressed: loading ? null : submitRequest,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.cyan,
                    foregroundColor: AppTheme.navy,
                  ),
                  child: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.navy,
                          ),
                        )
                      : const Text('Mulai Permintaan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddDeviceDialog(BuildContext context) {
    PairingCodeResult? pairingResult;
    String? errorMessage;
    bool loading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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

                await _loadDevices();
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
                      _pairingPlaceholder(),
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
                    style: TextStyle(color: Colors.white54),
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

  Widget _pairingPlaceholder() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.navy,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.cyan.withValues(alpha: 0.25),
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
            'Tekan tombol di bawah untuk membuat kode penghubung.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  String _formatLastSeen(String? value) {
    if (value == null || value.isEmpty) {
      return 'Belum ada aktivitas';
    }

    try {
      final date = DateTime.parse(value).toLocal();
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');

      return '$day/$month/${date.year} • $hour:$minute';
    } catch (_) {
      return value;
    }
  }

  Widget _buildDeviceCard(
    BuildContext context,
    AppLocalizations lang,
  ) {
    if (isLoadingDevices) {
      return _statusCard(
        const CircularProgressIndicator(
          color: AppTheme.cyan,
        ),
        'Memuat perangkat...',
      );
    }

    if (deviceError != null) {
      return _statusCard(
        const Icon(
          Icons.cloud_off_rounded,
          color: Colors.orangeAccent,
          size: 38,
        ),
        deviceError!,
        action: OutlinedButton.icon(
          onPressed: _loadDevices,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba Lagi'),
        ),
      );
    }

    if (devices.isEmpty) {
      return _statusCard(
        const Icon(
          Icons.devices_other,
          color: AppTheme.cyan,
          size: 38,
        ),
        lang.text('no_device_connected'),
        description: lang.text('add_zredroid_instruction'),
        action: OutlinedButton.icon(
          onPressed: () => _showAddDeviceDialog(context),
          icon: const Icon(Icons.add_link),
          label: Text(lang.text('add_device')),
        ),
      );
    }

    return Column(
      children: devices.map((device) {
        final hasLocation =
            device.latitude != null &&
            device.longitude != null;

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.card,
                AppTheme.card.withValues(alpha: 0.65),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppTheme.cyan.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.cyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      device.platform.toLowerCase() == 'android'
                          ? Icons.phone_android_rounded
                          : Icons.devices_rounded,
                      color: AppTheme.cyan,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          device.deviceName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          device.platform,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.link_rounded,
                    color: AppTheme.cyan,
                    size: 21,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: Colors.white12),
              const SizedBox(height: 8),
              _deviceInfoRow(
                Icons.access_time_rounded,
                'Last seen',
                _formatLastSeen(device.lastSeenAt),
              ),
              const SizedBox(height: 10),
              _deviceInfoRow(
                Icons.location_on_outlined,
                'GPS location',
                hasLocation
                    ? '${device.latitude!.toStringAsFixed(5)}, '
                        '${device.longitude!.toStringAsFixed(5)}'
                    : 'Belum ada data GPS',
              ),
              if (device.accuracy != null) ...[
                const SizedBox(height: 10),
                _deviceInfoRow(
                  Icons.gps_fixed_rounded,
                  'GPS accuracy',
                  '${device.accuracy!.toStringAsFixed(1)} m',
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _statusCard(
    Widget icon,
    String message, {
    String? description,
    Widget? action,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.cyan.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        children: [
          icon,
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: action,
            ),
          ],
        ],
      ),
    );
  }

  Widget _deviceInfoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: AppTheme.cyan,
          size: 17,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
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
          IconButton(
            onPressed: isLoadingDevices ? null : _loadDevices,
            tooltip: 'Refresh devices',
            icon: const Icon(
              Icons.refresh_rounded,
              color: AppTheme.cyan,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: lang.text('choose_language'),
            icon: const Icon(
              Icons.language,
              color: AppTheme.cyan,
            ),
            color: AppTheme.card,
            onSelected: widget.languageController.changeLanguage,
            itemBuilder: (context) {
              return DashboardScreen.languages.entries.map((entry) {
                final selected =
                    widget.languageController.locale.languageCode ==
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
      body: RefreshIndicator(
        color: AppTheme.cyan,
        onRefresh: _loadDevices,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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

        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: feature.$1 == 'remote_camera'
                ? () => _requestRemoteCamera(context)
                : null,
            child: Container(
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
            ),
          ),
        );
      },
    );
  }
}
