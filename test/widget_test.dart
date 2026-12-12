import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:klay_club/app.dart';
import 'package:klay_club/data/mock/mock_data.dart';
import 'package:klay_club/data/models/branch.dart';
import 'package:klay_club/data/repositories/gym_repositories.dart';

class _StaticBranchRepository implements BranchRepository {
  @override
  Stream<List<Branch>> watchBranches(String brandId) async* {
    yield mockBranches;
  }
}

void main() {
  testWidgets('el onboarding renderiza la primera slide', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(const ProviderScope(child: MembersApp()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('ENTRENA\nSIN LÍMITES'), findsOneWidget);
    expect(find.text('Saltar'), findsOneWidget);
    expect(find.text('CONTINUAR'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('el botón de Check-in de una sede abre el Pase de Acceso',
      (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_done': true,
      'favorite_branches': <String>['select'],
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          branchRepositoryProvider.overrideWithValue(_StaticBranchRepository()),
        ],
        child: const MembersApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Inicio'), findsOneWidget);

    await tester.ensureVisible(find.text('CHECK-IN · SELECT'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('CHECK-IN · SELECT'));
    await tester.pumpAndSettle();

    expect(find.text('Pase de Acceso'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('el tab Perfil muestra el perfil del socio', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'onboarding_done': true,
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          branchRepositoryProvider.overrideWithValue(_StaticBranchRepository()),
        ],
        child: const MembersApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Perfil'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Mi membresía'), findsOneWidget);
    expect(find.text('SOCIO Nº CF-00421'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });
}
