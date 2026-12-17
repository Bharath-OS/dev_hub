import 'package:material_ui/material_ui.dart';

Future<void> showCallTimeoutDialog({
  required BuildContext context,
  required String message,
  required VoidCallback onCallAgain,
  required VoidCallback onClose,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return AlertDialog(
        title: const Text('No answer'),
        content: Text(message),
        actions: [
          TextButton(onPressed: onCallAgain, child: const Text('Call again')),
          FilledButton(onPressed: onClose, child: const Text('Close')),
        ],
      );
    },
  );
}