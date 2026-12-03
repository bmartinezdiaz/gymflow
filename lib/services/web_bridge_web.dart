// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:convert';
import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'web_bridge.dart';

bool get isWebPlatform => true;

Object _bridge() {
  final bridge = js_util.getProperty<Object?>(html.window, 'gymflowBridge');
  if (bridge == null) {
    throw StateError('No se encontró window.gymflowBridge en web/index.html');
  }
  return bridge;
}

Future<GoogleTokenResult> requestGoogleToken({
  required String clientId,
  required String scope,
  String promptMode = '',
}) async {
  final promise = js_util.callMethod<Object>(
    _bridge(),
    'requestGoogleToken',
    [clientId, scope, promptMode],
  );
  final raw = await js_util.promiseToFuture<String>(promise);
  final map = jsonDecode(raw) as Map<String, dynamic>;
  return GoogleTokenResult(
    accessToken: map['accessToken'] as String,
    expiresInSeconds: (map['expiresIn'] as num?)?.toInt() ?? 3500,
  );
}

Future<void> revokeGoogleToken(String accessToken) async {
  try {
    final promise = js_util.callMethod<Object>(
      _bridge(),
      'revokeGoogleToken',
      [accessToken],
    );
    await js_util.promiseToFuture<Object?>(promise);
  } catch (_) {}
}

void playRestFinishedChime() {
  try {
    js_util.callMethod<void>(_bridge(), 'playRestFinishedChime', const []);
  } catch (_) {}
}

void vibrateShort() {
  try {
    js_util.callMethod<void>(_bridge(), 'vibrateShort', const []);
  } catch (_) {}
}

void openUrl(String url) {
  try {
    js_util.callMethod<void>(_bridge(), 'openUrl', [url]);
  } catch (_) {}
}

void downloadTextFile({
  required String filename,
  required String content,
  String mimeType = 'text/plain;charset=utf-8',
}) {
  try {
    js_util.callMethod<void>(
      _bridge(),
      'downloadTextFile',
      [filename, content, mimeType],
    );
  } catch (_) {}
}
