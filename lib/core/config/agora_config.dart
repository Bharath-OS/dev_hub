/// Agora RTC configuration (placeholder — set real App ID in Firebase env / build).
class AgoraConfig {
  AgoraConfig._();

  /// Public Agora App ID (safe to ship; certificate stays server-side only).
  static const String appId = String.fromEnvironment(
    'AGORA_APP_ID',
    defaultValue: '00000000000000000000000000000000',
  );

  static bool get isConfigured =>
      appId.isNotEmpty && !appId.startsWith('000000');
}