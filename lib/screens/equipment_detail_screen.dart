import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/inventory_models.dart';
import '../state/app_controller.dart';
import '../widgets/status_badge.dart';
import 'equipment_form_screen.dart';
import 'repairs_tab.dart';

class EquipmentDetailScreen extends StatefulWidget {
  const EquipmentDetailScreen({
    super.key,
    required this.controller,
    required this.equipmentId,
  });

  final AppController controller;
  final String equipmentId;

  @override
  State<EquipmentDetailScreen> createState() => _EquipmentDetailScreenState();
}

class _EquipmentDetailScreenState extends State<EquipmentDetailScreen> {
  bool _deleting = false;

  Future<void> _confirmDelete(Equipment eq) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jihozni o‘chirish'),
        content: Text(
          '${eq.inventoryNumber} (${eq.name}) reyestrdan butunlay o‘chirilsinmi?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('O‘chirish'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    try {
      await widget.controller.firestore.deleteEquipment(
        actor: widget.controller.user!,
        equipmentId: eq.id,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
      setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.user!;
    final catalog = widget.controller.catalog;
    final firestore = widget.controller.firestore;

    return StreamBuilder<Equipment?>(
      stream: firestore.watchEquipmentById(widget.equipmentId),
      builder: (context, eqSnap) {
        final eq = eqSnap.data;
        final canModify = eq != null &&
            (user.role == UserRole.admin ||
                (user.role == UserRole.responsible &&
                    eq.responsibleUserId == user.id));

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: Text(
              eq != null ? '${eq.inventoryNumber} · Jihoz kartasi' : 'Jihoz kartasi',
            ),
            actions: [
              if (canModify)
                IconButton(
                  tooltip: 'Tahrirlash',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EquipmentFormScreen(
                        controller: widget.controller,
                        existing: eq,
                      ),
                    ),
                  ),
                ),
              if (user.role == UserRole.admin && eq != null && !_deleting)
                IconButton(
                  tooltip: 'O‘chirish',
                  icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                  onPressed: () => _confirmDelete(eq),
                ),
            ],
          ),
          body: eqSnap.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : eq == null
                  ? const Center(
                      child: Text(
                        'Jihoz topilmadi yoki o‘chirilgan.',
                        style: TextStyle(color: Color(0xFF64748B)),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        SectionCard(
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
                                          '${eq.inventoryNumber} · S/N: ${eq.serialNumber}',
                                          style: const TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 12,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          eq.name,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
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
                              const SizedBox(height: 16),
                              const Divider(height: 1, color: Color(0xFFF1F5F9)),
                              const SizedBox(height: 14),
                              _DetailRow(
                                label: 'Jihoz turi',
                                value: catalog.typeName(eq.typeId),
                              ),
                              _DetailRow(
                                label: 'Joylashgan xona',
                                value: catalog.roomLabel(eq.roomId),
                              ),
                              _DetailRow(
                                label: 'Mas’ul xodim',
                                value: catalog.userName(eq.responsibleUserId),
                              ),
                              _DetailRow(
                                label: 'Foydalanish holati',
                                value: eq.usageStatus.label,
                              ),
                              _DetailRow(
                                label: 'Xarid qilingan sana',
                                value: eq.purchaseDate,
                                mono: true,
                              ),
                              _DetailRow(
                                label: 'Kafolat muddati',
                                value: eq.warrantyUntil,
                                mono: true,
                              ),
                              if (eq.notes.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                const Text(
                                  'Izoh',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  eq.notes,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                              ],
                              if (canModify &&
                                  eq.status != EquipmentStatus.inRepair &&
                                  eq.status != EquipmentStatus.writtenOff) ...[
                                const SizedBox(height: 16),
                                OutlinedButton.icon(
                                  onPressed: () => showDispatchRepairDialog(
                                    context: context,
                                    controller: widget.controller,
                                    preselectedEquipment: eq,
                                  ),
                                  icon: const Icon(
                                    Icons.build_outlined,
                                    size: 18,
                                    color: Color(0xFFB45309),
                                  ),
                                  label: const Text(
                                    'Ta’mirga jo‘natish',
                                    style: TextStyle(color: Color(0xFFB45309)),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: const Color(0xFFFFFBEB),
                                    side: const BorderSide(
                                      color: Color(0xFFFDE68A),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        SectionCard(
                          child: Column(
                            children: [
                              const Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Inventar QR kodi',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    QrImageView(
                                      data: 'https://inventrack.uz/equipment/${eq.id}',
                                      version: QrVersions.auto,
                                      size: 156,
                                      backgroundColor: Colors.white,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      eq.inventoryNumber,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        StreamBuilder<List<EquipmentHistoryItem>>(
                          stream: firestore.watchHistoryForEquipment(eq.id),
                          builder: (context, histSnap) {
                            final history = histSnap.data ?? const [];
                            return SectionCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'O‘zgarishlar tarixi',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (history.isEmpty)
                                    const Text(
                                      'Hozircha tarix yozuvlari mavjud emas.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF64748B),
                                      ),
                                    )
                                  else
                                    ...history.map((h) {
                                      final dateStr = h.createdAt.length >= 16
                                          ? h.createdAt
                                              .substring(0, 16)
                                              .replaceFirst('T', ' ')
                                          : h.createdAt;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    h.action,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Color(0xFF0F172A),
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  dateStr,
                                                  style: const TextStyle(
                                                    fontFamily: 'monospace',
                                                    fontSize: 11,
                                                    color: Color(0xFF64748B),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              h.changes,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF475569),
                                              ),
                                            ),
                                            Text(
                                              'Bajaruvchi: ${h.actorName}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        StreamBuilder<List<RepairRecord>>(
                          stream: firestore.watchRepairsForEquipment(eq.id),
                          builder: (context, repSnap) {
                            final repairs = repSnap.data ?? const [];
                            return SectionCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Ta’mir tarixi',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (repairs.isEmpty)
                                    const Text(
                                      'Bu jihoz hali ta’mirga yuborilmagan.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Color(0xFF64748B),
                                      ),
                                    )
                                  else
                                    ...repairs.map(
                                      (r) => Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    r.vendorOrTechnician,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                                StatusBadge.repair(r.status),
                                              ],
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              r.issueDescription,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF475569),
                                              ),
                                            ),
                                            Text(
                                              'Yuborilgan: ${r.sentAt.length >= 10 ? r.sentAt.substring(0, 10) : r.sentAt}'
                                              '${r.returnedAt != null && r.returnedAt!.length >= 10 ? ' · Qaytarilgan: ${r.returnedAt!.substring(0, 10)}' : ''}'
                                              '${r.cost != null && r.cost! > 0 ? ' · Xarajat: ${r.cost!.toStringAsFixed(0)} so‘m' : ''}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                fontFamily: mono ? 'monospace' : null,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
