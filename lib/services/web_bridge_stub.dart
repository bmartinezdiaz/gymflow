import 'web_bridge.dart';

bool get isWebPlatform => false;

Future<GoogleTokenResult> requestGoogleToken({
  required String clientId,
  required String scope,
  String promptMode = '',
}) async {
  throw UnsupportedError(
    'Google OAuth web requiere ejecutarse en navegador (PWA). Para compilación nativa Android/iOS se conecta con google_sign_in.',
  );
}

Future<void> revokeGoogleToken(String accessToken) async {}

void playRestFinishedChime() {}

void vibrateShort() {}

void openUrl(String url) {}

void downloadTextFile({
  required String filename,
  required String content,
  String mimeType = 'text/plain;charset=utf-8',
}) {}
