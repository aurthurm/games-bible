import 'package:bible_games/features/together/room_api.dart';

typedef FakeHandler = Map<String, Object?> Function(
  String method,
  String path,
  Map<String, Object?>? body,
  String? token,
);

/// A RoomApi that answers from a function, so tests need no server. Guest sign-in always works.
class FakeApi extends RoomApi {
  FakeApi(this.handler, {this.guestToken = 'tok'}) : super('http://fake');

  final FakeHandler handler;
  final String guestToken;

  @override
  Future<Map<String, Object?>> send(String method, String path, {Map<String, Object?>? body, String? token}) async {
    if (path == '/v1/players') return {'token': guestToken};
    return handler(method, path, body, token);
  }
}
