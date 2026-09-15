import 'package:dev_hub/shared/domain/usecase/select_profile_picture_use_case.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:image_picker/image_picker.dart';

part 'image_picker_event.dart';
part 'image_picker_state.dart';

class ImagePickerBloc extends Bloc<ImagePickerEvent, ImagePickerState> {
  final SelectProfilePictureUseCase _selectPictureUseCase;

  ImagePickerBloc({required this._selectPictureUseCase})
    : super(ImagePickerInitial()) {
    on<PickImageEvent>((event, emit) async {
      emit(ImagePickerInitial());
      final result = await _selectPictureUseCase.call(event.imageSource);
      result.fold((failure) => emit(ImagePickingFailure(failure.message)), (
        pickedImage,
      ) {
        if (pickedImage != null) {
          emit(ImagePickedState(pickedImage));
          return;
        }
        emit(ImageNotPickedState());
      });
    });

    on<ResetImagePickerEvent>((event, emit){
      emit(ImagePickerInitial());
    });
  }
}
