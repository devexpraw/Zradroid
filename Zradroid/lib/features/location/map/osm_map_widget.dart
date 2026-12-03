
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_localizations.dart';
import 'map_marker.dart';

class OsmMapWidget extends StatelessWidget {
  final LatLng initialPosition;
  final LatLng? devicePosition;
  final String? deviceName;
  final VoidCallback? onRefresh;
  final VoidCallback? onRecenter;
  final MapController mapController;

  const OsmMapWidget({
    super.key,
    required this.initialPosition,
    required this.mapController,
    this.devicePosition,
    this.deviceName,
    this.onRefresh,
    this.onRecenter,
  });

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: initialPosition,
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.exprawdev.zradroid',
              ),
              if (devicePosition != null)
                MarkerLayer(
                  markers: [
                    MapMarker.device(
                      position: devicePosition!,
                      deviceName: deviceName,
                    ),
                  ],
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
                  onPressed: onRecenter,
                ),
                const SizedBox(height: 8),
                _MapButton(
                  icon: Icons.refresh,
                  tooltip: lang.text('refresh_location'),
                  onPressed: onRefresh,
                ),
              ],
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
