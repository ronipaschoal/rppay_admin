import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rppay_admin/core/constants/app_colors.dart';
import 'package:rppay_admin/core/crud/crud_repository.dart';
import 'package:rppay_admin/core/network/api_client.dart';
import 'package:rppay_admin/core/widgets/draft_diff.dart';
import 'package:rppay_admin/features/drawer_items/domain/entities/drawer_item_entity.dart';
import 'package:rppay_admin/features/drawer_items/presentation/views/drawer_items_view.dart';
import 'package:rppay_admin/features/menus/domain/entities/menu_entity.dart';
import 'package:rppay_admin/features/menus/presentation/views/menus_view.dart';

const _published = MenuEntity(
  id: 1,
  type: MenuType.page,
  label: 'Home',
  icon: 'home',
  route: 'home',
);

const _modified = MenuEntity(
  id: 1,
  type: MenuType.page,
  label: 'Início',
  icon: 'home',
  route: 'home',
  position: 2,
  status: DraftStatus.modified,
  published: _published,
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1000, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

Color? _background(WidgetTester tester, String key) {
  final container = tester.widget<Container>(find.byKey(ValueKey(key)));
  return (container.decoration as BoxDecoration?)?.color;
}

void main() {
  group('DraftStatusChip', () {
    testWidgets('mostra Novo, Alterado e Exclusão pendente', (tester) async {
      await _pump(
        tester,
        const Column(
          children: [
            DraftStatusChip(DraftStatus.created),
            DraftStatusChip(DraftStatus.modified),
            DraftStatusChip(DraftStatus.deleted),
            DraftStatusChip(DraftStatus.published),
          ],
        ),
      );
      expect(find.text('Novo'), findsOneWidget);
      expect(find.text('Alterado'), findsOneWidget);
      expect(find.text('Exclusão pendente'), findsOneWidget);
      // Publicado não tem etiqueta.
      expect(find.byType(Text), findsNWidgets(3));
    });
  });

  group('DraftDiffTable', () {
    testWidgets('alterado: só os campos que mudaram, em vermelho e verde', (
      tester,
    ) async {
      await _pump(
        tester,
        DraftDiffTable<MenuEntity>(
          published: _published,
          draft: _modified,
          fields: MenusView.diffFields,
        ),
      );

      expect(find.text('Publicado'), findsOneWidget);
      expect(find.text('Rascunho'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Início'), findsWidgets);
      expect(
        _background(tester, 'diff-removed-Rótulo'),
        AppColors.diffRemovedBackground,
      );
      expect(
        _background(tester, 'diff-added-Rótulo'),
        AppColors.diffAddedBackground,
      );
      // Posição mostrada contando do 1.
      expect(
        find.byKey(const ValueKey('diff-removed-Posição')),
        findsOneWidget,
      );
      expect(find.text('1'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      // Tipo, ícone, página e visível não mudaram: recolhidos.
      expect(find.text('4 campos sem alteração'), findsOneWidget);
      expect(find.text('Página do app'), findsNothing);
      await tester.tap(find.text('4 campos sem alteração'));
      await tester.pumpAndSettle();
      expect(find.text('Página do app'), findsNWidgets(2));
      expect(find.byKey(const ValueKey('diff-removed-Tipo')), findsNothing);
    });

    testWidgets('novo: tudo verde, com a etiqueta Novo', (tester) async {
      await _pump(
        tester,
        DraftDiffTable<MenuEntity>(
          published: null,
          draft: _modified,
          fields: MenusView.diffFields,
        ),
      );
      expect(find.text('Novo'), findsOneWidget);
      expect(find.textContaining('sem alteração'), findsNothing);
      expect(
        _background(tester, 'diff-added-Tipo'),
        AppColors.diffAddedBackground,
      );
      expect(find.byKey(const ValueKey('diff-removed-Tipo')), findsNothing);
      // A url não vale para uma página: não aparece.
      expect(find.text('Url'), findsNothing);
    });

    testWidgets('exclusão: tudo vermelho, com a etiqueta Exclusão', (
      tester,
    ) async {
      const item = DrawerItemEntity(
        id: 3,
        kind: DrawerItemKind.item,
        label: 'Sair da conta',
        icon: 'logout',
        color: '#D32F2F',
        action: DrawerItemAction.logout,
      );
      await _pump(
        tester,
        DraftDiffTable<DrawerItemEntity>(
          published: item,
          draft: null,
          fields: DrawerItemsView.diffFields,
        ),
      );
      expect(find.text('Exclusão'), findsOneWidget);
      expect(
        _background(tester, 'diff-removed-Cor'),
        AppColors.diffRemovedBackground,
      );
      // Cor com amostra e hex; ação em português; ícone com o nome.
      expect(find.text('#D32F2F'), findsOneWidget);
      expect(find.text('Sair da conta'), findsNWidgets(2));
      expect(find.text('logout'), findsOneWidget);
      expect(find.byIcon(Icons.logout), findsOneWidget);
      // Sem valor de ação no logout: a linha não aparece.
      expect(find.text('Valor da ação'), findsNothing);
    });
  });

  group('PublishDialog', () {
    Future<void> open(
      WidgetTester tester,
      Future<ApiException?> Function() onPublish,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => PublishDialog<MenuEntity>(
                  item: _modified,
                  title: 'Início',
                  fields: MenusView.diffFields,
                  onPublish: onPublish,
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('mostra carregando e fecha ao publicar', (tester) async {
      var calls = 0;
      await open(tester, () async {
        calls++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return null;
      });
      expect(find.text('Publicar "Início"?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Publicar'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.pumpAndSettle();

      expect(calls, 1);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('mostra o erro e continua aberto', (tester) async {
      await open(
        tester,
        () async => const ApiException('Não há alterações para publicar'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Publicar'));
      await tester.pumpAndSettle();

      expect(find.text('Não há alterações para publicar'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });
}
