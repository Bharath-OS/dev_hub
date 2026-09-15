import 'package:flutter/material.dart';

void showAppSnackBar({required String message, required BuildContext context}) {
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
