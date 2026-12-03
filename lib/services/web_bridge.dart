import 'web_bridge_stub.dart'
    if (dart.library.html) 'web_bridge_web.dart' as impl;

class GoogleTokenResult {
  final String accessToken;
  final int expiresInSeconds;

  const GoogleTokenResult({
    required this.accessToken,
    required this.expiresInSeconds,
  });
}

class WebBridge {
  static bool get isWebPlatform => impl.isWebPlatform;

  static Future<GoogleTokenResult> requestGoogleToken({
    required String clientId,
    required String scope,
    String promptMode = '',
  }) =>
      impl.requestGoogleToken(
        clientId: clientId,
        scope: scope,
        promptMode: promptMode,
      );

  static Future<void> revokeGoogleToken(String accessToken) =>
      impl.revokeGoogleToken(accessToken);

  static void playRestFinishedChime() => impl.playRestFinishedChime();

  static void vibrateShort() => impl.vibrateShort();

  static void openUrl(String url) => impl.openUrl(url);

  static void downloadTextFile({
    required String filename,
    required String content,
    String mimeType = 'text/plain;charset=utf-8',
  }) =>
      impl.downloadTextFile(
        filename: filename,
        content: content,
        mimeType: mimeType,
      );
}
