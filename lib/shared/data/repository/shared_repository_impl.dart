import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/shared/data/datasources/media_data_source.dart';
import 'package:dev_hub/shared/domain/repository/shared_repository.dart';
import 'package:flutter/foundation.dart';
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
      return right(selectedImage);
    } on PlatformException catch (e) {
      debugPrint(
        'Unmapped profile picture permission error (hidden from user): $e',
      );
      return left(PermissionFailure());
    } catch (e) {
      debugPrint('Unmapped profile picture error (hidden from user): $e');
      return left(Failure('Could not pick that image. Please try again.'));
    }
  }
}
