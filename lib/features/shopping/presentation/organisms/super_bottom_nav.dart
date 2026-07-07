import 'package:flutter/material.dart';

import '../../application/shopping_controller.dart';

class SuperBottomNav extends StatelessWidget {
  const SuperBottomNav({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final ShoppingTab selected;
  final ValueChanged<ShoppingTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: selected.index,
      onDestinationSelected: (index) => onSelected(ShoppingTab.values[index]),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: 'Lista',
        ),
        NavigationDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history),
          label: 'Historial',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: 'Ajustes',
        ),
      ],
    );
  }
}
