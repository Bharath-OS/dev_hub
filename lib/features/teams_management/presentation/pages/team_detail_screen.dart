import 'package:dev_hub/features/teams_management/domain/entity/team_entity.dart';
import 'package:dev_hub/features/teams_management/presentation/pages/team_chat_screen.dart';
import 'package:flutter/material.dart';

class TeamDetailScreen extends StatelessWidget {
  final TeamEntity team;

  const TeamDetailScreen({super.key, required this.team});

  @override
  Widget build(BuildContext context) {
    return TeamChatScreen(team: team);
  }
}