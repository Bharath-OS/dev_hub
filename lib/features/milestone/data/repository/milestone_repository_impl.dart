import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/milestone/data/datasource/milestone_firestore_datasource.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/milestone/domain/repository/milestone_repository.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:fpdart/fpdart.dart';

class MilestoneRepositoryImpl implements MilestoneRepository {
  final MilestoneFirestoreDatasource remoteDatasource;

  MilestoneRepositoryImpl({required this.remoteDatasource});

  @override
  Future<Either<Failure, MilestoneModel>> createMilestone(
    CreateMilestoneParams params,
  ) async {
    try {
      final now = DateTime.now();
      final id = remoteDatasource.generateId(params.workspaceId);
      final model = MilestoneModel(
        id: id,
        workspaceId: params.workspaceId,
        title: params.title.trim(),
        description: params.description.trim(),
        dueDate: params.dueDate,
        state: 'open',
        openIssueCount: 0,
        closedIssueCount: 0,
        owner: params.owner,
        repo: params.repo,
        createdBy: params.createdBy,
        createdAt: now,
        updatedAt: now,
      );
      final saved = await remoteDatasource.createMilestone(
        workspaceId: params.workspaceId,
        milestone: model,
      );
      return right(saved);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MilestoneModel>> updateMilestone(
    UpdateMilestoneParams params,
  ) async {
    try {
      final data = <String, dynamic>{
        if (params.title != null) 'title': params.title!.trim(),
        if (params.description != null) 'description': params.description!.trim(),
        if (params.state != null) 'state': params.state,
        if (params.clearDueDate)
          'dueDate': null
        else if (params.dueDate != null)
          'dueDate': params.dueDate!.toIso8601String(),
        if ((params.actorUid ?? '').trim().isNotEmpty)
          'lastActorUid': params.actorUid!.trim(),
        if ((params.actorLogin ?? '').trim().isNotEmpty)
          'lastActorLogin': params.actorLogin!.trim(),
        if ((params.actorName ?? '').trim().isNotEmpty)
          'lastActorName': params.actorName!.trim(),
      };
      final updated = await remoteDatasource.updateMilestone(
        workspaceId: params.workspaceId,
        milestoneId: params.milestoneId,
        data: data,
      );
      return right(updated);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteMilestone(
    DeleteMilestoneParams params,
  ) async {
    try {
      await remoteDatasource.deleteMilestone(
        workspaceId: params.workspaceId,
        milestoneId: params.milestoneId,
      );
      return right(null);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MilestoneModel>> getMilestone(
    GetMilestoneParams params,
  ) async {
    try {
      final milestone = await remoteDatasource.getMilestone(
        workspaceId: params.workspaceId,
        milestoneId: params.milestoneId,
      );
      return right(milestone);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, List<MilestoneModel>>> getMilestones(
    GetMilestonesParams params,
  ) async {
    try {
      final milestones = await remoteDatasource.getMilestones(
        workspaceId: params.workspaceId,
      );
      return right(milestones);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, Stream<List<MilestoneModel>>>> watchMilestones(
    GetMilestonesParams params,
  ) async {
    try {
      final stream = remoteDatasource.watchMilestones(
        workspaceId: params.workspaceId,
      );
      return right(stream);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }

  @override
  Future<Either<Failure, MilestoneModel>> adjustMilestoneCounts(
    AdjustMilestoneCountsParams params,
  ) async {
    try {
      final updated = await remoteDatasource.adjustCounts(
        workspaceId: params.workspaceId,
        milestoneId: params.milestoneId,
        openDelta: params.openDelta,
        closedDelta: params.closedDelta,
      );
      return right(updated);
    } catch (error) {
      return left(Failure(error.toString()));
    }
  }
}
