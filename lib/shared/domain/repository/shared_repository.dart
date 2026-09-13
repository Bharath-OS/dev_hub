import 'package:fpdart/fpdart.dart';
import '../../../core/errors/failures.dart';

abstract interface class SharedRepository {
  Future<Either<Failure,String?>> selectProfilePicture();

  Future<Either<Failure, void>> removeProfilePicture();
}