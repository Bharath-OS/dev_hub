import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/milestone/data/models/milestone_model.dart';
import 'package:dev_hub/features/milestone/params/milestone_params.dart';
import 'package:fpdart/fpdart.dart';

abstract class MilestoneRepository {
  Future<Either<Failure, MilestoneModel>> createMilestone(
    CreateMilestoneParams params,
  );

  Future<Either<Failure, MilestoneModel>> updateMilestone(
    UpdateMilestoneParams params,
  );

  Future<Either<Failure, void>> deleteMilestone(DeleteMilestoneParams params);

  Future<Either<Failure, MilestoneModel>> getMilestone(
    GetMilestoneParams params,
  );

  Future<Either<Failure, List<MilestoneModel>>> getMilestones(
    GetMilestonesParams params,
  );

  Future<Either<Failure, Stream<List<MilestoneModel>>>> watchMilestones(
    GetMilestonesParams params,
  );

  Future<Either<Failure, MilestoneModel>> adjustMilestoneCounts(
    AdjustMilestoneCountsParams params,
  );
}
