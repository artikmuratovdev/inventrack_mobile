import 'package:flutter/material.dart';

import '../models/inventory_models.dart';
import '../state/app_controller.dart';
import 'dashboard_tab.dart';
import 'equipment_list_tab.dart';
import 'qr_scanner_tab.dart';
import 'repairs_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  EquipmentStatus? _equipmentStatusFilter;

  static const _titles = [
    'Boshqaruv paneli',
    'Jihozlar reyestri',
    'QR skaner',
    'Ta’mir jarayonlari',
  ];

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user!;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _titles[_tabIndex],
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            Text(
              '${user.fullName} · ${user.role.label}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Chiqish',
            icon: const Icon(Icons.logout_outlined),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Tizimdan chiqish'),
                  content: const Text('Hisobingizdan chiqishni xohlaysizmi?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Bekor qilish'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Chiqish'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await widget.controller.logout();
              }
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          DashboardTab(
            controller: widget.controller,
            onSelectStatusFilter: (st) {
              setState(() {
                _equipmentStatusFilter = st;
                _tabIndex = 1;
              });
            },
            onOpenRepairs: () => setState(() => _tabIndex = 3),
          ),
          EquipmentListTab(
            controller: widget.controller,
            initialStatusFilter: _equipmentStatusFilter,
            onClearInitialFilter: () =>
                setState(() => _equipmentStatusFilter = null),
          ),
          QrScannerTab(controller: widget.controller),
          RepairsTab(controller: widget.controller),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Panel',
          ),
          NavigationDestination(
            icon: Icon(Icons.devices_outlined),
            selectedIcon: Icon(Icons.devices),
            label: 'Jihozlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner),
            label: 'QR skaner',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build),
            label: 'Ta’mirlar',
          ),
        ],
      ),
    );
  }
}
