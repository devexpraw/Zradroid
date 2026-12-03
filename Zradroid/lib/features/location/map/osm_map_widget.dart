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

  @override
  Widget build(BuildContext context) {
    final lang = AppLocalizations.of(context);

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

              if (widget.devicePosition != null)
                MarkerLayer(
                  markers: [
                    MapMarker.device(
                      position: widget.devicePosition!,
                      deviceName: widget.deviceName,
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
