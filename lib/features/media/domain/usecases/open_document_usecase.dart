import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/media/domain/repository/media_repository.dart';
import 'package:dev_hub/features/media/params/media_params.dart';
import 'package:fpdart/fpdart.dart';

class OpenDocumentUseCase implements UseCase<Unit, OpenDocumentParams> {
  final MediaRepository repository;

  OpenDocumentUseCase(this.repository);

  @override
  Future<Either<Failure, Unit>> call(OpenDocumentParams params) {
    return repository.openDocument(params);
  }
}