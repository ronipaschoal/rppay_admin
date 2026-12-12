import 'package:flutter/material.dart';

/// Ícones que o app RP Pay conhece, pelo nome, como pares (normal,
/// selecionado). Cópia de `rppay/lib/core/constants/app_icons.dart`: um ícone
/// novo precisa ser registrado nos dois projetos (o app mostra um ícone
/// genérico para nomes que não conhece).
class AppIcons {
  static const byName = <String, (IconData, IconData)>{
    'home': (Icons.home_outlined, Icons.home),
    'pix': (Icons.pix_outlined, Icons.pix),
    'web': (Icons.public_outlined, Icons.public),
    'public': (Icons.public_outlined, Icons.public),
    'credit_card': (Icons.credit_card_outlined, Icons.credit_card),
    'menu': (Icons.menu, Icons.menu),
    'receipt_long': (Icons.receipt_long_outlined, Icons.receipt_long),
    'settings': (Icons.settings_outlined, Icons.settings),
    'logout': (Icons.logout, Icons.logout),
    'person': (Icons.person_outline, Icons.person),
    'help': (Icons.help_outline, Icons.help),
    'info': (Icons.info_outline, Icons.info),
    'notifications': (Icons.notifications_outlined, Icons.notifications),
    'savings': (Icons.savings_outlined, Icons.savings),
    'trending_up': (Icons.trending_up, Icons.trending_up),
    'qr_code': (Icons.qr_code, Icons.qr_code),
    'swap_horiz': (Icons.swap_horiz, Icons.swap_horiz),
    'account_balance': (Icons.account_balance_outlined, Icons.account_balance),
    'shield': (Icons.shield_outlined, Icons.shield),
    'star': (Icons.star_outline, Icons.star),
  };

  /// Usado quando a API envia um ícone desconhecido.
  static const fallback = (Icons.apps_outlined, Icons.apps);

  static (IconData, IconData) of(String? name) => byName[name] ?? fallback;
}
