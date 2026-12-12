import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/network/api_client.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/presentation/cubits/auth_cubit.dart';
import '../features/auth/presentation/cubits/auth_state.dart';
import '../features/auth/presentation/views/login_view.dart';
import '../features/home/presentation/views/home_view.dart';

class App extends StatelessWidget {
  /// Troca a API (testes); por padrão usa [ApiClient.defaultBaseUrl].
  final ApiClient? api;

  const App({super.key, this.api});

  @override
  Widget build(BuildContext context) {
    // Um único ApiClient guarda o token e é compartilhado pelas features.
    return RepositoryProvider<ApiClient>(
      create: (_) => api ?? ApiClient(),
      child: BlocProvider(
        create: (context) {
          final api = context.read<ApiClient>();
          final cubit = AuthCubit(repository: AuthRepositoryImpl(api: api));
          api.onUnauthorized = cubit.sessionExpired;
          return cubit..restore();
        },
        child: MaterialApp(
          title: 'RP Pay Admin',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          home: BlocBuilder<AuthCubit, AuthState>(
            buildWhen: (previous, current) =>
                (previous is AuthSuccessState) !=
                    (current is AuthSuccessState) ||
                previous is AuthInitialState,
            builder: (context, state) => switch (state) {
              AuthInitialState() => const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
              AuthSuccessState() => const HomeView(),
              _ => const LoginView(),
            },
          ),
        ),
      ),
    );
  }
}
