import 'package:dev_hub/core/errors/failures.dart';
import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/usecases/usecase.dart';
import '../repository/shared_repository.dart';

class SelectProfilePictureUseCase implements UseCase<XFile?, ImageSource> {
  final SharedRepository _repository;

  SelectProfilePictureUseCase(this._repository);

  @override
  Future<Either<Failure, XFile?>> call(ImageSource source) async {
    return await _repository.selectProfilePicture(imageSource: source);
  }
}
