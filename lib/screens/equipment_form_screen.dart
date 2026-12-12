import 'package:flutter/material.dart';

import '../models/inventory_models.dart';
import '../state/app_controller.dart';
import '../widgets/status_badge.dart';

class EquipmentFormScreen extends StatefulWidget {
  const EquipmentFormScreen({
    super.key,
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final Equipment? existing;

  @override
  State<EquipmentFormScreen> createState() => _EquipmentFormScreenState();
}

class _EquipmentFormScreenState extends State<EquipmentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _invCtrl;
  late final TextEditingController _serialCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _purchaseCtrl;
  late final TextEditingController _warrantyCtrl;
  late final TextEditingController _notesCtrl;

  late String _typeId;
  late String _roomId;
  late String _responsibleUserId;
  late EquipmentStatus _status;
  late UsageStatus _usageStatus;

  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.existing != null;
  bool get _isResponsibleOnly =>
      widget.controller.user?.role == UserRole.responsible;

  @override
  void initState() {
    super.initState();
    final catalog = widget.controller.catalog;
    final eq = widget.existing;
    _invCtrl = TextEditingController(text: eq?.inventoryNumber ?? '');
    _serialCtrl = TextEditingController(text: eq?.serialNumber ?? '');
    _nameCtrl = TextEditingController(text: eq?.name ?? '');
    _purchaseCtrl = TextEditingController(
      text: eq?.purchaseDate ?? DateTime.now().toIso8601String().substring(0, 10),
    );
    _warrantyCtrl = TextEditingController(
      text: eq?.warrantyUntil ?? '2028-12-31',
    );
    _notesCtrl = TextEditingController(text: eq?.notes ?? '');

    _typeId = eq?.typeId ?? (catalog.types.isNotEmpty ? catalog.types.first.id : '');
    _roomId = eq?.roomId ?? (catalog.rooms.isNotEmpty ? catalog.rooms.first.id : '');
    _responsibleUserId = eq?.responsibleUserId ??
        (catalog.responsibles.isNotEmpty ? catalog.responsibles.first.id : '');
    _status = eq?.status ?? EquipmentStatus.active;
    _usageStatus = eq?.usageStatus ?? UsageStatus.inUse;
  }

  @override
  void dispose() {
    _invCtrl.dispose();
    _serialCtrl.dispose();
    _nameCtrl.dispose();
    _purchaseCtrl.dispose();
    _warrantyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final user = widget.controller.user!;
      if (_isEdit) {
        await widget.controller.firestore.updateEquipment(
          actor: user,
          current: widget.existing!,
          inventoryNumber: _invCtrl.text,
          name: _nameCtrl.text,
          serialNumber: _serialCtrl.text,
          typeId: _typeId,
          roomId: _roomId,
          responsibleUserId: _responsibleUserId,
          status: _status,
          usageStatus: _usageStatus,
          purchaseDate: _purchaseCtrl.text,
          warrantyUntil: _warrantyCtrl.text,
          notes: _notesCtrl.text,
        );
      } else {
        await widget.controller.firestore.createEquipment(
          actor: user,
          inventoryNumber: _invCtrl.text,
          name: _nameCtrl.text,
          serialNumber: _serialCtrl.text,
          typeId: _typeId,
          roomId: _roomId,
          responsibleUserId: _responsibleUserId,
          status: _status,
          usageStatus: _usageStatus,
          purchaseDate: _purchaseCtrl.text,
          warrantyUntil: _warrantyCtrl.text,
          notes: _notesCtrl.text,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.controller.catalog;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(_isEdit ? 'Jihozni tahrirlash' : 'Yangi jihoz qo‘shish'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_isResponsibleOnly) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Text(
                        'Mas’ul shaxs sifatida siz faqat jihozning holati, foydalanish darajasi va izohini yangilashingiz mumkin.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1E40AF),
                        ),
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                    ),
                  ],
                  TextFormField(
                    controller: _invCtrl,
                    enabled: !_isResponsibleOnly && !_saving,
                    decoration: const InputDecoration(
                      labelText: 'Inventar raqami *',
                      hintText: 'INV-2026-015',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Inventar raqamini kiriting'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _serialCtrl,
                    enabled: !_isResponsibleOnly && !_saving,
                    decoration: const InputDecoration(
                      labelText: 'Seriya raqami',
                      hintText: 'SN-123456',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameCtrl,
                    enabled: !_isResponsibleOnly && !_saving,
                    decoration: const InputDecoration(
                      labelText: 'Jihoz nomi va modeli *',
                      hintText: 'Masalan: Dell Latitude 5540',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Jihoz nomini kiriting'
                        : null,
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: catalog.types.any((t) => t.id == _typeId)
                        ? _typeId
                        : null,
                    decoration: const InputDecoration(labelText: 'Jihoz turi *'),
                    items: catalog.types
                        .map(
                          (t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(t.name),
                          ),
                        )
                        .toList(),
                    onChanged: _isResponsibleOnly || _saving
                        ? null
                        : (v) {
                            if (v != null) setState(() => _typeId = v);
                          },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: catalog.rooms.any((r) => r.id == _roomId)
                        ? _roomId
                        : null,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Xona / Joylashuv *'),
                    items: catalog.rooms
                        .map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              r.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _isResponsibleOnly || _saving
                        ? null
                        : (v) {
                            if (v != null) setState(() => _roomId = v);
                          },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: catalog.responsibles
                            .any((u) => u.id == _responsibleUserId)
                        ? _responsibleUserId
                        : null,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Mas’ul shaxs *'),
                    items: catalog.responsibles
                        .map(
                          (u) => DropdownMenuItem(
                            value: u.id,
                            child: Text(
                              '${u.fullName} (${u.department})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _isResponsibleOnly || _saving
                        ? null
                        : (v) {
                            if (v != null) {
                              setState(() => _responsibleUserId = v);
                            }
                          },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<EquipmentStatus>(
                    initialValue: _status,
                    decoration:
                        const InputDecoration(labelText: 'Texnik holati *'),
                    items: EquipmentStatus.values
                        .map(
                          (st) => DropdownMenuItem(
                            value: st,
                            child: Text(st.label),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (v) {
                            if (v != null) setState(() => _status = v);
                          },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<UsageStatus>(
                    initialValue: _usageStatus,
                    decoration: const InputDecoration(
                      labelText: 'Foydalanish holati *',
                    ),
                    items: UsageStatus.values
                        .map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text(u.label),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (v) {
                            if (v != null) setState(() => _usageStatus = v);
                          },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _purchaseCtrl,
                          enabled: !_isResponsibleOnly && !_saving,
                          decoration: const InputDecoration(
                            labelText: 'Xarid sanasi',
                            hintText: 'YYYY-MM-DD',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _warrantyCtrl,
                          enabled: !_isResponsibleOnly && !_saving,
                          decoration: const InputDecoration(
                            labelText: 'Kafolat muddati',
                            hintText: 'YYYY-MM-DD',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _notesCtrl,
                    enabled: !_saving,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Izoh',
                      hintText: 'Jihoz haqida qo‘shimcha ma’lumot...',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(_isEdit ? 'Saqlash' : 'Qo‘shish'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
