import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/errors/failures.dart';

abstract interface class SharedRepository {
  Future<Either<Failure,XFile?>> selectProfilePicture({required ImageSource imageSource});
}