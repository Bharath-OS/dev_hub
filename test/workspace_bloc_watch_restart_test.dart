import 'dart:async';

import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/features/workspace/bloc/workspace_bloc.dart';
import 'package:dev_hub/features/workspace/domain/entity/workspace_entity.dart';
import 'package:dev_hub/features/workspace/domain/repository/workspace_repo.dart';
import 'package:dev_hub/features/workspace/domain/usecases/workspace_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockWorkspaceRepository extends Mock implements WorkspaceRepository {}

WorkspaceEntity _workspace() => WorkspaceEntity(
  id: 'ws-1',
  name: 'Acme',
  orgId: '1',
  githubOrgLogin: 'acme',
  repositoryName: 'acme/app',
  adminId: '42',
);

void main() {
  test(
    'a later workspace watch is not stuck behind a stalled first listen',
    () async {
      final repository = _MockWorkspaceRepository();
      final stalled = StreamController<List<WorkspaceEntity>>();
      addTearDown(stalled.close);

      var calls = 0;
      when(() => repository.getWorkspaces(any())).thenAnswer((_) {
        calls += 1;
        if (calls == 1) return stalled.stream;
        return Stream<List<WorkspaceEntity>>.value([_workspace()]);
      });

      final bloc = WorkspaceBloc(
        getWorkspaceUseCase: GetWorkspaceUseCase(repository),
      );
      addTearDown(bloc.close);

      bloc.add(const WatchWorkspacesEvent('42'));
      await Future<void>.delayed(Duration.zero);
      expect(bloc.state, isA<WorkspaceLoadingState>());

      final loaded = bloc.stream.firstWhere((state) => state is WorkspaceLoaded);
      bloc.add(const WatchWorkspacesEvent('42'));

      final state = await loaded.timeout(const Duration(seconds: 2));
      expect(state, isA<WorkspaceLoaded>());
      expect((state as WorkspaceLoaded).workspaces.single.id, 'ws-1');
    },
  );

  test('workspace watch still surfaces a repository failure', () async {
    final repository = _MockWorkspaceRepository();
    when(
      () => repository.getWorkspaces(any()),
    ).thenThrow(Failure('permission-denied'));

    final bloc = WorkspaceBloc(
      getWorkspaceUseCase: GetWorkspaceUseCase(repository),
    );
    addTearDown(bloc.close);

    final failed = bloc.stream.firstWhere((state) => state is WorkspaceFailure);
    bloc.add(const WatchWorkspacesEvent('42'));
    final state = await failed.timeout(const Duration(seconds: 2));
    expect(state, isA<WorkspaceFailure>());
  });
}
