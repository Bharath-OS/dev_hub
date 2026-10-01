import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Collapses bursts of events into a single dispatch after [duration] of quiet.
///
/// Use it as a bloc `EventTransformer` so a text field that triggers an API call
/// on every keystroke only issues one request per pause in typing:
///
/// ```dart
/// on<SearchInviteCandidates>(
///   (event, emit) async { ... },
///   transformer: debounce(const Duration(milliseconds: 400)),
/// );
/// ```
///
/// [bypass] lets events that never reach the network (such as clearing an empty
/// search) pass straight through, so they still feel instant.
EventTransformer<E> debounce<E>(
  Duration duration, {
  bool Function(E event)? bypass,
}) {
  return (events, mapper) {
    final controller = StreamController<E>();
    Timer? timer;

    void dispatch(E event) {
      timer?.cancel();
      if (bypass?.call(event) ?? false) {
        controller.addStream(mapper(event));
      } else {
        timer = Timer(duration, () => controller.addStream(mapper(event)));
      }
    }

    controller.onListen = () {
      events.listen(
        dispatch,
        onError: controller.addError,
        onDone: () {
          timer?.cancel();
          controller.close();
        },
      );
    };
    controller.onCancel = () => timer?.cancel();

    return controller.stream;
  };
}
