import 'package:dev_hub/features/workspace/bloc/repository_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('repository failure state keeps the plain message', () {
    const state = RepositoriesFailure(
      'Install the Dev Hub GitHub App on this organization, then refresh the repository list.',
    );
    expect(state.error, contains('GitHub App'));
  });
}
