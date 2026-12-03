
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/device_service.dart';
import '../../../core/theme/app_theme.dart';
import 'route_polyline.dart';

class LocationHistoryScreen extends StatefulWidget {
  const LocationHistoryScreen({super.key});

  @override
  State<LocationHistoryScreen> createState() =>
      _LocationHistoryScreenState();
}

class _LocationHistoryScreenState
    extends State<LocationHistoryScreen> {
  static const List<Color> routeColors = [
    Color(0xFF20C4F4),
    Color(0xFFB56CFF),
    Color(0xFF35D49A),
    Color(0xFFFFB547),
  ];

  final MapController mapController = MapController();

  List<ConnectedDevice> devices = [];
  final Map<String, List<DeviceRoutePoint>> routes = {};
  final Map<String, List<String>> deviceDates = {};

  List<String> availableDates = [];

  String? selectedDate;

  bool isLoadingDevices = true;
  bool isLoadingRoutes = false;

  String? errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDevices();
  }

  Color _colorForDevice(int index) {
    return routeColors[index % routeColors.length];
  }

  Future<void> _loadDevices() async {
    if (mounted) {
      setState(() {
        isLoadingDevices = true;
        errorMessage = null;
      });
    }

    try {
      final result = await DeviceService.getConnectedDevices();

      if (!mounted) return;

      devices = result;

      await _loadAvailableDates();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.toString();
        isLoadingDevices = false;
      });
    }
  }

  Future<void> _loadAvailableDates() async {
    final Map<String, List<String>> loadedDates = {};

    try {
      for (final device in devices) {
        final dates = await DeviceService.getDeviceRouteDates(
          deviceId: device.deviceId,
        );

        loadedDates[device.deviceId] = dates;
      }

      final allDates = <String>{};

      for (final dates in loadedDates.values) {
        allDates.addAll(dates);
      }

      final sortedDates = allDates.toList()
        ..sort((a, b) => b.compareTo(a));

      if (!mounted) return;

      setState(() {
        deviceDates
          ..clear()
          ..addAll(loadedDates);

        availableDates = sortedDates;
        selectedDate =
            sortedDates.isNotEmpty ? sortedDates.first : null;

        isLoadingDevices = false;
      });

      if (selectedDate != null) {
        await _loadRoutes();
      }
    } catch (error) {
      if (!mounted) return;

      setState(() {
        errorMessage = error.toString();
        isLoadingDevices = false;
      });
    }
  }

  Future<void> _loadRoutes() async {
    final date = selectedDate;

    if (date == null) return;

    setState(() {
      isLoadingRoutes = true;
      errorMessage = null;
      routes.clear();
    });

    try {
      for (final device in devices) {
        final dates = deviceDates[device.deviceId] ?? [];

        if (!dates.contains(date)) {
          continue;
        }

        final route = await DeviceService.getDeviceRouteHistory(
          deviceId: device.deviceId,
          date: date,
        );

        if (route.isNotEmpty) {
          routes[device.deviceId] = route;
        }
      }

      if (!mounted) return;

      setState(() {
        isLoadingRoutes = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        isLoadingRoutes = false;
        errorMessage = error.toString();
      });
    }
  }

  List<Polyline> _buildPolylines() {
    final result = <Polyline>[];

    for (int index = 0; index < devices.length; index++) {
      final device = devices[index];
      final points = routes[device.deviceId];

      if (points == null || points.isEmpty) {
        continue;
      }

      final coordinates = points.map((point) {
        return LatLng(
          point.latitude,
          point.longitude,
        );
      }).toList();

      if (coordinates.length < 2) {
        continue;
      }

      result.add(
        Polyline(
          points: coordinates,
          color: _colorForDevice(index),
          strokeWidth: 5,
          borderColor: const Color(0xFF071426),
          borderStrokeWidth: 2,
        ),
      );
    }

    return result;
  }

  LatLng? _getMapCenter() {
    for (final device in devices) {
      final points = routes[device.deviceId];

      if (points != null && points.isNotEmpty) {
        return LatLng(
          points.first.latitude,
          points.first.longitude,
        );
      }
    }

    return null;
  }

  int _totalRoutePoints() {
    return routes.values.fold<int>(
      0,
      (total, points) => total + points.length,
    );
  }

  Widget _buildDeviceLegend() {
    final visibleDevices = devices.where((device) {
      final points = routes[device.deviceId];
      return points != null && points.isNotEmpty;
    }).toList();

    if (visibleDevices.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Child devices',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...visibleDevices.map((device) {
            final index = devices.indexOf(device);
            final points = routes[device.deviceId] ?? [];

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _colorForDevice(index),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      device.deviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${points.length} points',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final center = _getMapCenter();
    final polylines = _buildPolylines();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Location History'),
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            onPressed: isLoadingDevices || isLoadingRoutes
                ? null
                : _loadDevices,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoadingDevices
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (errorMessage != null)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        errorMessage!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                        ),
                      ),
                    ),

                  if (devices.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'No connected Child devices.',
                        style: TextStyle(
                          color: Colors.white70,
                        ),
                      ),
                    ),

                  DropdownButtonFormField<String>(
                    value: selectedDate,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Select date (WIB)',
                      filled: true,
                      fillColor: AppTheme.card,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: availableDates.map((date) {
                      return DropdownMenuItem(
                        value: date,
                        child: Text(date),
                      );
                    }).toList(),
                    onChanged: isLoadingRoutes
                        ? null
                        : (date) async {
                            setState(() {
                              selectedDate = date;
                            });

                            await _loadRoutes();
                          },
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: isLoadingRoutes
                          ? const Center(
                              child: CircularProgressIndicator(),
                            )
                          : center == null
                              ? RoutePolyline.emptyState()
                              : FlutterMap(
                                  mapController: mapController,
                                  options: MapOptions(
                                    initialCenter: center,
                                    initialZoom: 15,
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName:
                                          'com.exprawdev.zradroid',
                                    ),
                                    PolylineLayer(
                                      polylines: polylines,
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
                    ),
                  ),

                  const SizedBox(height: 12),

                  _buildDeviceLegend(),

                  const SizedBox(height: 10),

                  Text(
                    'Total route points: ${_totalRoutePoints()}',
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
