# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

RP Pay Admin (`rppay_admin`) is the Flutter **web** panel that edits the bottom bar menus and the side menu (drawer) items of the [`rppay`](https://github.com/ronipaschoal/rppay) app, stored in [`rppay_api`](https://github.com/ronipaschoal/rppay_api) (PHP + MySQL). The app only reads that data; this panel edits it as drafts and publishes it item by item. Sibling repos: `~/Documents/programs/roni/flutter/rppay` and `~/Documents/programs/roni/php/rppay_api`. The README is written in English and in-code comments (and UI strings) in Portuguese; match each when editing.

## Working rules

- **Keep the README in sync.** Whenever it makes sense, update `README.md` in the same change: if you change behavior, commands, `--dart-define`s, CI, security headers or the architecture described there, edit the matching README section (including the test list in "🧪 Tests") so it keeps describing what the code does.
- **Write tests.** New features and bug fixes come with tests: cubit tests (`bloc_test` + fake repositories), widget tests for views, and model/`ApiClient` tests with `MockClient` where they apply. Run `flutter analyze` and `flutter test` before opening a PR and fix any failure.
- **Pull requests** are opened as drafts targeting `dev` (`gh pr create --draft --base dev`).

## Commands

```bash
flutter pub get
flutter run -d chrome --web-port 8081 --dart-define=API_BASE_URL=http://127.0.0.1:8000   # local API (needs http://localhost:8081 in its allowed_origins)
flutter run -d chrome                     # against the production API (default API_BASE_URL)
flutter analyze                           # CI runs it too
flutter test                              # all tests
flutter test test/widget_test.dart        # a single file
flutter test --plain-name "test name"     # a single test by name
flutter build web --release               # → build/web (web/.htaccess is copied in)
```

Flutter SDK: 3.44, Dart SDK: `^3.12.0` (see `pubspec.yaml`). Web only: there are no mobile/desktop platform folders.

`--dart-define`s: `API_BASE_URL` (default `https://api.rppay.ronipaschoal.com.br`, read by `ApiClient.defaultBaseUrl`); `APP_ENV` (`production`/`development`, the panel's own environment), `APP_URL` (this environment's app), `APP_URL_PROD` / `APP_URL_DEV` (the apps the simulator can show), all read by `SimulatorApps.fromEnvironment()` (`lib/features/simulator/domain/entities/simulator_apps.dart`). Keep the README's "`--dart-define` options" table in sync.

## CI

Branch flow: feature → `dev` → `main` (feature PRs target `dev`; a release is a PR `dev` → `main`). `main` deploys production (`admin.rppay.ronipaschoal.com.br`), `dev` deploys development (`dev.admin.rppay.ronipaschoal.com.br`).

`.github/workflows/main.yaml` runs on push and pull request to `main` and `dev` (and manually). The `build` job (every run), with Flutter 3.44.0, runs `flutter pub get`, `flutter analyze`, `flutter test` and `flutter build web --release`. The `web-deploy` job runs only on push/manual runs of `main` or `dev`, in GitHub environment `production` (main) or `development` (dev), with per-environment `concurrency`:

- a `development` deploy fails if the `API_BASE_URL` or `APP_URL` variable is unset (so it never points at production);
- rebuilds with `--dart-define=API_BASE_URL`, `APP_ENV` (from the branch), `APP_URL`, `APP_URL_PROD`, `APP_URL_DEV` (production URLs when the variables are unset);
- rewrites `build/web/.htaccess` (the repo's `web/.htaccess` is the **production** version): replaces the API origin in the CSP `connect-src` with the origin of `API_BASE_URL`, and sets `frame-src` to the deduplicated origins of `APP_URL_PROD`, `APP_URL_DEV` and `APP_URL`. Each replacement **fails the job if the production string is not found**, so when you edit the CSP in `web/.htaccess`, update that workflow step too. On `development` it also appends `X-Robots-Tag: noindex, nofollow`;
- uploads `build/web` via FTP (`SamKirkland/FTP-Deploy-Action`).

Secrets/variables (names only): `FTP_SERVER` (repo secret), `FTP_USERNAME` / `FTP_PASSWORD` (repo secrets for production, `development` environment for dev); variables `API_BASE_URL`, `APP_URL` (required in `development`), `APP_URL_PROD`, `APP_URL_DEV` (optional). Environment values override repository ones. Keep the README's CI/CD section in sync.

`web/.htaccess` redirects HTTP→HTTPS (except `/.well-known/`), sends `Cache-Control: no-cache` for the HTML and the Flutter entry files (`flutter_bootstrap.js`, `flutter_service_worker.js`, `version.json`, `manifest.json`), blocks `.ftp-deploy-sync-state.json`, disables directory listings, and sends CSP (`frame-src` = the prod and dev apps, `frame-ancestors 'none'`), `X-Frame-Options: DENY`, HSTS, `Referrer-Policy` and `nosniff`. The app side (`rppay`'s `web/.htaccess`) must allow the admin origins in its `frame-ancestors`. Keep the README's "Security" section in sync.

## Tests

Tests under `test/` mirror `lib/` (e.g. `lib/core/crud/crud_cubit.dart` → `test/core/crud/crud_cubit_test.dart`). Conventions:

- Cubits are tested with `bloc_test` against hand-written fakes implementing the feature's abstract repository (`_FakeRepository implements CrudRepository<_Item>`, `_FakeAuthRepository`, `_FakePreviewRepository`), not a mocking framework.
- Anything that talks to the API goes through `ApiClient(client: MockClient(...))` (`package:http/testing.dart`); `test/widget_test.dart` and `test/features/drafts_flow_test.dart` pump `App(api: ApiClient(client: ...))` with a fake `rppay_api` (route `switch` on method + path) and call `SharedPreferences.setMockInitialValues({})`.
- Time-dependent simulator behavior (token expiry) uses `fake_async` and the cubit's injectable `now`.
- The simulator iframe is replaced by a placeholder in tests (`app_frame.dart` conditionally exports `app_frame_stub.dart` / `app_frame_web.dart`), so widget tests run on the VM.

## Architecture

Same architecture as `rppay`: Feature-First under `lib/features/`, each feature with `presentation/` (`cubits/`, `views/`), `domain/` (`entities/`, abstract `repositories/`) and `data/` (`models/`, `<feature>_repository_impl.dart`). Cubits depend on the abstract repository received through the constructor; views read only entities from `domain/`; the view that wires the `BlocProvider` (`MenusPage`, `DrawerItemsPage`, `HomeView`) is the only place that instantiates a `RepositoryImpl`. States extend an abstract `Equatable` base (Initial/Loading/Success/Error shape). Features: `auth`, `menus`, `drawer_items`, `simulator`, `home` (presentation only).

- **App root** (`lib/app/app.dart`): one `ApiClient` in a `RepositoryProvider` shared by every feature (`App(api: ...)` lets tests inject one), and an `AuthCubit` whose `sessionExpired` is set as `api.onUnauthorized`. Home is `LoginView` or `HomeView` depending on `AuthSuccessState`.
- **`ApiClient`** (`lib/core/network/api_client.dart`): `get/post/put/delete` returning decoded JSON (`null` on 204), `Authorization: Bearer <token>`, 15s timeout. Errors throw `ApiException(message, statusCode, fields)` built from the API's `{"error": "...", "fields": {...}}` (fields on 422, shown under the matching form field); network failures → "Sem conexão com o servidor"; a 401 with a token calls `onUnauthorized` (back to login).
- **Auth** (admin users only, `/admin/login` / `/admin/logout`): `AuthRepositoryImpl` stores the session (`token`, `expiresAt`, 12h) in `shared_preferences` under `session` and restores it on start if still valid. App end users (`/auth/*`) are a separate account system used only inside the simulated app.
- **Shared CRUD with drafts** (`lib/core/crud/`): `CrudEntity` (id, active, position, `DraftStatus` `published`/`created` (`new`)/`modified`/`deleted`, `published` version) and `CrudRepository` (list, create, update, delete, reorder, publish, discard). `ApiCrudRepository` implements it on `/admin/<resource>` (`publish`/`discard` send a `{}` body because the hosting's ModSecurity rejects a POST without one; 204 → `null`). `CrudCubit` handles everything, with optimistic reordering reverted on failure and one-shot action errors in `CrudSuccessState.error`/`errorId`. `MenusCubit`/`DrawerItemsCubit` only pass `withActive`. UI: `CrudListView` (reorderable list with status chips, publish/discard/undo) and `draft_diff.dart` (side-by-side *Publicado* / *Rascunho* diff dialog). A new editable resource should reuse these instead of adding new CRUD code.
- **Simulator** (`lib/features/simulator/`): the deployed app in an iframe inside a 390×844 phone frame, next to the lists at ≥ 1200px (`HomeView.sideBySideWidth`), otherwise opened by the "Simular" button. `SimulatorCubit` + `SimulatorState(env, mode, version, url, error, expired)`. Modes: **Rascunho** (default) asks `POST /admin/preview-token` (1h, read-only) and loads `<app>?preview=<token>`; **Publicado** loads the app as is. It **only reloads on user action** (reload button, mode/env switch), never on save/publish or by itself. A token is reused unless it has < 5 min left (`refreshBefore`); when it expires the state becomes `expired` (notice "Pré-visualização expirada — recarregue o simulador" with a **Recarregar** button) without fetching a token or reloading. The **Produção | Dev** toggle picks the app; the draft only exists for the panel's own environment (`SimulatorApps.home`), so Rascunho is disabled on the other one. Note: the open draft PR rppay_admin#16 removes that Produção | Dev toggle; update this section when it is merged.
- **Mirrors of the app**: `lib/core/constants/app_icons.dart` and `app_routes.dart` mirror the icons and native pages `rppay` knows (`app_icons.dart`, `navigation_registry.dart`); `web_view_hosts.dart` (`WebViewHosts.allowed`) mirrors the webview allowlist of the app (`WebViewConstants.allowedHosts`) and the API (`WebViewHosts::ALLOWED`). Forms reject non-`https` or non-allowed webview urls before calling the API. The three lists must change together.

## Don'ts

- Never commit secrets (FTP credentials, tokens, admin passwords); they live only in GitHub secrets.
- Don't add hosts to the CSP or change the API/app origins in `web/.htaccess` without updating the deploy step in `.github/workflows/main.yaml` (the deploy fails otherwise).
- Don't make the simulator reload automatically (on save, publish or token expiry): it would restart the app mid-navigation.
