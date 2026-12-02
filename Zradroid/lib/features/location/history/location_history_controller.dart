import 'package:latlong2/latlong.dart';

class LocationHistoryController {
  static const Duration wibOffset = Duration(hours: 7);

  final Map<String, List<LatLng>> _dailyRoutes = {};

  String getDateKey(DateTime timestamp) {
    final wibTime = timestamp.toUtc().add(wibOffset);

    final year = wibTime.year.toString().padLeft(4, '0');
    final month = wibTime.month.toString().padLeft(2, '0');
    final day = wibTime.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  void addLocation({
    required LatLng position,
    required DateTime timestamp,
  }) {
    final dateKey = getDateKey(timestamp);

    _dailyRoutes.putIfAbsent(dateKey, () => []);
    _dailyRoutes[dateKey]!.add(position);
  }

  List<LatLng> getRoute(String dateKey) {
    return List.unmodifiable(
      _dailyRoutes[dateKey] ?? [],
    );
  }

  List<String> getAvailableDates() {
    final dates = _dailyRoutes.keys.toList();
    dates.sort((a, b) => b.compareTo(a));
    return dates;
  }

  void clearDay(String dateKey) {
    _dailyRoutes.remove(dateKey);
  }
}
