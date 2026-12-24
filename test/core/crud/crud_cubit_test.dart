import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/core/crud/crud_cubit.dart';
import 'package:rppay_admin/core/crud/crud_repository.dart';
import 'package:rppay_admin/core/crud/crud_state.dart';
import 'package:rppay_admin/core/network/api_client.dart';

class _Item extends CrudEntity {
  @override
  final int? id;
  final String name;
  @override
  final bool active;

  const _Item(this.id, this.name, {this.active = true});

  @override
  bool operator ==(Object other) =>
      other is _Item &&
      other.id == id &&
      other.name == name &&
      other.active == active;

  @override
  int get hashCode => Object.hash(id, name, active);

  @override
  String toString() => '_Item($id, $name, $active)';
}

/// Repositório em memória; [error] faz todas as escritas falharem.
class _FakeRepository implements CrudRepository<_Item> {
  _FakeRepository(this.items);

  List<_Item> items;
  Object? error;
  int _nextId = 100;

  void _maybeFail() {
    if (error != null) throw error!;
  }

  @override
  Future<List<_Item>> list() async => items;

  @override
  Future<_Item> create(_Item item) async {
    _maybeFail();
    final saved = _Item(_nextId++, item.name, active: item.active);
    items = [...items, saved];
    return saved;
  }

  @override
  Future<_Item> update(_Item item) async {
    _maybeFail();
    return item;
  }

  @override
  Future<void> delete(int id) async => _maybeFail();

  @override
  Future<List<_Item>> reorder(List<int> ids) async {
    _maybeFail();
    return [for (final id in ids) items.firstWhere((i) => i.id == id)];
  }
}

void main() {
  const a = _Item(1, 'A');
  const b = _Item(2, 'B');
  const c = _Item(3, 'C');

  late _FakeRepository repository;

  late int changes;

  CrudCubit<_Item> build() => CrudCubit<_Item>(
    repository: repository,
    withActive: (item, active) => _Item(item.id, item.name, active: active),
    onChanged: () => changes++,
  );

  setUp(() {
    repository = _FakeRepository([a, b, c]);
    changes = 0;
  });

  group('CrudCubit', () {
    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'load emite loading e a lista',
      build: build,
      act: (cubit) => cubit.load(),
      expect: () => [
        const CrudLoadingState<_Item>(),
        const CrudSuccessState<_Item>([a, b, c]),
      ],
    );

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'save sem id cria no fim; com id substitui no lugar',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b, c]),
      act: (cubit) async {
        expect(await cubit.save(const _Item(null, 'D')), isNull);
        expect(await cubit.save(const _Item(2, 'B2')), isNull);
      },
      expect: () => [
        const CrudSuccessState<_Item>([a, b, c, _Item(100, 'D')]),
        const CrudSuccessState<_Item>([a, _Item(2, 'B2'), c, _Item(100, 'D')]),
      ],
    );

    test('save devolve o erro da API sem mudar o estado', () async {
      repository.error = const ApiException(
        'Dados inválidos',
        fields: {'label': 'Obrigatório'},
      );
      final cubit = build()..emit(const CrudSuccessState<_Item>([a]));

      final error = await cubit.save(const _Item(null, ''));

      expect(error?.fields, {'label': 'Obrigatório'});
      expect(cubit.state, const CrudSuccessState<_Item>([a]));
    });

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'setActive e delete atualizam a lista',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b, c]),
      act: (cubit) async {
        await cubit.setActive(b, false);
        await cubit.delete(a);
      },
      expect: () => [
        const CrudSuccessState<_Item>([a, _Item(2, 'B', active: false), c]),
        const CrudSuccessState<_Item>([_Item(2, 'B', active: false), c]),
      ],
    );

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'move mostra a nova ordem e grava na API',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b, c]),
      act: (cubit) => cubit.move(0, 2),
      expect: () => [
        const CrudSuccessState<_Item>([b, c, a]),
      ],
    );

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'move volta à ordem anterior e mostra o erro se a API falhar',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b, c]),
      setUp: () => repository.error = const ApiException('offline'),
      act: (cubit) => cubit.move(0, 2),
      expect: () => [
        const CrudSuccessState<_Item>([b, c, a]),
        const CrudSuccessState<_Item>(
          [a, b, c],
          error: 'Não foi possível reordenar: offline',
          errorId: 1,
        ),
      ],
    );

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'erro ao excluir mantém a lista e mostra o erro',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b]),
      setUp: () => repository.error = const ApiException('Item não encontrado'),
      act: (cubit) => cubit.delete(a),
      expect: () => [
        const CrudSuccessState<_Item>(
          [a, b],
          error: 'Item não encontrado',
          errorId: 1,
        ),
      ],
    );

    test('onChanged roda só quando a API confirma a mudança', () async {
      final cubit = build();
      await cubit.load();
      expect(changes, 0);

      await cubit.save(const _Item(null, 'D'));
      await cubit.setActive(a, false);
      await cubit.delete(b);
      await cubit.move(0, 1);
      expect(changes, 4);

      repository.error = Exception('offline');
      await cubit.save(const _Item(null, 'E'));
      await cubit.setActive(c, false);
      await cubit.delete(c);
      await cubit.move(0, 1);
      expect(changes, 4);
    });
  });
}
