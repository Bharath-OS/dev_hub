import 'package:dev_hub/features/chat/domain/usecases/send_media_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/send_text_message_usecase.dart';
import 'package:dev_hub/features/chat/domain/usecases/watch_messages_usecase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final watchMessagesUseCaseProvider = Provider<WatchMessagesUseCase>(
  (ref) => throw UnimplementedError(
    'watchMessagesUseCaseProvider not overridden',
  ),
);

final sendTextMessageUseCaseProvider = Provider<SendTextMessageUseCase>(
  (ref) => throw UnimplementedError(
    'sendTextMessageUseCaseProvider not overridden',
  ),
);

final sendMediaMessageUseCaseProvider = Provider<SendMediaMessageUseCase>(
  (ref) => throw UnimplementedError(
    'sendMediaMessageUseCaseProvider not overridden',
  ),
);
