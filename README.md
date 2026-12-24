# RP Pay Admin

Painel web para editar os itens da barra inferior e do menu lateral (drawer)
do app [RP Pay](https://github.com/ronipaschoal/rppay). Os dados ficam na
`rppay_api` (PHP + MySQL); o app só lê, este painel edita.

Publicado em `https://admin.rppay.ronipaschoal.com.br`.

## O que dá para fazer

- Entrar com usuário e senha (a sessão dura 12 horas e sobrevive a um
  recarregamento da página).
- **Barra inferior:** criar, editar, excluir, reordenar (arrastando) e
  ativar/desativar menus do tipo página do app, página web ou "abre o menu
  lateral".
- **Menu lateral:** o mesmo para itens, títulos de seção e divisores. Cada
  item tem texto, ícone, cor e uma ação: abrir aba, abrir página web no app,
  abrir link fora do app, mostrar mensagem ou sair da conta.

Itens desativados somem do app sem serem excluídos. O app carrega os menus
ao abrir: as mudanças aparecem na próxima vez que ele for aberto.

**Simulador:** o app publicado aparece numa moldura de celular ao lado das
listas (em telas a partir de 1200px; abaixo disso, pelo botão "Simular" na
barra do topo). Ele só recarrega pelo botão de recarregar, e então mostra
o que já está salvo, como os usuários veem. O endereço do app vem de
`--dart-define=APP_URL=...` (padrão `https://rppay.ronipaschoal.com.br`).

## Arquitetura

Mesma do `rppay`: Feature-First (`auth`, `menus`, `drawer_items`, `simulator`, `home`)
com Cubit. O CRUD comum fica em `lib/core/crud/` (`CrudRepository`,
`ApiCrudRepository`, `CrudCubit`) e `lib/core/widgets/crud_list_view.dart`;
cada feature define a entidade, o modelo JSON e o formulário.

`lib/core/constants/app_icons.dart` e `app_routes.dart` espelham o que o app
conhece: um ícone ou página nova precisa ser registrado nos dois projetos.

## Rodando localmente

Com a `rppay_api` rodando em `http://127.0.0.1:8000` e
`http://localhost:8081` em `allowed_origins` no `config.php` dela:

```bash
flutter run -d chrome --web-port 8081 \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Para o simulador mostrar o app local (rodando, por exemplo, em
`http://localhost:8082` contra a mesma API), acrescente
`--dart-define=APP_URL=http://localhost:8082`.

## Deploy

Push na `main` roda análise, testes e build, e envia `build/web` por FTP.
Secrets: `FTP_SERVER`, `FTP_USERNAME`, `FTP_PASSWORD` (conta FTP da pasta do
subdomínio `admin.rppay`).
