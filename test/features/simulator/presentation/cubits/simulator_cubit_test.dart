import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/core/network/api_client.dart';
import 'package:rppay_admin/features/simulator/domain/entities/preview_token_entity.dart';
import 'package:rppay_admin/features/simulator/domain/entities/simulator_apps.dart';
import 'package:rppay_admin/features/simulator/domain/repositories/preview_repository.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_cubit.dart';
import 'package:rppay_admin/features/simulator/presentation/cubits/simulator_state.dart';

/// Gera tokens `t1`, `t2`... que vencem em [ttl].
class _FakePreviewRepository implements PreviewRepository {
  _FakePreviewRepository({this.ttl = const Duration(hours: 1)});

  final Duration ttl;
  int calls = 0;
  Object? error;

  @override
  Future<PreviewTokenEntity> createToken() async {
    if (error != null) throw error!;
    calls++;
    return PreviewTokenEntity(
      token: 't$calls',
      expiresAt: DateTime.now().add(ttl),
    );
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

  SimulatorCubit build({Duration? refreshBefore, SimulatorApps apps = apps}) =>
      SimulatorCubit(
        repository: repository,
        apps: apps,
        refreshBefore: refreshBefore ?? const Duration(minutes: 5),
      );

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

    test('perto de vencer, gera outro token e recarrega sozinho', () async {
      repository = _FakePreviewRepository(
        ttl: const Duration(milliseconds: 400),
      );
      final cubit = build(refreshBefore: const Duration(milliseconds: 100));
      await cubit.start();
      expect(cubit.state.url, '$appUrl?preview=t1');

      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(repository.calls, 2);
      expect(
        cubit.state,
        const SimulatorState(version: 2, url: '$appUrl?preview=t2'),
      );
      await cubit.close();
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
