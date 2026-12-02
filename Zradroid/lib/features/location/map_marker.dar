import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapMarker {
  static Marker device({
    required LatLng position,
    String? deviceName,
  }) {
    return Marker(
      point: position,
      width: 150,
      height: 70,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF102440),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0xFF20C4F4),
              ),
            ),
            child: Text(
              deviceName ?? 'Connected Device',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(
            Icons.location_on,
            color: Color(0xFF20C4F4),
            size: 32,
          ),
        ],
      ),
    );
  }
}
