import '../network/api_client.dart';
import 'crud_repository.dart';

/// [CrudRepository] sobre as rotas `/admin/<resource>` da `rppay_api`.
class ApiCrudRepository<T extends CrudEntity> implements CrudRepository<T> {
  final ApiClient api;

  /// Ex.: `menus`, `drawer-items`.
  final String resource;

  /// Converte um item da API; `null` descarta itens fora do formato.
  final T? Function(Object? json) fromJson;

  /// Corpo de criação/edição de um item.
  final Map<String, dynamic> Function(T item) toJson;

  ApiCrudRepository({
    required this.api,
    required this.resource,
    required this.fromJson,
    required this.toJson,
  });

  String get _path => '/admin/$resource';

  @override
  Future<List<T>> list() async => _parseList(await api.get(_path));

  @override
  Future<T> create(T item) async => _parse(await api.post(_path, toJson(item)));

  @override
  Future<T> update(T item) async =>
      _parse(await api.put('$_path/${item.id}', toJson(item)));

  @override
  Future<void> delete(int id) => api.delete('$_path/$id');

  @override
  Future<List<T>> reorder(List<int> ids) async =>
      _parseList(await api.put('$_path/order', {'ids': ids}));

  // Corpo `{}`: o ModSecurity da hospedagem recusa POST sem corpo.
  @override
  Future<T?> publish(int id) async =>
      _parseOrNull(await api.post('$_path/$id/publish', const {}));

  @override
  Future<T?> discard(int id) async =>
      _parseOrNull(await api.post('$_path/$id/discard', const {}));

  /// 204 (item removido) vira `null`.
  T? _parseOrNull(Object? json) => json == null ? null : _parse(json);

  T _parse(Object? json) =>
      fromJson(json) ??
      (throw const ApiException('Resposta inesperada do servidor'));

  List<T> _parseList(Object? json) {
    if (json is! List) {
      throw const ApiException('Resposta inesperada do servidor');
    }
    return json.map(fromJson).nonNulls.toList();
  }
}
