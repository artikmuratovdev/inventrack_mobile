import 'package:flutter/material.dart';

import '../models/inventory_models.dart';
import '../state/app_controller.dart';
import '../widgets/status_badge.dart';
import 'equipment_detail_screen.dart';

Future<void> showDispatchRepairDialog({
  required BuildContext context,
  required AppController controller,
  Equipment? preselectedEquipment,
}) async {
  final dispatchable = controller.equipment
      .where(
        (e) =>
            e.status != EquipmentStatus.inRepair &&
            e.status != EquipmentStatus.writtenOff,
      )
      .toList();

  if (dispatchable.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ta’mirga yuborish uchun mos jihozlar mavjud emas.'),
      ),
    );
    return;
  }

  Equipment selected = preselectedEquipment ?? dispatchable.first;
  final vendorCtrl = TextEditingController();
  final issueCtrl = TextEditingController();
  final formKey = GlobalKey<FormState>();

  try {
    await showDialog<void>(
    context: context,
    builder: (ctx) {
      bool submitting = false;
      String? error;
      return StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Jihozni ta’mirga jo‘natish'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                  DropdownButtonFormField<String>(
                    initialValue: selected.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Jihoz'),
                    items: dispatchable
                        .map(
                          (eq) => DropdownMenuItem(
                            value: eq.id,
                            child: Text(
                              '${eq.inventoryNumber} — ${eq.name}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: submitting
                        ? null
                        : (v) {
                            if (v != null) {
                              selected =
                                  dispatchable.firstWhere((e) => e.id == v);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: vendorCtrl,
                    enabled: !submitting,
                    decoration: const InputDecoration(
                      labelText: 'Servis markazi yoki usta *',
                      hintText: 'TechnoService Toshkent',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Ijrochini kiriting'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: issueCtrl,
                    enabled: !submitting,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Nosozlik tavsifi *',
                      hintText: 'Qanday muammo kuzatilmoqda?',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nosozlik tavsifini kiriting'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setState(() {
                        submitting = true;
                        error = null;
                      });
                      try {
                        await controller.firestore.dispatchToRepair(
                          actor: controller.user!,
                          equipment: selected,
                          vendorOrTechnician: vendorCtrl.text,
                          issueDescription: issueCtrl.text,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      } catch (e) {
                        setState(() {
                          submitting = false;
                          error = e.toString();
                        });
                      }
                    },
              child: const Text('Jo‘natish'),
            ),
          ],
        ),
      );
    },
    );
  } finally {
    vendorCtrl.dispose();
    issueCtrl.dispose();
  }
}

class RepairsTab extends StatefulWidget {
  const RepairsTab({super.key, required this.controller});

  final AppController controller;

  @override
  State<RepairsTab> createState() => _RepairsTabState();
}

class _RepairsTabState extends State<RepairsTab> {
  RepairStatus? _statusFilter;

  Future<void> _showReturnDialog(RepairRecord repair) async {
    final matchingEq = widget.controller.equipment
        .where((e) => e.id == repair.equipmentId)
        .toList();
    if (matchingEq.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bog‘langan jihoz topilmadi.')),
      );
      return;
    }

    EquipmentStatus targetStatus = EquipmentStatus.active;
    final costCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      await showDialog<void>(
      context: context,
      builder: (ctx) {
        bool submitting = false;
        String? error;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            title: const Text('Ta’mirdan qaytarish'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${repair.inventoryNumber} · ${repair.equipmentName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text(
                          error!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB91C1C),
                          ),
                        ),
                      ),
                    DropdownButtonFormField<EquipmentStatus>(
                      initialValue: targetStatus,
                      decoration:
                          const InputDecoration(labelText: 'Qaytarish holati'),
                      items: const [
                        DropdownMenuItem(
                          value: EquipmentStatus.active,
                          child: Text('Faol (ishga tayyor)'),
                        ),
                        DropdownMenuItem(
                          value: EquipmentStatus.reserve,
                          child: Text('Zaxirada'),
                        ),
                        DropdownMenuItem(
                          value: EquipmentStatus.writtenOff,
                          child: Text('Hisobdan chiqarilgan'),
                        ),
                      ],
                      onChanged: submitting
                          ? null
                          : (v) {
                              if (v != null) targetStatus = v;
                            },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: costCtrl,
                      enabled: !submitting,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Ta’mir xarajati (so‘m)',
                        hintText: '350000',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: notesCtrl,
                      enabled: !submitting,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Bajarilgan ishlar natijasi *',
                        hintText: 'Qaysi qism almashtirildi?',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Natijani kiriting'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
                child: const Text('Bekor qilish'),
              ),
              FilledButton(
                onPressed: submitting
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setState(() {
                          submitting = true;
                          error = null;
                        });
                        try {
                          await widget.controller.firestore.returnFromRepair(
                            actor: widget.controller.user!,
                            repair: repair,
                            equipment: matchingEq.first,
                            targetStatus: targetStatus,
                            resolutionNotes: notesCtrl.text,
                            cost: double.tryParse(costCtrl.text.trim()) ?? 0,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        } catch (e) {
                          setState(() {
                            submitting = false;
                            error = e.toString();
                          });
                        }
                      },
                child: const Text('Tasdiqlash'),
              ),
            ],
          ),
        );
      },
      );
    } finally {
      costCtrl.dispose();
      notesCtrl.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user!;
    final canManage =
        user.role == UserRole.admin || user.role == UserRole.responsible;
    final allRepairs = widget.controller.repairs;
    final filtered = _statusFilter == null
        ? allRepairs
        : allRepairs.where((r) => r.status == _statusFilter).toList();

    return Stack(
      children: [
        Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: SegmentedButton<RepairStatus?>(
                segments: const [
                  ButtonSegment(value: null, label: Text('Barchasi')),
                  ButtonSegment(
                    value: RepairStatus.open,
                    label: Text('Ta’mirda'),
                  ),
                  ButtonSegment(
                    value: RepairStatus.completed,
                    label: Text('Yakunlangan'),
                  ),
                ],
                selected: {_statusFilter},
                onSelectionChanged: (sel) =>
                    setState(() => _statusFilter = sel.first),
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE2E8F0)),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'Ta’mir yozuvlari topilmadi.',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 84),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final rep = filtered[index];
                        final sentDate = rep.sentAt.length >= 10
                            ? rep.sentAt.substring(0, 10)
                            : rep.sentAt;
                        final retDate = rep.returnedAt != null &&
                                rep.returnedAt!.length >= 10
                            ? rep.returnedAt!.substring(0, 10)
                            : null;
                        return SectionCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => EquipmentDetailScreen(
                                            controller: widget.controller,
                                            equipmentId: rep.equipmentId,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        rep.equipmentName,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ),
                                  ),
                                  StatusBadge.repair(rep.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${rep.inventoryNumber} · Ijrochi: ${rep.vendorOrTechnician} · Mas’ul: ${rep.sentByName}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                rep.issueDescription,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF334155),
                                ),
                              ),
                              if (rep.resolutionNotes != null &&
                                  rep.resolutionNotes!.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Natija: ${rep.resolutionNotes}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF047857),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Jo‘natilgan: $sentDate'
                                      '${retDate != null ? ' · Qaytarilgan: $retDate' : ''}'
                                      '${rep.cost != null && rep.cost! > 0 ? ' · ${rep.cost!.toStringAsFixed(0)} so‘m' : ''}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                  if (canManage &&
                                      rep.status == RepairStatus.open)
                                    TextButton.icon(
                                      onPressed: () => _showReturnDialog(rep),
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        size: 16,
                                        color: Color(0xFF047857),
                                      ),
                                      label: const Text(
                                        'Qaytarish',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF047857),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        if (canManage)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.extended(
              onPressed: () => showDispatchRepairDialog(
                context: context,
                controller: widget.controller,
              ),
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.build_outlined),
              label: const Text('Ta’mirga jo‘natish'),
            ),
          ),
      ],
    );
  }
}
