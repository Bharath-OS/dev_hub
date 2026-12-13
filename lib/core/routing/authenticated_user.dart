import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

UserEntity? authenticatedUser(BuildContext context) {
  final state = context.read<AuthBloc>().state;
  if (state is AuthenticatedState) return state.user;
  return null;
}