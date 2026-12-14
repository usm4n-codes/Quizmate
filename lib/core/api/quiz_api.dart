import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

class QuizApi {
  static const baseUrl = String.fromEnvironment('BACKEND_URL');

  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? data,
    List<int>? fileBytes,
    String? filename,
    String? method,
  }) async {
    final uri = Uri.tryParse(baseUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        !['http', 'https'].contains(uri.scheme)) {
      throw Exception(
        'Set BACKEND_URL to a valid API address, e.g. https://your-service.up.railway.app.',
      );
    }
    if (uri.scheme == 'http' && const bool.fromEnvironment('dart.vm.product')) {
      throw Exception(
        'Use a debug build for local Wi-Fi testing. Release builds require HTTPS.',
      );
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final auth = Supabase.instance.client.auth;
      var session = auth.currentSession;
      if (session == null) throw Exception('Sign in again to continue.');
      if (session.isExpired) session = (await auth.refreshSession()).session;
      if (session == null) throw Exception('Sign in again to continue.');
      final req = await client.openUrl(
        method ?? (data != null || fileBytes != null ? 'POST' : 'GET'),
        Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}$path'),
      );
      req.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer ${session.accessToken}',
      );
      if (fileBytes != null) {
        final boundary = 'quizmate${DateTime.now().microsecondsSinceEpoch}';
        final safeName = (filename ?? 'notes.txt').replaceAll(
          RegExp(r'[^a-zA-Z0-9._-]'),
          '_',
        );
        req.headers.set(
          HttpHeaders.contentTypeHeader,
          'multipart/form-data; boundary=$boundary',
        );
        req.add(
          utf8.encode(
            '--$boundary\r\nContent-Disposition: form-data; name="file"; filename="$safeName"\r\nContent-Type: application/octet-stream\r\n\r\n',
          ),
        );
        req.add(fileBytes);
        req.add(utf8.encode('\r\n--$boundary--\r\n'));
      } else if (data != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(data));
      }
      final response = await req.close().timeout(const Duration(minutes: 10));
      final raw = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 30));
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      if (response.statusCode >= 400) {
        throw Exception(decoded['error'] ?? 'Request failed.');
      }
      return decoded;
    } on SocketException {
      throw Exception(
        'Cannot reach the server. Check your internet connection and backend address.',
      );
    } on TimeoutException {
      throw Exception(
        'Request timed out. Refresh to check whether it completed before retrying.',
      );
    } on FormatException {
      throw Exception('Unexpected server response. Check BACKEND_URL.');
    } finally {
      client.close(force: true);
    }
  }
}
