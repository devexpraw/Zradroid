import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class RoutePolyline {
  static Polyline build(List<LatLng> points) {
    return Polyline(
      points: points,
      color: const Color(0xFF20C4F4),
      strokeWidth: 5,
      borderColor: const Color(0xFF071426),
      borderStrokeWidth: 2,
    );
  }

  static Widget emptyState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.route_outlined,
            size: 42,
            color: Color(0xFF20C4F4),
          ),
          SizedBox(height: 10),
          Text(
            'No route history available',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}
