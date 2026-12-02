import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_theme.dart';
import 'location_history_controller.dart';
import 'route_polyline.dart';

class LocationHistoryScreen extends StatefulWidget {
  const LocationHistoryScreen({super.key});

  @override
  State<LocationHistoryScreen> createState() =>
      _LocationHistoryScreenState();
}

class _LocationHistoryScreenState
    extends State<LocationHistoryScreen> {
  final LocationHistoryController historyController =
      LocationHistoryController();

  String? selectedDate;

  @override
  Widget build(BuildContext context) {
    final dates = historyController.getAvailableDates();

    final route = selectedDate == null
        ? <LatLng>[]
        : historyController.getRoute(selectedDate!);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Location History'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              value: selectedDate,
              decoration: InputDecoration(
                labelText: 'Select date (WIB)',
                filled: true,
                fillColor: AppTheme.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: dates.map((date) {
                return DropdownMenuItem(
                  value: date,
                  child: Text(date),
                );
              }).toList(),
              onChanged: (date) {
                setState(() {
                  selectedDate = date;
                });
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: route.isEmpty
                    ? RoutePolyline.emptyState()
                    : FlutterMap(
                        options: MapOptions(
                          initialCenter: route.first,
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
                            polylines: [
                              RoutePolyline.build(route),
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
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Route points: ${route.length}',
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
