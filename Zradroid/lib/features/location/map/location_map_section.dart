
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_localizations.dart';
import 'osm_map_widget.dart';
import 'map_controller.dart';

class LocationMapSection extends StatefulWidget {
  const LocationMapSection({super.key});

  @override
  State<LocationMapSection> createState() =>
      _LocationMapSectionState();
}

class _LocationMapSectionState extends State<LocationMapSection> {
  final MapController locationController = MapController();
  final fm.MapController mapController = fm.MapController();

  LatLng currentPosition = const LatLng(-2.5, 118.0);
  LatLng? devicePosition;

  bool isLoading = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        refreshLocation();
      }
    });
  }

  String getLocationErrorMessage(
    AppLocalizations lang,
    Object error,
  ) {
    final errorCode = error
        .toString()
        .replaceFirst('Exception: ', '');

    switch (errorCode) {
      case 'location_service_disabled':
        return lang.text('location_service_disabled');
      case 'location_permission_denied':
        return lang.text('location_permission_denied');
      case 'location_permission_permanently_denied':
        return lang.text(
          'location_permission_permanently_denied',
        );
      default:
        return lang.text('location_unknown_error');
    }
  }

  Future<void> refreshLocation() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    try {
      final position =
          await locationController.getCurrentLocation();

      if (!mounted) return;

      // Update the device marker and current location.
      setState(() {
        currentPosition = position;
        devicePosition = position;
      });

      // Move the actual map camera to the GPS coordinates.
      mapController.move(position, 16);
    } catch (error) {
      if (!mounted) return;

      final lang = AppLocalizations.of(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            getLocationErrorMessage(lang, error),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> recenterMap() async {
    if (devicePosition == null) {
      await refreshLocation();
      return;
    }

    if (!mounted) return;

    mapController.move(devicePosition!, 16);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: Stack(
        children: [
          Positioned.fill(
            child: OsmMapWidget(
              mapController: mapController,
              initialPosition: currentPosition,
              devicePosition: devicePosition,
              deviceName: 'This Device',
              onRefresh: refreshLocation,
              onRecenter: recenterMap,
            ),
          ),
          if (isLoading)
            const Positioned(
              top: 12,
              left: 12,
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
