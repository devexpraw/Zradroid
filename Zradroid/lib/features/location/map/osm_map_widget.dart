import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_localizations.dart';
import 'map_marker.dart';

class OsmMapWidget extends StatefulWidget {
  final LatLng initialPosition;
  final LatLng? devicePosition;
  final String? deviceName;
  final List<Map<String, dynamic>> childDevices;
  final VoidCallback? onRefresh;
  final VoidCallback? onRecenter;
  final MapController mapController;

  const OsmMapWidget({
    super.key,
    required this.initialPosition,
    required this.mapController,
    this.devicePosition,
    this.deviceName,
    this.childDevices = const [],
    this.onRefresh,
    this.onRecenter,
  });

  @override
  State<OsmMapWidget> createState() => _OsmMapWidgetState();
}

class _OsmMapWidgetState extends State<OsmMapWidget>
    with WidgetsBindingObserver {
  final StreamController<void> _tileResetController =
      StreamController<void>.broadcast();

  void _resetTiles() {
    if (!_tileResetController.isClosed) {
      _tileResetController.add(null);
    }
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _resetTiles();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _resetTiles();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _resetTiles();
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tileResetController.close();
    super.dispose();
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];

    // Parent device marker.
    if (widget.devicePosition != null) {
      markers.add(
        MapMarker.device(
          position: widget.devicePosition!,
          deviceName: widget.deviceName ?? 'Parent',
        ),
      );
    }

    // Child device markers.
    for (final device in widget.childDevices) {
      final latitude = (device['latitude'] as num?)?.toDouble();
      final longitude = (device['longitude'] as num?)?.toDouble();

      if (latitude == null || longitude == null) {
        continue;
      }

      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude < -90 ||
          latitude > 90 ||
          longitude < -180 ||
          longitude > 180) {
        continue;
      }

      final name =
          device['deviceName']?.toString() ?? 'Child Device';

      markers.add(
        MapMarker.device(
          position: LatLng(latitude, longitude),
          deviceName: name,
        ),
      );
    }

    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context);
    final markers = _buildMarkers();

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          FlutterMap(
            mapController: widget.mapController,
            options: MapOptions(
              initialCenter: widget.initialPosition,
              initialZoom: 15,
              keepAlive: true,
              backgroundColor: const Color(0xFF102440),
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.exprawdev.zradroid',
                reset: _tileResetController.stream,
                panBuffer: 1,
                maxNativeZoom: 19,
              ),

              if (markers.isNotEmpty)
                MarkerLayer(
                  markers: markers,
                ),

              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    'OpenStreetMap contributors',
                  ),
                ],
              ),
            ],
          ),

          Positioned(
            top: 10,
            right: 10,
            child: Column(
              children: [
                _MapButton(
                  icon: Icons.my_location,
                  tooltip: lang.text('my_location'),
                  onPressed: widget.onRecenter,
                ),
                const SizedBox(height: 8),
                _MapButton(
                  icon: Icons.refresh,
                  tooltip: lang.text('refresh_location'),
                  onPressed: () {
                    _resetTiles();
                    widget.onRefresh?.call();
                  },
                ),
              ],
            ),
          ),

          Positioned(
            left: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF102440),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFF20C4F4)
                      .withValues(alpha: 0.4),
                ),
              ),
              child: Text(
                'Child devices: ${widget.childDevices.where((device) => device['latitude'] != null && device['longitude'] != null).length}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _MapButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF102440),
      borderRadius: BorderRadius.circular(12),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(
          icon,
          color: const Color(0xFF20C4F4),
        ),
      ),
    );
  }
}
