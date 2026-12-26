import 'dart:convert';
import 'dart:math';

abstract final class StakeholderInviteToken {
  StakeholderInviteToken._();

  static final Random _random = Random.secure();

  /// 32+ character URL-safe token for invite links.
  static String generate() {
    final bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    return base64Url.encode(bytes).replaceAll('=', '');
  }
}
