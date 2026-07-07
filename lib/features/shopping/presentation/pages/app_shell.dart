import 'package:flutter/material.dart';

import '../../application/shopping_scope.dart';
import '../../application/shopping_controller.dart';
import '../organisms/super_bottom_nav.dart';
import 'history_page.dart';
import 'shopping_home_page.dart';
import 'settings_page.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = ShoppingScope.of(context);

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final page = switch (controller.selectedTab) {
          ShoppingTab.list => const ShoppingHomePage(),
          ShoppingTab.history => const HistoryPage(),
          ShoppingTab.settings => const SettingsPage(),
        };

        return Scaffold(
          body: SafeArea(child: page),
          bottomNavigationBar: SuperBottomNav(
            selected: controller.selectedTab,
            onSelected: controller.selectTab,
          ),
        );
      },
    );
  }
}
