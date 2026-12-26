import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/core/network/api_client.dart';
import 'package:rppay_admin/features/simulator/domain/entities/preview_token_entity.dart';
import 'package:rppay_admin/features/simulator/domain/entities/simulator_apps.dart';
import 'package:rppay_admin/features/simulator/domain/repositories/preview_repository.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_cubit.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_state.dart';

/// Gera tokens `t1`, `t2`... que vencem em [ttl], pelo relógio [now].
class _FakePreviewRepository implements PreviewRepository {
  _FakePreviewRepository({
    this.ttl = const Duration(hours: 1),
    this.now = DateTime.now,
  });

  final Duration ttl;
  final DateTime Function() now;
  int calls = 0;
  Object? error;

  @override
  Future<PreviewTokenEntity> createToken() async {
    if (error != null) throw error!;
    calls++;
    return PreviewTokenEntity(token: 't$calls', expiresAt: now().add(ttl));
  }
}

void main() {
  const appUrl = 'https://app.example.com';
  const devUrl = 'https://dev.app.example.com';
  const apps = SimulatorApps(
    home: AppEnvironment.production,
    productionUrl: appUrl,
    developmentUrl: devUrl,
  );
  late _FakePreviewRepository repository;

  setUp(() => repository = _FakePreviewRepository());

  SimulatorCubit build({SimulatorApps apps = apps}) =>
      SimulatorCubit(repository: repository, apps: apps);

  group('SimulatorCubit', () {
    test('começa no rascunho, carregando', () {
      expect(build().state, const SimulatorState());
      expect(build().state.loading, isTrue);
    });

    blocTest<SimulatorCubit, SimulatorState>(
      'start no rascunho gera um token e carrega a url com ?preview',
      build: build,
      act: (cubit) => cubit.start(),
      expect: () => const [
        SimulatorState(),
        SimulatorState(version: 1, url: '$appUrl?preview=t1'),
      ],
    );

    blocTest<SimulatorCubit, SimulatorState>(
      'reload reaproveita o token ainda válido e avança a versão',
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.reload();
      },
      skip: 2,
      expect: () => const [
        SimulatorState(version: 1),
        SimulatorState(version: 2, url: '$appUrl?preview=t1'),
      ],
      verify: (_) => expect(repository.calls, 1),
    );

    blocTest<SimulatorCubit, SimulatorState>(
      'Publicado carrega a url sem token; voltar ao rascunho usa o token',
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.setMode(SimulatorMode.published);
        await cubit.setMode(SimulatorMode.draft);
      },
      skip: 2,
      expect: () => const [
        SimulatorState(mode: SimulatorMode.published, version: 2, url: appUrl),
        SimulatorState(version: 2),
        SimulatorState(version: 3, url: '$appUrl?preview=t1'),
      ],
    );

    test('mantém a query que a url do app já tiver', () {
      final cubit = SimulatorCubit(
        repository: repository,
        apps: const SimulatorApps(
          home: AppEnvironment.production,
          productionUrl: 'https://app.example.com/?a=1',
        ),
      );
      expect(
        cubit.previewUrl(
          PreviewTokenEntity(token: 'x', expiresAt: DateTime(2100)),
        ),
        'https://app.example.com/?a=1&preview=x',
      );
    });

    blocTest<SimulatorCubit, SimulatorState>(
      'erro ao gerar o token mostra a mensagem',
      build: build,
      setUp: () => repository.error = const ApiException('Sem conexão'),
      act: (cubit) => cubit.start(),
      expect: () => const [
        SimulatorState(),
        SimulatorState(error: 'Não foi possível abrir o rascunho: Sem conexão'),
      ],
    );

    group('token vencendo', () {
      /// Roda [body] com o tempo falso: o cubit e o repositório leem o
      /// relógio de [async], e [FakeAsync.elapse] dispara os timers.
      void withClock(
        void Function(FakeAsync async, SimulatorCubit cubit) body,
      ) {
        fakeAsync((async) {
          final clock = async.getClock(DateTime(2026, 12, 26, 10));
          repository = _FakePreviewRepository(now: clock.now);
          final cubit = SimulatorCubit(
            repository: repository,
            apps: apps,
            now: clock.now,
          );
          cubit.start();
          async.flushMicrotasks();
          body(async, cubit);
          cubit.close();
          async.flushMicrotasks();
        });
      }

      test('o tempo passar não gera token nem recarrega o app', () {
        withClock((async, cubit) {
          final states = <SimulatorState>[];
          final sub = cubit.stream.listen(states.add);

          // Até um pouco antes de vencer: nada muda.
          async.elapse(const Duration(minutes: 59));
          expect(states, isEmpty);

          // Venceu: só marca como expirado, na mesma versão e url.
          async.elapse(const Duration(minutes: 2));
          // E depois disso, nada mais acontece.
          async.elapse(const Duration(hours: 3));
          expect(states, const [
            SimulatorState(
              version: 1,
              url: '$appUrl?preview=t1',
              expired: true,
            ),
          ]);
          expect(repository.calls, 1);
          sub.cancel();
        });
      });

      test('recarregar depois de vencer gera outro token e tira o aviso', () {
        withClock((async, cubit) {
          async.elapse(const Duration(hours: 1, minutes: 1));
          expect(cubit.state.expired, isTrue);

          cubit.reload();
          async.flushMicrotasks();

          expect(repository.calls, 2);
          expect(
            cubit.state,
            const SimulatorState(version: 2, url: '$appUrl?preview=t2'),
          );

          // O token novo também só vence, sem recarregar.
          async.elapse(const Duration(hours: 1, minutes: 1));
          expect(
            cubit.state,
            const SimulatorState(
              version: 2,
              url: '$appUrl?preview=t2',
              expired: true,
            ),
          );
          expect(repository.calls, 2);
        });
      });

      test('perto de vencer, recarregar já gera um token novo', () {
        withClock((async, cubit) {
          async.elapse(const Duration(minutes: 57));
          cubit.reload();
          async.flushMicrotasks();
          expect(repository.calls, 2);
          expect(cubit.state.url, '$appUrl?preview=t2');
          expect(cubit.state.expired, isFalse);
        });
      });

      test('vencer no Publicado não muda nada; o rascunho volta com outro '
          'token', () {
        withClock((async, cubit) {
          cubit.setMode(SimulatorMode.published);
          async.flushMicrotasks();
          final published = cubit.state;

          async.elapse(const Duration(hours: 2));
          expect(cubit.state, published);
          expect(repository.calls, 1);

          cubit.setMode(SimulatorMode.draft);
          async.flushMicrotasks();
          expect(repository.calls, 2);
          expect(
            cubit.state,
            const SimulatorState(version: 3, url: '$appUrl?preview=t2'),
          );
        });
      });

      test('com o relógio adiantado, não marca como expirado na hora', () {
        fakeAsync((async) {
          final clock = async.getClock(DateTime(2026, 12, 26, 10));
          // O token "já venceu" pelo relógio local.
          repository = _FakePreviewRepository(
            ttl: const Duration(minutes: -10),
            now: clock.now,
          );
          final cubit = SimulatorCubit(
            repository: repository,
            apps: apps,
            now: clock.now,
          );
          cubit.start();
          async.flushMicrotasks();
          async.elapse(const Duration(minutes: 4));
          expect(cubit.state.expired, isFalse);
          async.elapse(const Duration(minutes: 2));
          expect(cubit.state.expired, isTrue);
          expect(repository.calls, 1);
          cubit.close();
          async.flushMicrotasks();
        });
      });
    });

    blocTest<SimulatorCubit, SimulatorState>(
      'o app do outro ambiente abre no publicado, sem token',
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.setEnv(AppEnvironment.development);
      },
      skip: 2,
      expect: () => const [
        SimulatorState(
          env: AppEnvironment.development,
          mode: SimulatorMode.published,
          version: 2,
          url: devUrl,
        ),
      ],
      verify: (cubit) {
        expect(cubit.draftAvailable, isFalse);
        expect(repository.calls, 1);
      },
    );

    blocTest<SimulatorCubit, SimulatorState>(
      'no outro ambiente, pedir o rascunho não faz nada',
      build: build,
      act: (cubit) async {
        await cubit.setEnv(AppEnvironment.development);
        await cubit.setMode(SimulatorMode.draft);
      },
      expect: () => const [
        SimulatorState(
          env: AppEnvironment.development,
          mode: SimulatorMode.published,
          version: 1,
          url: devUrl,
        ),
      ],
      verify: (_) => expect(repository.calls, 0),
    );

    blocTest<SimulatorCubit, SimulatorState>(
      'voltar ao app deste ambiente retoma o rascunho',
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.setEnv(AppEnvironment.development);
        await cubit.setEnv(AppEnvironment.production);
      },
      skip: 3,
      expect: () => const [
        SimulatorState(version: 2),
        SimulatorState(version: 3, url: '$appUrl?preview=t1'),
      ],
    );

    blocTest<SimulatorCubit, SimulatorState>(
      'voltar ao app deste ambiente mantém o publicado, se era o escolhido',
      build: build,
      act: (cubit) async {
        await cubit.start();
        await cubit.setMode(SimulatorMode.published);
        await cubit.setEnv(AppEnvironment.development);
        await cubit.setEnv(AppEnvironment.production);
      },
      skip: 4,
      expect: () => const [
        SimulatorState(mode: SimulatorMode.published, version: 4, url: appUrl),
      ],
    );

    blocTest<SimulatorCubit, SimulatorState>(
      'no admin de dev, começa no rascunho do app de dev e o de produção '
      'fica só no publicado',
      build: () => build(
        apps: const SimulatorApps(
          home: AppEnvironment.development,
          productionUrl: appUrl,
          developmentUrl: devUrl,
        ),
      ),
      act: (cubit) async {
        await cubit.start();
        await cubit.setEnv(AppEnvironment.production);
      },
      expect: () => const [
        SimulatorState(env: AppEnvironment.development),
        SimulatorState(
          env: AppEnvironment.development,
          version: 1,
          url: '$devUrl?preview=t1',
        ),
        SimulatorState(mode: SimulatorMode.published, version: 2, url: appUrl),
      ],
    );
  });

  group('SimulatorApps.resolve', () {
    const prod = SimulatorApps.productionDefault;
    const dev = SimulatorApps.developmentDefault;

    test('sem nada definido, é produção com os endereços padrão', () {
      final apps = SimulatorApps.resolve();
      expect(apps.home, AppEnvironment.production);
      expect(apps.productionUrl, prod);
      expect(apps.developmentUrl, dev);
    });

    test('APP_URL igual ao app de dev (deploy antigo) indica dev', () {
      final apps = SimulatorApps.resolve(appUrl: dev);
      expect(apps.home, AppEnvironment.development);
      expect(apps.urlOf(AppEnvironment.development), dev);
      expect(apps.urlOf(AppEnvironment.production), prod);
    });

    test('APP_ENV manda, e APP_URL troca o app deste ambiente', () {
      final apps = SimulatorApps.resolve(
        appEnv: 'development',
        appUrl: 'http://localhost:8082',
      );
      expect(apps.home, AppEnvironment.development);
      expect(apps.developmentUrl, 'http://localhost:8082');
      expect(apps.productionUrl, prod);
      expect(apps.draftAvailable(AppEnvironment.development), isTrue);
      expect(apps.draftAvailable(AppEnvironment.production), isFalse);
    });

    test('APP_URL_PROD e APP_URL_DEV trocam os dois apps', () {
      final apps = SimulatorApps.resolve(
        prodUrl: 'https://p.example.com',
        devUrl: 'https://d.example.com',
      );
      expect(apps.home, AppEnvironment.production);
      expect(apps.productionUrl, 'https://p.example.com');
      expect(apps.developmentUrl, 'https://d.example.com');
    });
  });
}
