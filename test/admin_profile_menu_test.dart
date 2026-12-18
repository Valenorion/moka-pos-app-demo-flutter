import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/admin/widgets/admin_components.dart';
import 'package:uts_a112415676/pages/auth_page.dart';
import 'package:uts_a112415676/models/user_model.dart';

void main() {
  testWidgets('profile logout clears the session and opens AuthPage', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'isLoggedIn': true,
      'userDbId': 5,
      'userId': 'admin',
      'userHakAkses': 1,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 68,
            child: AdminTopHeader(
              session: const UserModel(
                id: 5,
                userId: 'admin',
                name: 'Admin MOKA',
                email: 'admin@example.com',
                hakAkses: 1,
                authProvider: 'local',
              ),
              onRefresh: () async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Profil admin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari Admin?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Logout'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('isLoggedIn'), isFalse);
    expect(find.byType(AuthPage), findsOneWidget);
  });
}
