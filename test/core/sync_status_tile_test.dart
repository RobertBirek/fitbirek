import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitbirek_training/core/sync/sync_service.dart';
import 'package:fitbirek_training/core/sync/sync_status_tile.dart';

void main() {
  testWidgets('pending queue never reports ready', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SyncStatusTile(
            status: SyncStatus.idle,
            pending: 3,
            onRetry: () {},
            onLogout: () {},
          ),
        ),
      ),
    );
    expect(find.text('Synchronizacja gotowa'), findsNothing);
    expect(find.text('Oczekuje na wysłanie'), findsOneWidget);
  });
  testWidgets('held state explains local queue and safe retry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SyncStatusTile(
            status: SyncStatus.conflict,
            pending: 0,
            onRetry: () {},
            onLogout: () {},
          ),
        ),
      ),
    );
    expect(find.textContaining('Kwarantanna'), findsOneWidget);
    expect(
      find.textContaining('nie ponawia wstrzymanych operacji'),
      findsOneWidget,
    );
  });
  testWidgets('shows retained queue and offers retry and logout', (
    tester,
  ) async {
    var retried = false;
    var loggedOut = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SyncStatusTile(
            status: SyncStatus.offline,
            pending: 2,
            onRetry: () {
              retried = true;
            },
            onLogout: () {
              loggedOut = true;
            },
          ),
        ),
      ),
    );
    expect(find.textContaining('2'), findsOneWidget);
    expect(find.textContaining('Offline'), findsOneWidget);
    await tester.tap(find.byTooltip('Synchronizuj teraz'));
    await tester.tap(find.text('Wyloguj'));
    expect(retried, isTrue);
    expect(loggedOut, isTrue);
  });
}
