abstract final class AppConfig {
  static const geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static bool get hasGoogleClientId => googleWebClientId.isNotEmpty;
}
