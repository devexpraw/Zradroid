import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'map_marker.dart';

class OsmMapWidget extends StatelessWidget {
  final LatLng initialPosition;
  final LatLng? devicePosition;
  final String? deviceName;
  final VoidCallback? onRefresh;

  const OsmMapWidget({
    super.key,
    required this.initialPosition,
    this.devicePosition,
    this.deviceName,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          FlutterMap(
            key: ValueKey(initialPosition),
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
            child: Material(
              color: const Color(0xFF102440),
              borderRadius: BorderRadius.circular(12),
              child: IconButton(
                onPressed: onRefresh,
                icon: const Icon(
                  Icons.refresh,
                  color: Color(0xFF20C4F4),
                ),
                tooltip: 'Refresh location',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
