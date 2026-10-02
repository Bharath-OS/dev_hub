import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/profile/domain/params/user_params.dart';
import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/usecases/usecase.dart';
import '../repository/user_profile_repository.dart';

/// Updates the personal details a user can change from the profile screen.
///
/// Exactly one field is expected per call: a picked [XFile] updates the profile
/// picture, while [UserProfileParams.username] updates the display name.
class UpdatePersonalInfoUsecase
    implements UseCase<UserEntity, UpdatePersonalInfoParams> {
  final UserProfileRepository _repository;

  UpdatePersonalInfoUsecase(this._repository);

  @override
  Future<Either<Failure, UserEntity>> call(
    UpdatePersonalInfoParams params,
  ) async {
    if (params.image != null) {
      return _repository.updateProfilePicture(image: params.image!);
    }
    final userName = params.username?.trim();
    if (userName == null || userName.isEmpty) {
      return left(Failure('Nothing to update'));
    }
    return _repository.editUserDetails(UserParams(userName: userName));
  }
}

class UpdatePersonalInfoParams {
  /// Optional because the signed-in user is resolved from the auth layer when
  /// the picture is saved, rather than being carried through the params.
  final UserEntity? currentUser;
  final String? username;
  final String? email;
  final XFile? image;

  UpdatePersonalInfoParams({
    this.currentUser,
    this.username,
    this.email,
    this.image,
  });
}
