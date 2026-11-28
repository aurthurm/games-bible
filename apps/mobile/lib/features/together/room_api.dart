import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../progress/progress_store.dart';

class RoomApiException implements Exception {
  RoomApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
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
        throw RoomApiException(
          decoded['message'] as String? ?? 'The room server could not do that.',
          statusCode: response.statusCode,
        );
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

/// The saved player token, or a new guest player when none is saved.
Future<String> playerToken(ProgressStore store, RoomApi api, {bool renew = false}) async {
  final saved = renew ? '' : await store.readMeta('server_token') ?? '';
  if (saved.isNotEmpty) return saved;
  final created = await api.send('POST', '/v1/players', body: {'displayName': 'Guest'});
  final token = created['token'] as String? ?? '';
  await store.writeMeta('server_token', token);
  return token;
}

typedef RoomApiFactory = RoomApi Function(String baseUrl);

/// One authenticated call to the configured server. Null when no server is configured.
///
/// A rejected token is renewed once. Failures throw [RoomApiException], so callers
/// can fall back to what is on the phone.
Future<Map<String, Object?>?> serverCall(
  ProgressStore store,
  String method,
  String path, {
  Map<String, Object?>? body,
  RoomApiFactory make = RoomApi.new,
  Duration timeout = const Duration(seconds: 6),
}) async {
  final url = (await roomServerUrl(store)).replaceAll(RegExp(r'/+$'), '');
  if (url.isEmpty) return null;
  final api = make(url);
  Future<Map<String, Object?>> attempt({required bool renew}) async {
    final token = await playerToken(store, api, renew: renew);
    return api.send(method, path, body: body, token: token);
  }

  try {
    return await attempt(renew: false).timeout(timeout);
  } on RoomApiException catch (error) {
    if (error.statusCode != 401) rethrow;
    return await attempt(renew: true).timeout(timeout);
  } on TimeoutException {
    throw RoomApiException('The server took too long to answer.');
  }
}
