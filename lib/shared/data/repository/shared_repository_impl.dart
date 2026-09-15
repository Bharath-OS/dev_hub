import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/shared/data/datasources/media_data_source.dart';
import 'package:dev_hub/shared/domain/repository/shared_repository.dart';
import 'package:flutter/services.dart';
import 'package:fpdart/fpdart.dart';
import 'package:image_picker/image_picker.dart';

class SharedRepositoryImpl implements SharedRepository {
  final MediaDataSource _dataSource;
  SharedRepositoryImpl({required this._dataSource});

  @override
  Future<Either<Failure, XFile?>> selectProfilePicture({
    required ImageSource imageSource,
  }) async {
    try {
      final selectedImage = await _dataSource.pickAnImage(
        imageSource: imageSource,
      );
      // if (selectedImage != null) {
      // }
        return right(selectedImage);
    } on PlatformException catch (e) {
      return left(Failure("Permission error: ${e.message}"));
    } catch (e) {
      return left(Failure("Unexpected error: $e"));
    }
  }
}
