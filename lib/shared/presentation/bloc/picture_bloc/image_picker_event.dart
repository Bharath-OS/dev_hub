part of 'image_picker_bloc.dart';

sealed class ImagePickerEvent extends Equatable {
  const ImagePickerEvent();
}

class PickImageEvent extends ImagePickerEvent {
  final ImageSource imageSource;

  const PickImageEvent({this.imageSource = ImageSource.gallery});

  @override
  List<Object?> get props => [imageSource];
}

class ResetImagePickerEvent extends ImagePickerEvent{
  @override
  List<Object?> get props => [];
}
