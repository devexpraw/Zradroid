import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/device_service.dart';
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

  List<Map<String, dynamic>> childDevices = [];

  bool isLoading = false;
  String? childLocationError;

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
      childLocationError = null;
    });

    // Load Parent GPS location.
    try {
      final position =
          await locationController.getCurrentLocation();

      if (!mounted) return;

      setState(() {
        currentPosition = position;
        devicePosition = position;
      });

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
    }

    // Load all connected Child devices from the backend.
    try {
      final devices = await DeviceService.getConnectedDevices();

      if (!mounted) return;

      final locations = devices.map((device) {
        return <String, dynamic>{
          'deviceId': device.deviceId,
          'deviceName': device.deviceName,
          'platform': device.platform,
          'latitude': device.latitude,
          'longitude': device.longitude,
          'accuracy': device.accuracy,
          'recordedAt': device.recordedAt,
          'lastSeenAt': device.lastSeenAt,
        };
      }).toList();

      setState(() {
        childDevices = locations;
        childLocationError = null;
      });
    } on DeviceException catch (error) {
      if (!mounted) return;

      setState(() {
        childLocationError = error.message;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        childLocationError =
            'Unable to load Child GPS locations.';
      });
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
              deviceName: 'Parent',
              childDevices: childDevices,
              onRefresh: refreshLocation,
              onRecenter: recenterMap,
            ),
          ),

          if (isLoading)
            const Positioned(
              top: 12,
              left: 12,
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF20C4F4),
                ),
              ),
            ),

          if (childLocationError != null)
            Positioned(
              left: 10,
              right: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF102440),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.orangeAccent.withValues(
                      alpha: 0.5,
                    ),
                  ),
                ),
                child: Text(
                  childLocationError!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
