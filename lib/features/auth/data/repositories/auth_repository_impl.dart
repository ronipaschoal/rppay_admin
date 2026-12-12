import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/session_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/session_model.dart';

/// Guarda a sessão no armazenamento do navegador, para um recarregamento da
/// página não pedir login de novo, e entrega o token ao [ApiClient].
class AuthRepositoryImpl implements AuthRepository {
  static const _key = 'session';

  final ApiClient _api;
  final DateTime Function() _now;

  AuthRepositoryImpl({required this._api, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  @override
  Future<SessionEntity> login(String username, String password) async {
    final session = SessionModel.fromJson(
      await _api.post('/admin/login', {
        'username': username,
        'password': password,
      }),
    );
    if (session == null) {
      throw const ApiException('Resposta inesperada do servidor');
    }
    _api.token = session.token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(session.toJson()));
    return session;
  }

  @override
  Future<SessionEntity?> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    SessionModel? session;
    try {
      session = raw == null ? null : SessionModel.fromJson(jsonDecode(raw));
    } on FormatException {
      session = null;
    }
    if (session == null || !session.isValidAt(_now())) {
      await clear();
      return null;
    }
    _api.token = session.token;
    return session;
  }

  @override
  Future<void> logout() async {
    try {
      if (_api.token != null) await _api.post('/admin/logout');
    } catch (_) {
      // Sem rede, a sessão ainda é apagada aqui e expira sozinha na API.
    }
    await clear();
  }

  @override
  Future<void> clear() async {
    _api.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
