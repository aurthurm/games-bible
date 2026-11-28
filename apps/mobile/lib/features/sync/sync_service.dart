import 'dart:async';

import '../progress/progress_store.dart';
import '../together/room_api.dart';

class SyncReport {
  const SyncReport({this.sent = 0, this.remaining = 0, this.offline = false});

  final int sent;
  final int remaining;
  final bool offline;
}

/// Sends queued progress events to /v1/sync/events. Play never waits for it.
///
/// Every status the server gives an event (applied, duplicate, stale, invalid) is final, so the
/// batch leaves the queue. A network error or a 5xx keeps it for the next flush.
class SyncService {
  SyncService(this.store, {this.make = RoomApi.new, this.delay = const Duration(seconds: 4)}) {
    store.onSyncQueued = schedule;
  }

  final ProgressStore store;
  final RoomApiFactory make;
  final Duration delay;
  Timer? _timer;
  bool _flushing = false;

  void schedule() {
    if (_timer?.isActive ?? false) return;
    _timer = Timer(delay, () => unawaited(flush()));
  }

  void dispose() {
    _timer?.cancel();
    store.onSyncQueued = null;
  }

  Future<SyncReport> flush() async {
    if (_flushing) return const SyncReport();
    _flushing = true;
    var sent = 0;
    try {
      while (true) {
        final batch = await store.pendingSyncEvents(limit: 100);
        if (batch.isEmpty) return SyncReport(sent: sent);
        final Map<String, Object?>? reply;
        try {
          reply = await serverCall(store, 'POST', '/v1/sync/events', body: {
            'events': [for (final event in batch) event.payload],
          }, make: make);
        } on RoomApiException catch (error) {
          final code = error.statusCode;
          if (code != null && code >= 400 && code < 500 && code != 401 && code != 429) {
            await store.removeSyncEvents([for (final event in batch) event.eventId]);
            continue;
          }
          return SyncReport(sent: sent, remaining: batch.length, offline: true);
        }
        if (reply == null) return SyncReport(sent: sent, remaining: batch.length, offline: true);
        await store.removeSyncEvents([for (final event in batch) event.eventId]);
        sent += batch.length;
      }
    } finally {
      _flushing = false;
    }
  }
}
