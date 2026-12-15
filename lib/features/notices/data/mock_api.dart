import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/debug.dart';

/// A fake server behind Dio, answering from assets/mock/notices.json.
class MockApi implements HttpClientAdapter {
  List<Map<String, dynamic>>? _db;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final isGet = options.method == 'GET';
    // 5 s load so the skeletons are visible, as the brief asks.
    await Future<void>.delayed(Duration(milliseconds: isGet ? 5000 : 600));
    await _requireInternet(options);

    if (isGet && DebugFailures.failNextLoad) {
      DebugFailures.failNextLoad = false;
      return _json({'message': 'Mock load failure'}, 500);
    }
    if (!isGet && DebugFailures.failNextSave) {
      DebugFailures.failNextSave = false;
      return _json({'message': 'Mock save failure'}, 500);
    }

    final db = _db ??=
        ((jsonDecode(await rootBundle.loadString('assets/mock/notices.json'))
                    as Map)['notices']
                as List)
            .cast<Map<String, dynamic>>();
    final path = options.uri.path;

    if (isGet && path == '/notices') {
      final unread = options.uri.queryParameters['filter'] == 'unread';
      return _json({
        'server_time': DateTime.now().toUtc().toIso8601String(),
        'notices': [
          for (final n in db)
            if (!unread || n['is_read'] != true) n,
        ],
        // Empty state: comment out the line above and uncomment the next one.
        // 'notices': [],
      });
    }
    if (!isGet && path == '/notices/read-all') {
      final unread = db.where((n) => n['is_read'] != true).toList();
      for (final n in unread) {
        n['is_read'] = true;
      }
      return _json({'updated': unread.length});
    }
    final id = RegExp(r'^/notices/([^/]+)/read$').firstMatch(path)?.group(1);
    final notice = db.where((n) => n['id'] == id).firstOrNull;
    if (!isGet && notice != null) {
      notice['is_read'] = true;
      return _json({'id': id, 'is_read': true});
    }
    return _json({'message': 'Not found'}, 404);
  }

  @override
  void close({bool force = false}) {}

  // Turning the internet off shows the error state. The web has no DNS lookup,
  // so there use the "Fail next load" debug switch instead.
  Future<void> _requireInternet(RequestOptions options) async {
    if (kIsWeb) return;
    try {
      await InternetAddress.lookup(
        'example.com',
      ).timeout(const Duration(seconds: 3));
    } on Object catch (e) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
        error: e,
      );
    }
  }

  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
}
