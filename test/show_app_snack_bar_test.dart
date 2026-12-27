import 'package:dev_hub/core/constants/app_colors.dart';
import 'package:dev_hub/core/errors/failures.dart';
import 'package:dev_hub/core/utils/show_app_snack_bar.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('showAppError surfaces mapped failure text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppError(context, PermissionFailure()),
                child: const Text('fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('fail'));
    await tester.pump();

    expect(find.textContaining('permission'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.backgroundColor, AppColors.error);
  });

  testWidgets(
    'showAppError preserves curated AuthFailure; raw string becomes generic',
    (tester) async {
      const curated =
          'GitHub sign-in was cancelled. Tap Continue with GitHub to try again.';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return Column(
                  children: [
                    TextButton(
                      onPressed: () => showAppError(
                        context,
                        AuthFailure(curated),
                      ),
                      child: const Text('auth'),
                    ),
                    TextButton(
                      onPressed: () => showAppError(context, curated),
                      child: const Text('raw-string'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('auth'));
      await tester.pump();
      expect(find.text(curated), findsOneWidget);

      await tester.tap(find.text('raw-string'));
      await tester.pump();
      expect(find.text(curated), findsNothing);
      expect(find.textContaining('Something went wrong'), findsOneWidget);
    },
  );

  testWidgets('showAppSuccess uses success colors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppSuccess(context, 'Saved'),
                child: const Text('ok'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('ok'));
    await tester.pump();

    expect(find.text('Saved'), findsOneWidget);
    final snack = tester.widget<SnackBar>(find.byType(SnackBar));
    expect(snack.backgroundColor, AppColors.onSuccessContainer);
  });

  testWidgets('showAppError prefers explicit message over raw error', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showAppError(
                  context,
                  Exception('raw dump'),
                  message: 'Could not leave workspace',
                ),
                child: const Text('fail'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('fail'));
    await tester.pump();

    expect(find.text('Could not leave workspace'), findsOneWidget);
    expect(find.textContaining('raw dump'), findsNothing);
  });

  testWidgets(
    'showAppError prefers offline sync copy over fixed action message',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () => showAppError(
                    context,
                    OfflineSyncFailure(),
                    message: 'Could not post announcement',
                  ),
                  child: const Text('offline'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('offline'));
      await tester.pump();

      expect(find.textContaining('will sync'), findsOneWidget);
      expect(find.text('Could not post announcement'), findsNothing);
    },
  );

  testWidgets(
    'chat mute timeout/unavailable shows offline will-sync not fixed copy',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return Column(
                  children: [
                    TextButton(
                      onPressed: () => showAppError(
                        context,
                        OfflineSyncFailure(),
                        message: 'Could not update chat mute',
                      ),
                      child: const Text('mute-timeout'),
                    ),
                    TextButton(
                      onPressed: () => showAppError(
                        context,
                        FirebaseException(
                          plugin: 'cloud_firestore',
                          code: 'unavailable',
                          message: 'client is offline',
                        ),
                        message: 'Could not update chat mute',
                      ),
                      child: const Text('mute-unavailable'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('mute-timeout'));
      await tester.pump();
      expect(find.textContaining('will sync'), findsOneWidget);
      expect(find.text('Could not update chat mute'), findsNothing);

      await tester.tap(find.text('mute-unavailable'));
      await tester.pump();
      expect(find.textContaining('will sync'), findsOneWidget);
      expect(find.text('Could not update chat mute'), findsNothing);
    },
  );
}
