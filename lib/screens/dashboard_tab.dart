import 'package:flutter/material.dart';

import '../models/inventory_models.dart';
import '../state/app_controller.dart';
import '../widgets/status_badge.dart';
import 'equipment_detail_screen.dart';

class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.controller,
    required this.onSelectStatusFilter,
    required this.onOpenRepairs,
  });

  final AppController controller;
  final void Function(EquipmentStatus status) onSelectStatusFilter;
  final VoidCallback onOpenRepairs;

  @override
  Widget build(BuildContext context) {
    final user = controller.user!;
    final items = controller.equipment;
    final total = items.length;
    final activeCount =
        items.where((e) => e.status == EquipmentStatus.active).length;
    final inRepairCount =
        items.where((e) => e.status == EquipmentStatus.inRepair).length;
    final reserveCount =
        items.where((e) => e.status == EquipmentStatus.reserve).length;
    final writtenOffCount =
        items.where((e) => e.status == EquipmentStatus.writtenOff).length;

    final openRepairs = controller.repairs
        .where((r) => r.status == RepairStatus.open)
        .take(5)
        .toList();
    final recentHistory = controller.recentHistory.take(6).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (controller.streamError != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Text(
              'Firestore xatoligi: ${controller.streamError}',
              style: const TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
            ),
          ),
        ],
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _KpiCard(
              title: 'Jami jihozlar',
              value: '$total',
              subtitle: user.role == UserRole.responsible
                  ? 'Sizga biriktirilgan'
                  : 'Umumiy reyestr',
              valueColor: const Color(0xFF0F172A),
            ),
            _KpiCard(
              title: 'Faol',
              value: '$activeCount',
              subtitle: 'Ishchi holatda',
              valueColor: const Color(0xFF047857),
              onTap: () => onSelectStatusFilter(EquipmentStatus.active),
            ),
            _KpiCard(
              title: 'Ta’mirda',
              value: '$inRepairCount',
              subtitle: 'Servis nazoratida',
              valueColor: const Color(0xFFB45309),
              onTap: () => onSelectStatusFilter(EquipmentStatus.inRepair),
            ),
            _KpiCard(
              title: 'Zaxira va boshqa',
              value: '${reserveCount + writtenOffCount}',
              subtitle: 'Zaxira: $reserveCount · Chiq.: $writtenOffCount',
              valueColor: const Color(0xFF334155),
              onTap: () => onSelectStatusFilter(EquipmentStatus.reserve),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Holat bo‘yicha taqsimot',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 12),
              ...EquipmentStatus.values.map((st) {
                final count = items.where((e) => e.status == st).length;
                final ratio = total == 0 ? 0.0 : count / total;
                return InkWell(
                  onTap: () => onSelectStatusFilter(st),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              st.label,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF334155),
                              ),
                            ),
                            Text(
                              '$count ta',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 7,
                            backgroundColor: const Color(0xFFF1F5F9),
                            valueColor: AlwaysStoppedAnimation(st.textColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Ochiq ta’mirlar',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenRepairs,
                    child: const Text('Barchasi'),
                  ),
                ],
              ),
              if (openRepairs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Hozirda ta’mirda turgan jihoz yo‘q.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                )
              else
                ...openRepairs.map(
                  (rep) => InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EquipmentDetailScreen(
                          controller: controller,
                          equipmentId: rep.equipmentId,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  rep.equipmentName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              StatusBadge.repair(rep.status),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${rep.inventoryNumber} · ${rep.vendorOrTechnician}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'So‘nggi o‘zgarishlar',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 10),
              if (recentHistory.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Hozircha harakatlar tarixi bo‘sh.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                )
              else
                ...recentHistory.map((h) {
                  final dateText =
                      h.createdAt.length >= 10 ? h.createdAt.substring(0, 10) : h.createdAt;
                  return InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EquipmentDetailScreen(
                          controller: controller,
                          equipmentId: h.equipmentId,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  h.action,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              Text(
                                dateText,
                                style: const TextStyle(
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
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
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
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.valueColor,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final Color valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SectionCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
