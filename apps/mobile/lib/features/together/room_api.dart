import 'dart:convert';
import 'dart:io';

import '../progress/progress_store.dart';

class RoomApiException implements Exception {
  RoomApiException(this.message);
  final String message;
}

class RoomApi {
  RoomApi(this.baseUrl);

  final String baseUrl;

  Future<Map<String, Object?>> send(String method, String path, {Map<String, Object?>? body, String? token}) async {
    final client = HttpClient();
    try {
      final request = await client.openUrl(method, Uri.parse('$baseUrl$path'));
      request.headers.contentType = ContentType.json;
      if (token != null && token.isNotEmpty) request.headers.set('authorization', 'Bearer $token');
      if (body != null) request.add(utf8.encode(jsonEncode(body)));
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      final decoded = text.isEmpty ? <String, Object?>{} : jsonDecode(text);
      if (decoded is! Map) throw RoomApiException('The server sent an unexpected reply.');
      if (response.statusCode >= 400) {
        throw RoomApiException(decoded['message'] as String? ?? 'The room server could not do that.');
      }
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } on RoomApiException {
      rethrow;
    } catch (_) {
      throw RoomApiException('The room server could not be reached.');
    } finally {
      client.close();
    }
  }
}

Future<String> roomServerUrl(ProgressStore store) async {
  final saved = await store.readMeta('server_url');
  if (saved != null && saved.trim().isNotEmpty) return saved.trim();
  return const String.fromEnvironment('BIBLE_GAMES_SERVER');
}
