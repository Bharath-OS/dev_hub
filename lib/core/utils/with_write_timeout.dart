import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart';

const kDefaultWriteTimeout = Duration(seconds: 12);

/// Bounds a user-initiated write/callable so offline hangs surface as
/// [OfflineSyncFailure] instead of freezing the UI.
///
/// Prefer generating idempotent document ids *before* calling this so a
/// user retry after timeout does not create duplicate docs.
Future<T> withWriteTimeout<T>(
  Future<T> Function() action, {
  Duration timeout = kDefaultWriteTimeout,
}) async {
  try {
    return await action().timeout(timeout);
  } on TimeoutException {
    throw OfflineSyncFailure();
  }
}
