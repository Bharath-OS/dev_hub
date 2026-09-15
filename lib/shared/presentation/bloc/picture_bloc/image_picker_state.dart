part of 'image_picker_bloc.dart';

sealed class ImagePickerState extends Equatable {
  const ImagePickerState();
}

final class ImagePickerInitial extends ImagePickerState {
  @override
  List<Object> get props => [];
}

final class ImagePickedState extends ImagePickerState {
  final XFile pickedImage;
  const ImagePickedState(this.pickedImage);

  @override
  List<Object?> get props => [pickedImage];
}

final class ImagePickingFailure extends ImagePickerState{
  final String message;
  const ImagePickingFailure(this.message);

  @override
  List<Object?> get props => [message];
}

final class ImageNotPickedState extends ImagePickerState{
  @override
  List<Object?> get props => [];
}
