import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/features/simulator/domain/entities/preview_token_entity.dart';
import 'package:rppay_admin/features/simulator/domain/repositories/preview_repository.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_cubit.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_state.dart';
import 'package:rppay_admin/features/simulator/presentation/views/simulator_view.dart';

/// Relógio que o teste avança junto com o tempo falso do [WidgetTester].
DateTime _now = DateTime(2026, 12, 26, 10);

/// Gera tokens `t1`, `t2`... que vencem em 1 hora.
class _FakePreviewRepository implements PreviewRepository {
  int calls = 0;

  @override
  Future<PreviewTokenEntity> createToken() async {
    calls++;
    return PreviewTokenEntity(
      token: 't$calls',
      expiresAt: _now.add(const Duration(hours: 1)),
    );
  }
}

void main() {
  const appUrl = 'https://app.example.com';
  late _FakePreviewRepository repository;

  Future<void> pumpSimulator(WidgetTester tester) async {
    _now = DateTime(2026, 12, 26, 10);
    repository = _FakePreviewRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider(
            create: (_) => SimulatorCubit(
              repository: repository,
              appUrl: appUrl,
              now: () => _now,
            )..start(),
            child: const SimulatorView(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Avança o relógio e o tempo falso dos timers.
  Future<void> elapse(WidgetTester tester, Duration duration) async {
    _now = _now.add(duration);
    await tester.pump(duration);
    await tester.pumpAndSettle();
  }

  testWidgets('só alterna Rascunho | Publicado, sempre no app deste '
      'ambiente', (tester) async {
    await pumpSimulator(tester);
    expect(find.text('Rascunho'), findsOneWidget);
    expect(find.text('Publicado'), findsOneWidget);
    // Sem o seletor Produção | Dev: o app de dev tem o seu próprio.
    expect(find.text('Produção'), findsNothing);
    expect(find.text('Dev'), findsNothing);
    expect(find.byType(SegmentedButton<SimulatorMode>), findsOneWidget);
    // E nenhum outro seletor além dele.
    expect(
      find.byWidgetPredicate((widget) => widget is SegmentedButton),
      findsOneWidget,
    );

    await tester.tap(find.text('Publicado'));
    await tester.pumpAndSettle();
    expect(find.text(appUrl), findsOneWidget);
    await tester.tap(find.text('Rascunho'));
    await tester.pumpAndSettle();
    expect(find.text('$appUrl?preview=t1'), findsOneWidget);
  });

  testWidgets('o tempo passar não recarrega; vencido, mostra o aviso', (
    tester,
  ) async {
    await pumpSimulator(tester);
    expect(find.text('$appUrl?preview=t1'), findsOneWidget);
    expect(find.byKey(SimulatorView.expiredNoticeKey), findsNothing);

    await elapse(tester, const Duration(minutes: 59));
    expect(find.text('$appUrl?preview=t1'), findsOneWidget);
    expect(find.byKey(SimulatorView.expiredNoticeKey), findsNothing);

    await elapse(tester, const Duration(minutes: 2));
    expect(find.text(SimulatorView.expiredMessage), findsOneWidget);
    // O app continua o mesmo: nada de token novo nem recarga.
    expect(find.text('$appUrl?preview=t1'), findsOneWidget);
    expect(repository.calls, 1);

    await elapse(tester, const Duration(hours: 2));
    expect(find.text('$appUrl?preview=t1'), findsOneWidget);
    expect(repository.calls, 1);
  });

  testWidgets('o botão do aviso recarrega com um token novo', (tester) async {
    await pumpSimulator(tester);
    await elapse(tester, const Duration(hours: 1, minutes: 1));

    await tester.tap(
      find.descendant(
        of: find.byKey(SimulatorView.expiredNoticeKey),
        matching: find.text('Recarregar'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(SimulatorView.expiredNoticeKey), findsNothing);
    expect(find.text('$appUrl?preview=t2'), findsOneWidget);
    expect(repository.calls, 2);
  });

  testWidgets('a seta de recarregar também tira o aviso', (tester) async {
    await pumpSimulator(tester);
    await elapse(tester, const Duration(hours: 1, minutes: 1));
    expect(find.byKey(SimulatorView.expiredNoticeKey), findsOneWidget);

    await tester.tap(find.byTooltip('Recarregar'));
    await tester.pumpAndSettle();

    expect(find.byKey(SimulatorView.expiredNoticeKey), findsNothing);
    expect(find.text('$appUrl?preview=t2'), findsOneWidget);
  });

  testWidgets('no Publicado, o token vencer não mostra aviso', (tester) async {
    await pumpSimulator(tester);
    await tester.tap(find.text('Publicado'));
    await tester.pumpAndSettle();

    await elapse(tester, const Duration(hours: 2));
    expect(find.byKey(SimulatorView.expiredNoticeKey), findsNothing);
    expect(find.text(appUrl), findsOneWidget);
    expect(repository.calls, 1);
  });
}
