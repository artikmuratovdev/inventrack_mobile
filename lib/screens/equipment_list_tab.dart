import 'package:flutter/material.dart';

import '../models/inventory_models.dart';
import '../state/app_controller.dart';
import '../widgets/status_badge.dart';
import 'equipment_detail_screen.dart';
import 'equipment_form_screen.dart';

class EquipmentListTab extends StatefulWidget {
  const EquipmentListTab({
    super.key,
    required this.controller,
    this.initialStatusFilter,
    this.onClearInitialFilter,
  });

  final AppController controller;
  final EquipmentStatus? initialStatusFilter;
  final VoidCallback? onClearInitialFilter;

  @override
  State<EquipmentListTab> createState() => _EquipmentListTabState();
}

class _EquipmentListTabState extends State<EquipmentListTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  EquipmentStatus? _statusFilter;
  String? _typeFilter;
  String? _roomFilter;

  @override
  void initState() {
    super.initState();
    _statusFilter = widget.initialStatusFilter;
  }

  @override
  void didUpdateWidget(covariant EquipmentListTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatusFilter != oldWidget.initialStatusFilter &&
        widget.initialStatusFilter != null) {
      _statusFilter = widget.initialStatusFilter;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _statusFilter = null;
      _typeFilter = null;
      _roomFilter = null;
    });
    widget.onClearInitialFilter?.call();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user!;
    final catalog = widget.controller.catalog;
    final all = widget.controller.equipment;

    final filtered = all.where((item) {
      if (_statusFilter != null && item.status != _statusFilter) return false;
      if (_typeFilter != null && item.typeId != _typeFilter) return false;
      if (_roomFilter != null && item.roomId != _roomFilter) return false;
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final resp = catalog.userName(item.responsibleUserId).toLowerCase();
        final match = item.name.toLowerCase().contains(q) ||
            item.inventoryNumber.toLowerCase().contains(q) ||
            item.serialNumber.toLowerCase().contains(q) ||
            resp.contains(q);
        if (!match) return false;
      }
      return true;
    }).toList();

    final hasFilters = _query.isNotEmpty ||
        _statusFilter != null ||
        _typeFilter != null ||
        _roomFilter != null;

    return Stack(
      children: [
        Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v.trim()),
                    decoration: InputDecoration(
                      hintText: 'Nomi, inventar yoki seriya raqami...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Barchasi'),
                          selected: _statusFilter == null,
                          onSelected: (_) => setState(() => _statusFilter = null),
                        ),
                        const SizedBox(width: 6),
                        ...EquipmentStatus.values.map(
                          (st) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(st.label),
                              selected: _statusFilter == st,
                              onSelected: (selected) => setState(
                                () => _statusFilter = selected ? st : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          key: ValueKey('type_$_typeFilter'),
                          initialValue: _typeFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          hint: const Text('Barcha turlar'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Barcha turlar'),
                            ),
                            ...catalog.types.map(
                              (t) => DropdownMenuItem<String?>(
                                value: t.id,
                                child: Text(
                                  t.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) => setState(() => _typeFilter = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          key: ValueKey('room_$_roomFilter'),
                          initialValue: _roomFilter,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          hint: const Text('Barcha xonalar'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('Barcha xonalar'),
                            ),
                            ...catalog.rooms.map(
                              (r) => DropdownMenuItem<String?>(
                                value: r.id,
                                child: Text(
                                  r.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) => setState(() => _roomFilter = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Topildi: ${filtered.length} ta jihoz',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      if (hasFilters)
                        GestureDetector(
                          onTap: _resetFilters,
                          child: const Text(
                            'Filtrlarni tozalash',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.devices_other_outlined,
                              size: 44,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Jihozlar topilmadi',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              hasFilters
                                  ? 'Qidiruv yoki filtr shartlariga mos jihoz yo‘q.'
                                  : 'Hozircha reyestrda jihozlar mavjud emas.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            if (hasFilters) ...[
                              const SizedBox(height: 12),
                              OutlinedButton(
                                onPressed: _resetFilters,
                                child: const Text('Filtrlarni tozalash'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final eq = filtered[index];
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => EquipmentDetailScreen(
                                controller: widget.controller,
                                equipmentId: eq.id,
                              ),
                            ),
                          ),
                          child: SectionCard(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            eq.inventoryNumber,
                                            style: const TextStyle(
                                              fontFamily: 'monospace',
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            eq.name,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusBadge.equipment(eq.status),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${catalog.typeName(eq.typeId)} · ${catalog.roomLabel(eq.roomId)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Mas’ul: ${catalog.userName(eq.responsibleUserId)}',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      eq.usageStatus.label,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        if (user.role == UserRole.admin)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      EquipmentFormScreen(controller: widget.controller),
                ),
              ),
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Yangi jihoz'),
            ),
          ),
      ],
    );
  }
}
