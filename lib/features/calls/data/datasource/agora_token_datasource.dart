import 'package:cloud_functions/cloud_functions.dart';

class AgoraTokenResult {
  final String token;
  final String appId;
  final int uid;

  const AgoraTokenResult({
    required this.token,
    required this.appId,
    required this.uid,
  });
}

abstract interface class AgoraTokenDatasource {
  /// When true, [InCallScreen] refuses to join unless [AgoraConfig.isConfigured].
  bool get requiresConfiguredAppId => true;

  Future<AgoraTokenResult> fetchRtcToken({
    required String channelName,
    required int uid,
  });
}

class AgoraTokenDatasourceImpl implements AgoraTokenDatasource {
  final FirebaseFunctions _functions;

  AgoraTokenDatasourceImpl({FirebaseFunctions? functions})
      : _functions = functions ?? FirebaseFunctions.instance;

  @override
  bool get requiresConfiguredAppId => true;

  @override
  Future<AgoraTokenResult> fetchRtcToken({
    required String channelName,
    required int uid,
  }) async {
    final callable = _functions.httpsCallable('agora_rtc_token');
    final result = await callable.call<Map<String, dynamic>>({
      'channelName': channelName,
      'uid': uid,
    });
    final data = result.data;
    return AgoraTokenResult(
      token: (data['token'] ?? '').toString(),
      appId: (data['appId'] ?? '').toString(),
      uid: (data['uid'] as num?)?.toInt() ?? uid,
    );
  }
}

class AgoraTokenUnavailableException implements Exception {
  final String message;
  AgoraTokenUnavailableException(this.message);

  @override
  String toString() => message;
}