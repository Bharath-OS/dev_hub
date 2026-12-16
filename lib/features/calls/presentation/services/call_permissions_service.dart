import 'package:dev_hub/features/calls/domain/call_types.dart';
import 'package:permission_handler/permission_handler.dart';

class CallPermissionResult {
  final bool granted;
  final bool permanentlyDenied;

  const CallPermissionResult({
    required this.granted,
    this.permanentlyDenied = false,
  });
}

class CallPermissionsService {
  Future<CallPermissionResult> ensureForCall(CallMediaType mediaType) async {
    final mic = await _request(Permission.microphone);
    if (!mic.granted) return mic;

    if (mediaType == CallMediaType.video) {
      final camera = await _request(Permission.camera);
      if (!camera.granted) return camera;
    }
    return const CallPermissionResult(granted: true);
  }

  Future<CallPermissionResult> _request(Permission permission) async {
    var status = await permission.status;
    if (status.isGranted) {
      return const CallPermissionResult(granted: true);
    }
    status = await permission.request();
    return CallPermissionResult(
      granted: status.isGranted,
      permanentlyDenied: status.isPermanentlyDenied,
    );
  }
}