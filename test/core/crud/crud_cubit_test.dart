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
  @override
  final DraftStatus status;
  @override
  final _Item? published;

  const _Item(
    this.id,
    this.name, {
    this.active = true,
    this.status = DraftStatus.published,
    this.published,
  });

  @override
  int get position => 0;

  _Item withStatus(DraftStatus status, {_Item? published}) =>
      _Item(id, name, active: active, status: status, published: published);

  @override
  bool operator ==(Object other) =>
      other is _Item &&
      other.id == id &&
      other.name == name &&
      other.active == active &&
      other.status == status &&
      other.published == published;

  @override
  int get hashCode => Object.hash(id, name, active, status, published);

  @override
  String toString() => '_Item($id, $name, $active, ${status.name})';
}

/// Repositório em memória, com rascunho como a API; [error] faz todas as
/// escritas falharem.
class _FakeRepository implements CrudRepository<_Item> {
  _FakeRepository(this.items);

  List<_Item> items;
  Object? error;
  int _nextId = 100;

  void _maybeFail() {
    if (error != null) throw error!;
  }

  _Item _find(int id) => items.firstWhere((i) => i.id == id);

  void _put(_Item item) =>
      items = [for (final i in items) i.id == item.id ? item : i];

  void _remove(int id) => items = items.where((i) => i.id != id).toList();

  @override
  Future<List<_Item>> list() async => items;

  @override
  Future<_Item> create(_Item item) async {
    _maybeFail();
    final saved = _Item(
      _nextId++,
      item.name,
      active: item.active,
      status: DraftStatus.created,
    );
    items = [...items, saved];
    return saved;
  }

  @override
  Future<_Item> update(_Item item) async {
    _maybeFail();
    return item;
  }

  @override
  Future<void> delete(int id) async {
    _maybeFail();
    final item = _find(id);
    if (item.status == DraftStatus.created) {
      _remove(id);
    } else {
      _put(item.withStatus(DraftStatus.deleted, published: item));
    }
  }

  @override
  Future<List<_Item>> reorder(List<int> ids) async {
    _maybeFail();
    return [for (final id in ids) items.firstWhere((i) => i.id == id)];
  }

  @override
  Future<_Item?> publish(int id) async {
    _maybeFail();
    final item = _find(id);
    if (item.status == DraftStatus.deleted) {
      _remove(id);
      return null;
    }
    final published = item.withStatus(DraftStatus.published);
    _put(published);
    return published;
  }

  @override
  Future<_Item?> discard(int id) async {
    _maybeFail();
    final item = _find(id);
    if (item.status == DraftStatus.created) {
      _remove(id);
      return null;
    }
    final published = item.published!;
    _put(published);
    return published;
  }
}

void main() {
  const a = _Item(1, 'A');
  const b = _Item(2, 'B');
  const c = _Item(3, 'C');

  late _FakeRepository repository;

  CrudCubit<_Item> build() => CrudCubit<_Item>(
    repository: repository,
    withActive: (item, active) => _Item(item.id, item.name, active: active),
  );

  setUp(() => repository = _FakeRepository([a, b, c]));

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

    const d = _Item(100, 'D', status: DraftStatus.created);

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'save sem id cria no fim; com id substitui no lugar',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b, c]),
      act: (cubit) async {
        expect(await cubit.save(const _Item(null, 'D')), isNull);
        expect(await cubit.save(const _Item(2, 'B2')), isNull);
      },
      expect: () => [
        const CrudSuccessState<_Item>([a, b, c, d]),
        const CrudSuccessState<_Item>([a, _Item(2, 'B2'), c, d]),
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
      'setActive atualiza o item na lista',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b, c]),
      act: (cubit) => cubit.setActive(b, false),
      expect: () => [
        const CrudSuccessState<_Item>([a, _Item(2, 'B', active: false), c]),
      ],
    );

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'delete de um publicado recarrega a lista com a exclusão pendente',
      build: build,
      seed: () => const CrudSuccessState<_Item>([a, b, c]),
      act: (cubit) => cubit.delete(a),
      expect: () => [
        CrudSuccessState<_Item>([
          a.withStatus(DraftStatus.deleted, published: a),
          b,
          c,
        ]),
      ],
    );

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'delete de um novo o tira da lista',
      build: build,
      setUp: () => repository.items = [a, d],
      seed: () => const CrudSuccessState<_Item>([a, d]),
      act: (cubit) => cubit.delete(d),
      expect: () => [
        const CrudSuccessState<_Item>([a]),
      ],
    );

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'publish troca o item pelo publicado; publicar exclusão o tira da lista',
      build: build,
      setUp: () => repository.items = [
        a.withStatus(DraftStatus.deleted, published: a),
        d,
      ],
      seed: () => CrudSuccessState<_Item>([
        a.withStatus(DraftStatus.deleted, published: a),
        d,
      ]),
      act: (cubit) async {
        expect(await cubit.publish(d), isNull);
        expect(await cubit.publish(repository.items.first), isNull);
      },
      expect: () => [
        CrudSuccessState<_Item>([
          a.withStatus(DraftStatus.deleted, published: a),
          d.withStatus(DraftStatus.published),
        ]),
        CrudSuccessState<_Item>([d.withStatus(DraftStatus.published)]),
      ],
    );

    test('publish devolve o erro da API sem mudar o estado', () async {
      repository.error = const ApiException('Não há alterações para publicar');
      final cubit = build()..emit(const CrudSuccessState<_Item>([d]));

      final error = await cubit.publish(d);

      expect(error?.message, 'Não há alterações para publicar');
      expect(cubit.state, const CrudSuccessState<_Item>([d]));
    });

    blocTest<CrudCubit<_Item>, CrudState<_Item>>(
      'discard volta ao publicado; descartar um novo o tira da lista',
      build: build,
      setUp: () => repository.items = [
        const _Item(1, 'A2', status: DraftStatus.modified, published: a),
        d,
      ],
      seed: () => const CrudSuccessState<_Item>([
        _Item(1, 'A2', status: DraftStatus.modified, published: a),
        d,
      ]),
      act: (cubit) async {
        await cubit.discard(repository.items.first);
        await cubit.discard(d);
      },
      expect: () => [
        const CrudSuccessState<_Item>([a, d]),
        const CrudSuccessState<_Item>([a]),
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
  });
}
