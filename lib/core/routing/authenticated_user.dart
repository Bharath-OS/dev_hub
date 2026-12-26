import 'package:dev_hub/core/auth/auth_session_user.dart';
import 'package:dev_hub/features/auth/domain/entities/user_entity.dart';
import 'package:dev_hub/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

UserEntity? authenticatedUser(BuildContext context) {
  return userFromAuthState(context.read<AuthBloc>().state);
}
