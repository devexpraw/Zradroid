import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';

class PairingCodeResult {
  final String code;
  final int activeDevices;
  final int maxDevices;

  const PairingCodeResult({
    required this.code,
    required this.activeDevices,
    required this.maxDevices,
  });

  factory PairingCodeResult.fromJson(Map<String, dynamic> json) {
    return PairingCodeResult(
      code: json['code']?.toString() ?? '',
      activeDevices: (json['activeDevices'] as num?)?.toInt() ?? 0,
      maxDevices: (json['maxZredroidDevices'] as num?)?.toInt() ?? 4,
    );
  }
}

class PairingService {
  static const String _baseUrl =
      'https://zradroid-api.exprawdev.workers.dev';

  static Future<PairingCodeResult> generateCode() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw const PairingException(
        'Silakan login kembali ke akun Google.',
      );
    }

    final idToken = await user.getIdToken(true);

    if (idToken == null || idToken.isEmpty) {
      throw const PairingException(
        'Token login tidak tersedia. Silakan login ulang.',
      );
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);

    try {
      final request = await client
          .postUrl(Uri.parse('$_baseUrl/api/pairing/code'))
          .timeout(const Duration(seconds: 20));

      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $idToken',
      );
      request.headers.contentType = ContentType.json;
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json',
      );

      final response = await request.close().timeout(
        const Duration(seconds: 20),
      );

      final responseBody =
          await utf8.decoder.bind(response).join();

      final dynamic decoded = jsonDecode(responseBody);

      if (decoded is! Map<String, dynamic>) {
        throw const PairingException(
          'Respons server tidak valid.',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        final message = decoded['error']?.toString();

        throw PairingException(
          message == null || message.isEmpty
              ? 'Gagal membuat kode pairing (' +
                  response.statusCode.toString() +
                  ').'
              : message,
        );
      }

      final result = PairingCodeResult.fromJson(decoded);

      if (!RegExp(r'^\d{6}$').hasMatch(result.code)) {
        throw const PairingException(
          'Server mengirim kode pairing yang tidak valid.',
        );
      }

      return result;
    } on TimeoutException {
      throw const PairingException(
        'Koneksi ke server timeout. Coba lagi.',
      );
    } on SocketException {
      throw const PairingException(
        'Tidak dapat terhubung ke server. Periksa internet.',
      );
    } on FormatException {
      throw const PairingException(
        'Respons server tidak dapat dibaca.',
      );
    } finally {
      client.close(force: true);
    }
  }
}

class PairingException implements Exception {
  final String message;

  const PairingException(this.message);

  @override
  String toString() => message;
}
