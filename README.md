# RP Pay Admin

**Flutter** web panel for editing the bottom bar items and the side menu (drawer) items of the [RP Pay](https://github.com/ronipaschoal/rppay) app. It is part of the same **personal study of Flutter and Artificial Intelligence** and follows the same architecture as the app.

Deployed at [`https://admin.rppay.ronipaschoal.com.br`](https://admin.rppay.ronipaschoal.com.br).

> 🚧 **Project in development**
>
> This project is used as a lab, together with the app and the API, and may change as the study evolves.

## 📱 About the project

The data lives in [`rppay_api`](https://github.com/ronipaschoal/rppay_api) (PHP + MySQL): the app only reads it, this panel edits it.

Currently, the project includes:

* **Login** with username and password. The session lasts 12 hours and survives a page reload. If the API rejects the token (session expired or ended), the panel goes back to the login screen.
* **Barra inferior** ("Bottom bar"): create, edit, delete, reorder (by dragging) and activate/deactivate menus of the app page, web page or "abre o menu lateral" ("opens the side menu") type.
* **Menu lateral** ("Side menu"): the same for items, section titles and dividers. Each item has a text, an icon, a color and an action: open a tab, open a web page in the app, open a link outside the app, show a message or log out.
* **Drafts and publishing:** every change (create, edit, delete, reorder, activate/deactivate) is a draft. The app only sees it after the item is published, item by item, from a dialog that shows the published version and the draft side by side (see [Drafts and publishing](#drafts-and-publishing)).
* **Simulator:** the deployed app (production or dev) inside a phone frame, showing the draft or the published version (see [Simulator](#simulator)).
* API validation errors shown on the matching form field.
* Webview urls (a "Página web" menu, or a side menu item that opens a web page in the app) checked before saving: they must be `https` and from a domain the app opens. The allowed domains are listed under the field.
* `web/.htaccess` with HTTPS redirect, security headers and `no-cache` for the HTML (see [Security](#-security)).

Deactivated items disappear from the app without being deleted (after publishing). The app loads the menus on startup: published changes show up the next time it is opened.

### Drafts and publishing

The API keeps two versions of each item: the **published** one, which the app reads, and the **draft**, which is what the panel edits. The lists show the draft values, with a chip when an item has something to publish:

| Chip | Meaning | Actions |
| ---- | ------- | ------- |
| *(none)* | Published, no pending change | – |
| **Novo** | Created in the panel, the app doesn't see it yet | Publicar, Descartar (deletes it) |
| **Alterado** | Published, with pending changes | Publicar, Descartar (back to the published version) |
| **Exclusão pendente** | Deleted in the panel, the app still shows it (row struck through) | Publicar (removes it from the app), Desfazer |

**Publicar** opens a dialog with a GitHub-like, side-by-side diff per field: *Publicado* on the left, *Rascunho* on the right. Changed fields have the old value in red and the new one in green; a new item is all green (tagged *Novo*), a deletion all red (tagged *Exclusão*). Unchanged fields are collapsed under "N campos sem alteração". Icons show the icon and its name, colors a swatch and the hex, actions and types their Portuguese name, and the order the position (from 1). The item is only published after confirming.

Reordering saves the new position in the draft of each item that moved; publishing one item applies only its own position (until all moved items are published, two items may share a position, and the API breaks the tie by id).

![Publish dialog](docs/images/publish-dialog.png)

### Simulator

The deployed app is shown in an iframe, inside a 390×844 phone frame (the same logical size as the app's `DeviceFrame`), next to the lists on screens 1200px wide and up. Below that, it opens through the "Simular" ("Simulate") button in the top bar.

The simulator **only reloads through the reload button** (or when you switch the **Produção | Dev** or **Rascunho | Publicado** toggles below); saving, publishing or discarding an item doesn't reload it, and neither does time passing, so as not to restart the app in the middle of a navigation.

Two toggles above the phone choose what it shows:

* **Produção | Dev**: which app, `https://rppay.ronipaschoal.com.br` or `https://dev.rppay.ronipaschoal.com.br` (from either panel). It starts on the app of the panel's own environment. A chip above the phone names the app being shown (Produção in blue, Dev in orange, like the badge on the dev app icon) next to its host. The choice lasts while the panel is open (it resets on reload or logout).
* **Rascunho | Publicado**: which version of that app.
  * **Rascunho** (default): the panel asks the API for a preview token (`POST /admin/preview-token`, read-only, valid for 1 hour) and loads `<app>?preview=<token>`. The app then reads the draft version of the menus (new items included, pending deletions left out) and doesn't touch its offline cache. When the token expires, the panel does **not** renew it or reload the app: a notice above the phone says "Pré-visualização expirada — recarregue o simulador", with a **Recarregar** button (same as the reload arrow). Reloading gets a new token (also when the current one has less than 5 minutes left) and clears the notice. The app itself shows the same message if the API rejects the expired token (401).
  * **Publicado**: loads the app as is, showing what users see today.

The draft only exists for the app of the panel's own environment: the preview token comes from this panel's API, which is that app's API. With the other environment's app selected, **Rascunho** is disabled ("Rascunho só no ambiente deste admin") and the simulator shows the published app; going back to the panel's own app restores the mode chosen before.

The app asks for login inside the simulator too (it is the real app); the app account is separate from the panel's admin. The production and dev apps also have **separate accounts and sessions** (each has its own API, and the browser keeps each origin's storage apart), so you log in separately inside each one.

## 🔗 Related projects

RP Pay is split into three repositories:

| Project | What it does | Relation to this panel |
| ------- | ------------ | ---------------------- |
| [`rppay`](https://github.com/ronipaschoal/rppay) | Flutter app (the fictional bank) | Reads the menus and items the panel edits; shown in the simulator |
| [`rppay_api`](https://github.com/ronipaschoal/rppay_api) | PHP + MySQL API | The panel logs in and edits through the `/admin` routes |
| [`rppay_admin`](https://github.com/ronipaschoal/rppay_admin) | This panel | – |

```text
rppay (app) ──GET /menus, /drawer-items──▶ rppay_api ◀──/admin/... (token)── rppay_admin (panel)
     ▲                                                                              │
     └────────────────────────────── simulator iframe ──────────────────────────────┘
```

`lib/core/constants/app_icons.dart` and `app_routes.dart` mirror what the app knows (icons by name and the native pages `home` and `pix`): a new icon or page must be registered in both projects.

## 🖼️ Screenshots

### Login

![Login](docs/images/login.png)

### Bottom bar

![Bottom bar](docs/images/menus.png)

### Side menu

![Side menu](docs/images/drawer-items.png)

### Edit form

![Edit form](docs/images/edit-form.png)

## 🏗️ Architecture

The project uses the same architecture as `rppay`: **MVVM** with a **Feature-First** organization, `presentation/`, `domain/` and `data/` layers in each feature, and state management with **Cubit**.

What is specific to the panel is the **shared CRUD** in `lib/core/crud/`, used by menus and drawer items:

* **`CrudEntity`** and **`CrudRepository`**: the contract for an editable item (id, active) and for the list, create, edit, delete and reorder operations.
* **`ApiCrudRepository`**: implementation on top of the API's `/admin/<resource>` routes.
* **`CrudCubit`**: lists, saves, deletes, activates/deactivates and reorders. Reordering shows up immediately and reverts to the previous order if the API fails.
* **`CrudListView`** (`lib/core/widgets/crud_list_view.dart`): the reorderable list with the activate, edit and delete buttons (with confirmation).

Each feature only defines its entity, its JSON model and its form.

A single **`ApiClient`** (`lib/core/network/api_client.dart`) is shared by the features. It stores the token, sends it as `Authorization: Bearer` and notifies `AuthCubit` when the API responds 401.

### SOLID principles

* **S — Single Responsibility**: `views/` only builds the interface, `cubits/` only manages state, `domain/` only defines entities and contracts, `data/` only accesses the API.
* **O — Open/Closed**: a new editable resource reuses `CrudCubit`, `ApiCrudRepository` and `CrudListView` without modifying them.
* **L — Liskov Substitution**: any implementation of the contract can substitute the real one without breaking the Cubit. The tests use fake repositories in place of `ApiCrudRepository` and `AuthRepositoryImpl`.
* **I — Interface Segregation**: each feature has its own repository (`MenusRepository`, `DrawerItemsRepository`, `AuthRepository`).
* **D — Dependency Inversion**: Cubits depend on the abstractions in `domain/repositories/`, received through the constructor.

## 📂 Project structure

```text
lib/
├── app/
│   └── app.dart                         # 🧩 MaterialApp, shared ApiClient and AuthCubit (login or home)
│
├── core/                                # 🌐 Global, shared layer
│   ├── constants/
│   │   ├── app_colors.dart              # Color palette
│   │   ├── app_icons.dart               # Icons the app knows (copy from rppay)
│   │   ├── app_routes.dart              # Native pages the app can open
│   │   └── web_view_hosts.dart          # Domains the app's webview opens (url check)
│   ├── crud/                            # Shared CRUD, with drafts
│   │   ├── crud_repository.dart         # DraftStatus, CrudEntity + CrudRepository (contracts)
│   │   ├── api_crud_repository.dart     # Implementation on top of /admin/<resource>
│   │   ├── crud_cubit.dart
│   │   └── crud_state.dart
│   ├── network/
│   │   └── api_client.dart              # rppay_api client (token, errors, API_BASE_URL)
│   ├── theme/
│   │   └── app_theme.dart
│   └── widgets/
│       ├── crud_list_view.dart          # Reorderable list with activate/edit/delete and publish/discard
│       ├── draft_diff.dart              # Status chip, side-by-side diff and publish dialog
│       └── form_fields.dart             # Form dialog and option, icon and color fields
│
├── features/                            # 📦 Modules organized by feature
│   ├── auth/                            # 🔐 Login, logout and session saved in the browser
│   │   ├── domain/      (session_entity, auth_repository)
│   │   ├── data/        (session_model, auth_repository_impl)
│   │   └── presentation/ (auth_cubit, auth_state, login_view)
│   │
│   ├── menus/                           # ⬇️ Bottom bar
│   │   ├── domain/      (menu_entity, menus_repository)
│   │   ├── data/        (menu_model, menus_repository_impl)
│   │   └── presentation/ (menus_cubit, menus_view, menu_form_dialog)
│   │
│   ├── drawer_items/                    # ☰ Side menu
│   │   ├── domain/      (drawer_item_entity, drawer_items_repository)
│   │   ├── data/        (drawer_item_model, drawer_items_repository_impl)
│   │   └── presentation/ (drawer_items_cubit, drawer_items_view, drawer_item_form_dialog)
│   │
│   ├── simulator/                       # 📱 Deployed app inside the phone frame
│   │   ├── domain/      (preview_token_entity, preview_repository)
│   │   ├── data/        (preview_token_model, preview_repository_impl)
│   │   └── presentation/
│   │       ├── cubits/  (simulator_cubit, simulator_state)
│   │       └── views/
│   │           ├── simulator_view.dart  # Frame, Produção | Dev and Rascunho | Publicado toggles, reload button, expired preview notice
│   │           └── widgets/             # app_frame: iframe on web, placeholder in tests
│   │
│   └── home/                            # 🏠 Tabs, simulator and log out button
│       └── presentation/views/home_view.dart
│
└── main.dart                            # 🎬 Entry point (runs App)
```

Features without business rules or data access (`home`) only have `presentation/`.

Outside `lib/`, `web/.htaccess` is copied by `flutter build web` into `build/web/` and deployed with the panel.

## 🔒 Security

### Webview url allowlist

The app only opens webviews whose host is in `WebViewConstants.allowedHosts` ([`rppay`](https://github.com/ronipaschoal/rppay), `lib/core/constants/web_view_constants.dart`). So that an item isn't saved and then silently not opened, the menu and side menu forms check the url before calling the API: it must be `https` and its host must be in `WebViewHosts.allowed` (`lib/core/constants/web_view_hosts.dart`), with the app's rules (exact host, or `*.example.com` for any subdomain, not the bare domain). Placeholders such as `{user.firstName}` are accepted in the path and query, not in the host. Today the list is:

* `webview.ronipaschoal.com.br`

Otherwise the error shows under the field and nothing is sent. The API (`WebViewHosts::ALLOWED` in `rppay_api`) checks the same list and answers 422; that message also shows under the field. **The three lists (app, API and panel) must change together.** External links (`Abrir link fora do app`) are not limited to that list, and items saved before this check are not changed.

### `web/.htaccess`

* Redirects HTTP to HTTPS (301, same host and path), except `/.well-known/`, so the hosting's certificate validation (AutoSSL) keeps working.
* Sends `Cache-Control: no-cache` for the HTML (`/` and `index.html`, and any other `text/html` response) and for `flutter_bootstrap.js`, `flutter_service_worker.js`, `version.json` and `manifest.json`, so the browser always revalidates them (a 304 when unchanged) and never reuses a stale `index.html` with old headers (such as an old CSP); the other assets keep the default caching.
* Blocks downloading `.ftp-deploy-sync-state.json` (the FTP deploy state file) and turns off directory listings.
* Sends these headers:

  | Header | Value |
  | ------ | ----- |
  | `Content-Security-Policy` | `default-src 'self'`; scripts from `'self'` and `https://www.gstatic.com` (CanvasKit) with `'wasm-unsafe-eval'`; `connect-src` to `'self'`, the API (`https://api.rppay.ronipaschoal.com.br`), `https://www.gstatic.com` and `https://fonts.gstatic.com`; fonts from `https://fonts.gstatic.com`; `frame-src https://rppay.ronipaschoal.com.br https://dev.rppay.ronipaschoal.com.br` (the production and dev apps in the simulator); `object-src 'none'`, `base-uri 'self'`, `form-action 'self'`, `frame-ancestors 'none'` |
  | `X-Frame-Options` | `DENY` |
  | `Strict-Transport-Security` | `max-age=31536000` (only on HTTPS responses) |
  | `Referrer-Policy` | `strict-origin-when-cross-origin` |
  | `X-Content-Type-Options` | `nosniff` |

These are the production values. On deploy, CI swaps the `connect-src` API origin for the environment's `API_BASE_URL` and writes in `frame-src` the origins of `APP_URL_PROD`, `APP_URL_DEV` and `APP_URL` (by default, the same two apps, so both environments end up with both) (see [CI/CD](#-cicd)); if you change those hosts in the file, update the workflow step too, or the deploy fails.

The app side must allow it too: the `rppay` app's CSP has `frame-ancestors 'self' https://admin.rppay.ronipaschoal.com.br https://dev.admin.rppay.ronipaschoal.com.br` in both environments.

## 🛠️ Technologies

| Technology | Usage |
| ---------- | ----- |
| Flutter (web) | Main framework |
| Dart | Language |
| `flutter_bloc` / Cubit | State management |
| `equatable` | State comparison |
| `http` | Calls to `rppay_api` |
| `shared_preferences` | Session saved in the browser |
| `web` | Simulator iframe |
| `pointer_interceptor` | Keeps dialogs clickable on top of the iframe |
| `bloc_test` | Cubit tests |
| `fake_async` | Fake clock in the simulator token expiry tests |
| Claude Code | Development support with AI |

**Flutter:** `3.44` · **Dart SDK:** `^3.12.0`

## 🤖 Artificial Intelligence

Like the app, this panel was developed with the support of **Claude Code**, as a study and implementation tool, while maintaining technical ownership of the decisions and code produced.

## 🚀 Getting started

### Prerequisites

* Flutter 3.44 with web support
* Google Chrome
* [`rppay_api`](https://github.com/ronipaschoal/rppay_api) running (locally or the deployed one) and an admin user

### Running the project

Clone the repository and install the dependencies:

```bash
git clone https://github.com/ronipaschoal/rppay_admin.git
cd rppay_admin
flutter pub get
```

With `rppay_api` running at `http://127.0.0.1:8000` and `http://localhost:8081` in `allowed_origins` in its `config.php`:

```bash
flutter run -d chrome --web-port 8081 \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

### `--dart-define` options

| Option | Default | Usage |
| ------ | ------- | ----- |
| `API_BASE_URL` | `https://api.rppay.ronipaschoal.com.br` | `rppay_api` address |
| `APP_ENV` | inferred | Panel environment, `production` or `development`: the app that starts selected and the only one with **Rascunho**. Without it, `development` if `APP_URL` equals `APP_URL_DEV`, otherwise `production` |
| `APP_URL` | the environment's app | This environment's app; replaces `APP_URL_PROD` or `APP_URL_DEV` for it |
| `APP_URL_PROD` | `https://rppay.ronipaschoal.com.br` | Production app (**Produção** in the simulator) |
| `APP_URL_DEV` | `https://dev.rppay.ronipaschoal.com.br` | Dev app (**Dev** in the simulator) |

For the simulator to show the local app (running, for example, at `http://localhost:8082` against the same API), add `--dart-define=APP_URL=http://localhost:8082` (it takes the place of the production app; add `--dart-define=APP_ENV=development` to make it the dev one).

## 🧪 Tests

```bash
flutter analyze
flutter test
```

There are 80 tests, in `test/`, mirroring the structure of `lib/`:

* `core/crud/crud_cubit_test.dart` (including delete, publish and discard of drafts), `core/network/api_client_test.dart` and `core/constants/web_view_hosts_test.dart`
* `core/widgets/draft_diff_test.dart`: status chips, diff of a changed, a new and a deleted item, publish dialog (loading, closing, error)
* `features/auth/presentation/cubits/auth_cubit_test.dart`
* `features/menus/data/models/menu_model_test.dart` and `features/drawer_items/data/models/drawer_item_model_test.dart`
* `features/simulator/presentation/cubits/simulator_cubit_test.dart`: draft and published modes, token reuse, expiry with a fake clock (time passing never fetches a token nor reloads; it only marks the draft as expired, and reloading gets a new token), errors; Produção | Dev switch (other environment only published, mode restored on the way back, dev panel) and how `SimulatorApps` reads the `--dart-define`s
* `features/simulator/presentation/views/simulator_view_test.dart`: the expired preview notice appears only after the token expires (Rascunho only, the app is not reloaded), and both its button and the reload arrow clear it with a new token
* `features/drafts_flow_test.dart`: publish, discard and undo deletion through the lists, against a fake API
* `widget_test.dart`: login, menu and side menu lists, webview url check in both forms (local error without calling the API, and the API's 422 under the field); simulator (Rascunho | Publicado and Produção | Dev toggles, Rascunho disabled in the other environment) and next to the lists on a wide screen

## 🔄 CI/CD

Branch flow: **feature → `dev` → `main`**. Feature branches open pull requests to `dev`; a release is a pull request from `dev` to `main`.

| Branch | GitHub environment | Admin | App | API |
| --- | --- | --- | --- | --- |
| `main` | `production` | https://admin.rppay.ronipaschoal.com.br | https://rppay.ronipaschoal.com.br | https://api.rppay.ronipaschoal.com.br |
| `dev` | `development` | https://dev.admin.rppay.ronipaschoal.com.br | https://dev.rppay.ronipaschoal.com.br | https://dev.api.rppay.ronipaschoal.com.br |

The `.github/workflows/main.yaml` workflow runs on push and pull request to `main` and `dev`, and can also be run manually:

1. **Test and Build** (every run): with Flutter 3.44.0, runs `flutter pub get`, `flutter analyze`, `flutter test` and `flutter build web --release`.
2. **Deploy** (only on push or manual run on `main` or `dev`): uses the branch's GitHub environment (`main` → `production`, `dev` → `development`), builds again with `--dart-define=API_BASE_URL`, `APP_URL`, `APP_URL_PROD` and `APP_URL_DEV` from the environment (and `APP_ENV` from the branch), adjusts `build/web/.htaccess` and uploads `build/web` via FTP. Two deploys to the same environment never run at the same time.

`web/.htaccess` in the repository is the **production** version. Before the upload, the deploy job replaces the API origin in `connect-src` with the origin of the environment's `API_BASE_URL` and sets `frame-src` to the origins of `APP_URL_PROD`, `APP_URL_DEV` and `APP_URL` (without duplicates; with the defaults, the same two apps in both environments), and fails if the production text is not found (so a change to the file without updating the workflow is caught). On `development` it also adds `X-Robots-Tag: noindex, nofollow`.

### GitHub Actions secrets and variables

| Name | Kind | Where | Value |
| --- | --- | --- | --- |
| `FTP_SERVER` | secret | repository (shared) | FTP host |
| `FTP_USERNAME`, `FTP_PASSWORD` | secret | repository (production) and `development` environment | FTP account of each subdomain folder |
| `API_BASE_URL` | variable | `development` environment (optional in `production`) | API address |
| `APP_URL` | variable | `development` environment (optional in `production`) | This environment's app in the simulator |
| `APP_URL_PROD`, `APP_URL_DEV` | variable | optional | Production and dev apps in the simulator (default `https://rppay.ronipaschoal.com.br` and `https://dev.rppay.ronipaschoal.com.br`) |

Secrets and variables set in the environment override the repository ones. Without the variables, the production addresses are used; a `development` deploy without them fails, so it never points at the production API.

Each environment has its own API and **its own database**, so the admins, the drafts and the published items of the production panel and the dev panel are separate (the API deploy applies the database migrations of each environment on its own). Each panel origin (`https://admin.rppay.ronipaschoal.com.br`, `https://dev.admin.rppay.ronipaschoal.com.br`) must be in the `ADMIN_ORIGINS` secret of its `rppay_api` deployment, and the first admin is created through the API's `/admin/setup` route (see the [`rppay_api`](https://github.com/ronipaschoal/rppay_api#first-deployment) README).

## 📌 Status

**In development 🚧**

This project is a personal lab and may undergo architecture, implementation, and feature changes as new concepts are studied and applied.

---

## 👨‍💻 Author

**Roni Paschoal**

Software Developer with experience building applications using Flutter and other software development technologies.

[GitHub](https://github.com/ronipaschoal)

[LinkedIn](https://www.linkedin.com/in/roni-paschoal/)
