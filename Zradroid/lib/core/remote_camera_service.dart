
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

class RemoteCameraException implements Exception {
  final String message;

  const RemoteCameraException(this.message);

  @override
  String toString() => message;
}

class RemoteCameraSession {
  final String id;
  final String deviceId;
  final String deviceName;
  final String status;

  const RemoteCameraSession({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.status,
  });

  factory RemoteCameraSession.fromJson(
    Map<String, dynamic> json,
  ) {
    return RemoteCameraSession(
      id: json['id']?.toString() ?? '',
      deviceId: json['deviceId']?.toString() ?? '',
      deviceName: json['deviceName']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
    );
  }
}

class RemoteCameraService {
  static const String _baseUrl =
      'https://zradroid-api.exprawdev.workers.dev';

  static Future<RemoteCameraSession> createSession(
    String deviceId,
  ) async {
    if (deviceId.trim().isEmpty) {
      throw const RemoteCameraException(
        'Perangkat Child tidak valid.',
      );
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw const RemoteCameraException(
        'Silakan login kembali ke akun Google.',
      );
    }

    final idToken = await user.getIdToken(true);

    if (idToken == null || idToken.isEmpty) {
      throw const RemoteCameraException(
        'Token autentikasi tidak tersedia.',
      );
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client.postUrl(
        Uri.parse('$_baseUrl/api/remote-camera/sessions'),
      ).timeout(const Duration(seconds: 20));

      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $idToken',
      );

      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json',
      );

      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json',
      );

      request.write(jsonEncode({
        'deviceId': deviceId,
      }));

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final body = await utf8.decoder.bind(response).join();
      final decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        throw const RemoteCameraException(
          'Respons server tidak valid.',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        throw RemoteCameraException(
          decoded['error']?.toString() ??
              'Gagal membuat sesi Remote Camera.',
        );
      }

      final sessionData = decoded['session'];

      if (sessionData is! Map<String, dynamic>) {
        throw const RemoteCameraException(
          'Data sesi tidak ditemukan.',
        );
      }

      final session = RemoteCameraSession.fromJson(
        sessionData,
      );

      if (session.id.isEmpty) {
        throw const RemoteCameraException(
          'ID sesi tidak valid.',
        );
      }

      return session;
    } on TimeoutException {
      throw const RemoteCameraException(
        'Koneksi server timeout.',
      );
    } on SocketException {
      throw const RemoteCameraException(
        'Tidak dapat terhubung ke server.',
      );
    } on FormatException {
      throw const RemoteCameraException(
        'Respons server tidak dapat dibaca.',
      );
    } finally {
      client.close(force: true);
    }
  }
}
