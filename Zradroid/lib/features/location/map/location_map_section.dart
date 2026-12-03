
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'osm_map_widget.dart';
import 'map_controller.dart';

class LocationMapSection extends StatefulWidget {
  const LocationMapSection({super.key});

  @override
  State<LocationMapSection> createState() =>
      _LocationMapSectionState();
}

class _LocationMapSectionState
    extends State<LocationMapSection> {
  final MapController locationController = MapController();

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

  Future<void> refreshLocation() async {
    if (isLoading) return;

    setState(() => isLoading = true);

    try {
      final position =
          await locationController.getCurrentLocation();

      if (!mounted) return;

      setState(() {
        currentPosition = position;
        devicePosition = position;
      });
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: Stack(
        children: [
          Positioned.fill(
            child: OsmMapWidget(
              initialPosition: currentPosition,
              devicePosition: devicePosition,
              deviceName: 'This Device',
              onRefresh: refreshLocation,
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
