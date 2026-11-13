import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/usecases/usecase.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/milestone/domain/repository/milestone_repository.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:fpdart/fpdart.dart';

class CreateMilestoneUseCase
    implements UseCase<MilestoneModel, CreateMilestoneParams> {
  final MilestoneRepository repository;

  CreateMilestoneUseCase(this.repository);

  @override
  Future<Either<Failure, MilestoneModel>> call(CreateMilestoneParams params) {
    return repository.createMilestone(params);
  }
}

class UpdateMilestoneUseCase
    implements UseCase<MilestoneModel, UpdateMilestoneParams> {
  final MilestoneRepository repository;

  UpdateMilestoneUseCase(this.repository);

  @override
  Future<Either<Failure, MilestoneModel>> call(UpdateMilestoneParams params) {
    return repository.updateMilestone(params);
  }
}

class DeleteMilestoneUseCase implements UseCase<void, DeleteMilestoneParams> {
  final MilestoneRepository repository;

  DeleteMilestoneUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(DeleteMilestoneParams params) {
    return repository.deleteMilestone(params);
  }
}

class GetMilestoneUseCase
    implements UseCase<MilestoneModel, GetMilestoneParams> {
  final MilestoneRepository repository;

  GetMilestoneUseCase(this.repository);

  @override
  Future<Either<Failure, MilestoneModel>> call(GetMilestoneParams params) {
    return repository.getMilestone(params);
  }
}

class GetMilestonesUseCase
    implements UseCase<List<MilestoneModel>, GetMilestonesParams> {
  final MilestoneRepository repository;

  GetMilestonesUseCase(this.repository);

  @override
  Future<Either<Failure, List<MilestoneModel>>> call(
    GetMilestonesParams params,
  ) {
    return repository.getMilestones(params);
  }
}

class WatchMilestonesUseCase
    implements UseCase<Stream<List<MilestoneModel>>, GetMilestonesParams> {
  final MilestoneRepository repository;

  WatchMilestonesUseCase(this.repository);

  @override
  Future<Either<Failure, Stream<List<MilestoneModel>>>> call(
    GetMilestonesParams params,
  ) {
    return repository.watchMilestones(params);
  }
}

class AdjustMilestoneCountsUseCase
    implements UseCase<MilestoneModel, AdjustMilestoneCountsParams> {
  final MilestoneRepository repository;

  AdjustMilestoneCountsUseCase(this.repository);

  @override
  Future<Either<Failure, MilestoneModel>> call(
    AdjustMilestoneCountsParams params,
  ) {
    return repository.adjustMilestoneCounts(params);
  }
}

/// Params for checking GitHub repo collaborator permission.
class GetRepoPermissionParams {
  final String orgNameWithRepoName;
  final String username;

  const GetRepoPermissionParams({
    required this.orgNameWithRepoName,
    required this.username,
  });
}

class GetRepoPermissionUseCase
    implements UseCase<String, GetRepoPermissionParams> {
  final Future<String> Function({
    required String orgNameWithRepoName,
    required String username,
  }) _getPermission;

  GetRepoPermissionUseCase(this._getPermission);

  @override
  Future<Either<Failure, String>> call(GetRepoPermissionParams params) async {
    try {
      final permission = await _getPermission(
        orgNameWithRepoName: params.orgNameWithRepoName,
        username: params.username,
      );
      return right(permission);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
