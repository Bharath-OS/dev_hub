import 'dart:async';

import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/constants/app_text_styles.dart';
import 'package:dev_hub/features/media/presentation/utils/media_formatters.dart';
import 'package:material_ui/material_ui.dart';

/// Shown in place of the chat input row while a voice message is recorded.
class VoiceRecordingBar extends StatefulWidget {
  final DateTime startedAt;
  final VoidCallback onCancel;
  final VoidCallback onSend;

  const VoiceRecordingBar({
    super.key,
    required this.startedAt,
    required this.onCancel,
    required this.onSend,
  });

  @override
  State<VoiceRecordingBar> createState() => _VoiceRecordingBarState();
}

class _VoiceRecordingBarState extends State<VoiceRecordingBar> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(widget.startedAt);

    return Row(
      children: [
        IconButton(
          onPressed: widget.onCancel,
          tooltip: 'Cancel recording',
          icon: Icon(Icons.delete_outline_rounded, color: AppColors.errorOf(context)),
        ),
        SizedBox(width: 6),
        Icon(Icons.fiber_manual_record, color: AppColors.errorOf(context), size: 14),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Recording  ${formatDuration(elapsed)}',
            style: AppTextStyles.body.copyWith(
              color: AppColors.headingOf(context),
              fontSize: 14,
            ),
          ),
        ),
        GestureDetector(
          onTap: widget.onSend,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accentOf(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.send_rounded,
              color: AppColors.onPrimaryOf(context),
              size: 22,
            ),
          ),
        ),
      ],
    );
  }
}