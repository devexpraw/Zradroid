import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

class ConnectedDevice {
  final String deviceId;
  final String deviceName;
  final String platform;
  final String? lastSeenAt;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final String? recordedAt;

  const ConnectedDevice({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    this.lastSeenAt,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.recordedAt,
  });

  factory ConnectedDevice.fromJson(Map<String, dynamic> json) {
    return ConnectedDevice(
      deviceId: json['deviceId']?.toString() ?? '',
      deviceName: json['deviceName']?.toString() ?? 'Unknown device',
      platform: json['platform']?.toString() ?? 'Unknown',
      lastSeenAt: json['lastSeenAt']?.toString(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      accuracy: (json['accuracy'] as num?)?.toDouble(),
      recordedAt: json['recordedAt']?.toString(),
    );
  }
}

class DeviceRoutePoint {
  final double latitude;
  final double longitude;
  final double? accuracy;
  final String recordedAt;
  final String localDate;

  const DeviceRoutePoint({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    required this.recordedAt,
    required this.localDate,
  });

  factory DeviceRoutePoint.fromJson(
    Map<String, dynamic> json,
  ) {
    return DeviceRoutePoint(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracy: (json['accuracy'] as num?)?.toDouble(),
      recordedAt: json['recordedAt']?.toString() ?? '',
      localDate: json['localDate']?.toString() ?? '',
    );
  }
}

class DeviceService {
  static const String _baseUrl =
      'https://zradroid-api.exprawdev.workers.dev';

  static Future<String> _getIdToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw const DeviceException(
        'Silakan login kembali ke akun Google.',
      );
    }

    final idToken = await user.getIdToken(true);

    if (idToken == null || idToken.isEmpty) {
      throw const DeviceException(
        'Token login tidak tersedia.',
      );
    }

    return idToken;
  }

  static Future<List<ConnectedDevice>> getConnectedDevices() async {
    final idToken = await _getIdToken();

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.getUrl(
        Uri.parse('$_baseUrl/api/devices/locations'),
      ).timeout(const Duration(seconds: 20));

      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $idToken',
      );

      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json',
      );

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final body = await utf8.decoder.bind(response).join();
      final dynamic decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        throw const DeviceException(
          'Respons server tidak valid.',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        throw DeviceException(
          decoded['error']?.toString() ??
              'Gagal mengambil daftar perangkat.',
        );
      }

      final devices = decoded['devices'];

      if (devices is! List) {
        throw const DeviceException(
          'Data perangkat tidak valid.',
        );
      }

      return devices
          .whereType<Map<String, dynamic>>()
          .map(ConnectedDevice.fromJson)
          .toList();
    } on TimeoutException {
      throw const DeviceException(
        'Koneksi server timeout.',
      );
    } on SocketException {
      throw const DeviceException(
        'Tidak dapat terhubung ke server.',
      );
    } on FormatException {
      throw const DeviceException(
        'Respons server tidak dapat dibaca.',
      );
    } finally {
      client.close(force: true);
    }
  }

  // Get available route history dates for one Child device.
  static Future<List<String>> getDeviceRouteDates({
    required String deviceId,
  }) async {
    if (deviceId.trim().isEmpty) {
      throw const DeviceException(
        'ID perangkat tidak valid.',
      );
    }

    final idToken = await _getIdToken();

    final uri = Uri.parse(
      '$_baseUrl/api/devices/route-dates',
    ).replace(
      queryParameters: {
        'deviceId': deviceId,
      },
    );

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.getUrl(uri).timeout(
        const Duration(seconds: 20),
      );

      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $idToken',
      );

      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json',
      );

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final body = await utf8.decoder.bind(response).join();
      final dynamic decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        throw const DeviceException(
          'Respons tanggal riwayat tidak valid.',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        throw DeviceException(
          decoded['error']?.toString() ??
              'Gagal mengambil tanggal riwayat.',
        );
      }

      final dates = decoded['dates'];

      if (dates is! List) {
        throw const DeviceException(
          'Daftar tanggal riwayat tidak valid.',
        );
      }

      return dates
          .whereType<String>()
          .toList();
    } on TimeoutException {
      throw const DeviceException(
        'Koneksi server timeout.',
      );
    } on SocketException {
      throw const DeviceException(
        'Tidak dapat terhubung ke server.',
      );
    } on FormatException {
      throw const DeviceException(
        'Respons server tidak dapat dibaca.',
      );
    } finally {
      client.close(force: true);
    }
  }

  // Get route points for one Child device and selected WIB date.
  static Future<List<DeviceRoutePoint>> getDeviceRouteHistory({
    required String deviceId,
    required String date,
  }) async {
    if (deviceId.trim().isEmpty) {
      throw const DeviceException(
        'ID perangkat tidak valid.',
      );
    }

    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
      throw const DeviceException(
        'Format tanggal harus YYYY-MM-DD.',
      );
    }

    final idToken = await _getIdToken();

    final uri = Uri.parse(
      '$_baseUrl/api/devices/route-history',
    ).replace(
      queryParameters: {
        'deviceId': deviceId,
        'date': date,
      },
    );

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.getUrl(uri).timeout(
        const Duration(seconds: 20),
      );

      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $idToken',
      );

      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json',
      );

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final body = await utf8.decoder.bind(response).join();
      final dynamic decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        throw const DeviceException(
          'Respons riwayat perjalanan tidak valid.',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        throw DeviceException(
          decoded['error']?.toString() ??
              'Gagal mengambil riwayat perjalanan.',
        );
      }

      final route = decoded['route'];

      if (route is! List) {
        throw const DeviceException(
          'Data rute tidak valid.',
        );
      }

      return route
          .whereType<Map<String, dynamic>>()
          .map(DeviceRoutePoint.fromJson)
          .toList();
    } on TimeoutException {
      throw const DeviceException(
        'Koneksi server timeout.',
      );
    } on SocketException {
      throw const DeviceException(
        'Tidak dapat terhubung ke server.',
      );
    } on FormatException {
      throw const DeviceException(
        'Respons server tidak dapat dibaca.',
      );
    } finally {
      client.close(force: true);
    }
  }
}

class DeviceException implements Exception {
  final String message;

  const DeviceException(this.message);

  @override
  String toString() => message;
}
