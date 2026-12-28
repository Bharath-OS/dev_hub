import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const kCouldNotOpenLinkMessage = 'Could not open link';

/// Parses [url], launches it externally, and shows an error snackbar on failure.
///
/// Returns `true` only when the OS reports a successful launch.
Future<bool> safeLaunchUrl(
  BuildContext context,
  String? url, {
  String errorMessage = kCouldNotOpenLinkMessage,
  LaunchMode? mode,
}) async {
  final raw = url?.trim() ?? '';
  if (raw.isEmpty) {
    if (context.mounted) {
      showAppError(context, null, message: errorMessage);
    }
    return false;
  }

  final uri = Uri.tryParse(raw);
  if (uri == null || !(uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https' || uri.scheme == 'mailto'))) {
    if (context.mounted) {
      showAppError(context, null, message: errorMessage);
    }
    return false;
  }

  return safeLaunchUri(
    context,
    uri,
    errorMessage: errorMessage,
    mode: mode,
  );
}

/// Launches a parsed [uri] with the same error snackbar contract as [safeLaunchUrl].
Future<bool> safeLaunchUri(
  BuildContext context,
  Uri uri, {
  String errorMessage = kCouldNotOpenLinkMessage,
  LaunchMode? mode,
}) async {
  final launchMode = mode ??
      (kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication);
  try {
    if (!await canLaunchUrl(uri)) {
      if (context.mounted) {
        showAppError(context, null, message: errorMessage);
      }
      return false;
    }
    final launched = await launchUrl(uri, mode: launchMode);
    if (!launched && context.mounted) {
      showAppError(context, null, message: errorMessage);
    }
    return launched;
  } catch (e) {
    if (context.mounted) {
      showAppError(context, e, message: errorMessage);
    }
    return false;
  }
}
