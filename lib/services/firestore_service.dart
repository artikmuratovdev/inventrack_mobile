import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

import '../models/inventory_models.dart';

class FirestoreException implements Exception {
  FirestoreException(this.message);
  final String message;

  @override
  String toString() => message;
}

class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _typesRef =>
      _db.collection('types');
  CollectionReference<Map<String, dynamic>> get _roomsRef =>
      _db.collection('rooms');
  CollectionReference<Map<String, dynamic>> get _equipmentRef =>
      _db.collection('equipment');
  CollectionReference<Map<String, dynamic>> get _historyRef =>
      _db.collection('history');
  CollectionReference<Map<String, dynamic>> get _repairsRef =>
      _db.collection('repairs');

  /// Matches `hashPassword` in InvenTrack-Frontend/server/store.ts.
  static String hashPassword(String password) {
    const salt = 'inventrack-salt-v1';
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  Future<AppUser> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || password.isEmpty) {
      throw FirestoreException('Email va parolni kiriting.');
    }

    final snap = await _usersRef
        .where('email', isEqualTo: normalizedEmail)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) {
      throw FirestoreException('Email yoki parol noto‘g‘ri.');
    }

    final doc = snap.docs.first;
    final user = AppUser.fromMap(doc.data(), docId: doc.id);
    if (user.passwordHash != hashPassword(password)) {
      throw FirestoreException('Email yoki parol noto‘g‘ri.');
    }
    if (!user.active) {
      throw FirestoreException(
        'Hisobingiz faol emas. Administratorga murojaat qiling.',
      );
    }
    return user;
  }

  Future<AppUser?> getUserById(String userId) async {
    final doc = await _usersRef.doc(userId).get();
    if (!doc.exists || doc.data() == null) return null;
    final user = AppUser.fromMap(doc.data()!, docId: doc.id);
    return user.active ? user : null;
  }

  Stream<List<EquipmentTypeRef>> watchTypes() {
    return _typesRef.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => EquipmentTypeRef.fromMap(d.data(), docId: d.id))
          .toList();
      list.sort((a, b) => a.name.compareTo(b.name));
      return list;
    });
  }

  Stream<List<RoomRef>> watchRooms() {
    return _roomsRef.snapshots().map((snap) {
      final list =
          snap.docs.map((d) => RoomRef.fromMap(d.data(), docId: d.id)).toList();
      list.sort((a, b) => a.code.compareTo(b.code));
      return list;
    });
  }

  Stream<List<AppUser>> watchUsers() {
    return _usersRef.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AppUser.fromMap(d.data(), docId: d.id))
          .toList();
      list.sort((a, b) => a.fullName.compareTo(b.fullName));
      return list;
    });
  }

  Stream<List<Equipment>> watchEquipmentForUser(AppUser user) {
    final Query<Map<String, dynamic>> query = user.role == UserRole.responsible
        ? _equipmentRef.where('responsibleUserId', isEqualTo: user.id)
        : _equipmentRef;

    return query.snapshots().map((snap) {
      final list = snap.docs
          .map((d) => Equipment.fromMap(d.data(), docId: d.id))
          .toList();
      list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return list;
    });
  }

  Stream<Equipment?> watchEquipmentById(String equipmentId) {
    return _equipmentRef.doc(equipmentId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return Equipment.fromMap(doc.data()!, docId: doc.id);
    });
  }

  Stream<List<EquipmentHistoryItem>> watchHistoryForEquipment(
    String equipmentId,
  ) {
    return _historyRef
        .where('equipmentId', isEqualTo: equipmentId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => EquipmentHistoryItem.fromMap(d.data(), docId: d.id))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<EquipmentHistoryItem>> watchRecentHistory({int limit = 100}) {
    return _historyRef
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => EquipmentHistoryItem.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Stream<List<RepairRecord>> watchRepairs() {
    return _repairsRef
        .orderBy('sentAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => RepairRecord.fromMap(d.data(), docId: d.id))
              .toList(),
        );
  }

  Stream<List<RepairRecord>> watchRepairsForEquipment(String equipmentId) {
    return _repairsRef
        .where('equipmentId', isEqualTo: equipmentId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => RepairRecord.fromMap(d.data(), docId: d.id))
          .toList();
      list.sort((a, b) => b.sentAt.compareTo(a.sentAt));
      return list;
    });
  }

  /// Resolves a QR code payload (URL like .../equipment/eq-1001, raw id, or inventoryNumber).
  Future<Equipment?> findEquipmentByQrOrCode(
    String rawValue, {
    required AppUser currentUser,
  }) async {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return null;

    String candidateId = trimmed;
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final eqIndex = uri.pathSegments.indexOf('equipment');
      if (eqIndex != -1 && eqIndex + 1 < uri.pathSegments.length) {
        candidateId = uri.pathSegments[eqIndex + 1];
      } else {
        candidateId = uri.pathSegments.last;
      }
    }

    Equipment? found;
    final byId = await _equipmentRef.doc(candidateId).get();
    if (byId.exists && byId.data() != null) {
      found = Equipment.fromMap(byId.data()!, docId: byId.id);
    }

    if (found == null) {
      final byInv = await _equipmentRef
          .where('inventoryNumber', isEqualTo: trimmed.toUpperCase())
          .limit(1)
          .get();
      if (byInv.docs.isNotEmpty) {
        found = Equipment.fromMap(
          byInv.docs.first.data(),
          docId: byInv.docs.first.id,
        );
      }
    }

    if (found == null) {
      final allSnap = await _equipmentRef.get();
      final lower = trimmed.toLowerCase();
      for (final d in allSnap.docs) {
        final item = Equipment.fromMap(d.data(), docId: d.id);
        if (item.inventoryNumber.toLowerCase() == lower ||
            item.serialNumber.toLowerCase() == lower ||
            item.id.toLowerCase() == lower) {
          found = item;
          break;
        }
      }
    }

    if (found == null) return null;

    if (currentUser.role == UserRole.responsible &&
        found.responsibleUserId != currentUser.id) {
      throw FirestoreException(
        'Siz faqat o‘zingizga biriktirilgan jihozlarni ko‘ra olasiz.',
      );
    }
    return found;
  }

  Future<Equipment> createEquipment({
    required AppUser actor,
    required String inventoryNumber,
    required String name,
    required String serialNumber,
    required String typeId,
    required String roomId,
    required String responsibleUserId,
    required EquipmentStatus status,
    required UsageStatus usageStatus,
    required String purchaseDate,
    required String warrantyUntil,
    required String notes,
  }) async {
    if (actor.role != UserRole.admin) {
      throw FirestoreException('Faqat administrator yangi jihoz qo‘sha oladi.');
    }
    final cleanInv = inventoryNumber.trim();
    final cleanName = name.trim();
    if (cleanInv.isEmpty ||
        cleanName.isEmpty ||
        typeId.isEmpty ||
        roomId.isEmpty ||
        responsibleUserId.isEmpty) {
      throw FirestoreException('Majburiy maydonlar to‘ldirilishi shart.');
    }

    final existing = await _equipmentRef.get();
    final duplicate = existing.docs.any((d) {
      final inv = (d.data()['inventoryNumber'] as String?) ?? '';
      return inv.toLowerCase() == cleanInv.toLowerCase();
    });
    if (duplicate) {
      throw FirestoreException('Bu inventar raqami allaqachon mavjud.');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final newEq = Equipment(
      id: 'eq-${DateTime.now().millisecondsSinceEpoch}',
      inventoryNumber: cleanInv,
      name: cleanName,
      serialNumber: serialNumber.trim().isEmpty ? '—' : serialNumber.trim(),
      typeId: typeId,
      roomId: roomId,
      responsibleUserId: responsibleUserId,
      status: status,
      usageStatus: usageStatus,
      purchaseDate: purchaseDate.trim().isEmpty ? now.substring(0, 10) : purchaseDate.trim(),
      warrantyUntil: warrantyUntil.trim().isEmpty ? '2028-12-31' : warrantyUntil.trim(),
      notes: notes.trim(),
      updatedAt: now,
    );

    final historyItem = _buildHistory(
      equipmentId: newEq.id,
      actor: actor,
      action: 'Yangi jihoz qo‘shildi',
      changes: 'Inventar: $cleanInv · Holat: ${status.label}',
      createdAt: now,
    );

    final batch = _db.batch();
    batch.set(_equipmentRef.doc(newEq.id), newEq.toMap(), SetOptions(merge: true));
    batch.set(_historyRef.doc(historyItem.id), historyItem.toMap(), SetOptions(merge: true));
    await batch.commit();

    return newEq;
  }

  Future<Equipment> updateEquipment({
    required AppUser actor,
    required Equipment current,
    String? inventoryNumber,
    String? name,
    String? serialNumber,
    String? typeId,
    String? roomId,
    String? responsibleUserId,
    required EquipmentStatus status,
    required UsageStatus usageStatus,
    String? purchaseDate,
    String? warrantyUntil,
    required String notes,
  }) async {
    if (actor.role == UserRole.employee) {
      throw FirestoreException('Bu amal uchun ruxsatingiz yetarli emas.');
    }
    if (actor.role == UserRole.responsible &&
        current.responsibleUserId != actor.id) {
      throw FirestoreException(
        'Siz faqat o‘zingizga biriktirilgan jihozlarni tahrirlashingiz mumkin.',
      );
    }

    final diffs = <String>[];
    if (status != current.status) {
      diffs.add('Holat: ${current.status.label} → ${status.label}');
    }
    if (usageStatus != current.usageStatus) {
      diffs.add(
        'Foydalanish: ${current.usageStatus.label} → ${usageStatus.label}',
      );
    }
    final cleanNotes = notes.trim();
    if (cleanNotes != current.notes) {
      diffs.add('Izoh yangilandi');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    late final Equipment updated;

    if (actor.role == UserRole.responsible) {
      updated = current.copyWith(
        status: status,
        usageStatus: usageStatus,
        notes: cleanNotes,
        updatedAt: now,
      );
    } else {
      final cleanName = (name ?? current.name).trim();
      final cleanInv = (inventoryNumber ?? current.inventoryNumber).trim();
      if (cleanName.isEmpty || cleanInv.isEmpty) {
        throw FirestoreException('Nomi va inventar raqami bo‘sh bo‘lmasligi kerak.');
      }
      if (cleanName != current.name) {
        diffs.add('Nomi: ${current.name} → $cleanName');
      }
      if (roomId != null && roomId != current.roomId) {
        diffs.add('Xona o‘zgartirildi');
      }
      if (responsibleUserId != null &&
          responsibleUserId != current.responsibleUserId) {
        diffs.add('Mas’ul shaxs almashtirildi');
      }
      updated = current.copyWith(
        name: cleanName,
        inventoryNumber: cleanInv,
        serialNumber: serialNumber?.trim() ?? current.serialNumber,
        typeId: typeId ?? current.typeId,
        roomId: roomId ?? current.roomId,
        responsibleUserId: responsibleUserId ?? current.responsibleUserId,
        status: status,
        usageStatus: usageStatus,
        purchaseDate: purchaseDate ?? current.purchaseDate,
        warrantyUntil: warrantyUntil ?? current.warrantyUntil,
        notes: cleanNotes,
        updatedAt: now,
      );
    }

    final historyItem = _buildHistory(
      equipmentId: updated.id,
      actor: actor,
      action: 'Jihoz ma’lumotlari yangilandi',
      changes: diffs.isNotEmpty ? diffs.join(' · ') : 'Saqlash tasdiqlandi',
      createdAt: now,
    );

    final batch = _db.batch();
    batch.set(_equipmentRef.doc(updated.id), updated.toMap(), SetOptions(merge: true));
    batch.set(_historyRef.doc(historyItem.id), historyItem.toMap(), SetOptions(merge: true));
    await batch.commit();

    return updated;
  }

  Future<void> deleteEquipment({
    required AppUser actor,
    required String equipmentId,
  }) async {
    if (actor.role != UserRole.admin) {
      throw FirestoreException('Faqat administrator jihozni o‘chira oladi.');
    }
    await _equipmentRef.doc(equipmentId).delete();
  }

  Future<RepairRecord> dispatchToRepair({
    required AppUser actor,
    required Equipment equipment,
    required String vendorOrTechnician,
    required String issueDescription,
  }) async {
    if (actor.role == UserRole.employee) {
      throw FirestoreException('Bu amal uchun ruxsatingiz yetarli emas.');
    }
    if (actor.role == UserRole.responsible &&
        equipment.responsibleUserId != actor.id) {
      throw FirestoreException(
        'Faqat o‘zingizga biriktirilgan jihozni ta’mirga yubora olasiz.',
      );
    }
    if (equipment.status == EquipmentStatus.inRepair) {
      throw FirestoreException('Bu jihoz allaqachon ta’mirda.');
    }
    final cleanVendor = vendorOrTechnician.trim();
    final cleanIssue = issueDescription.trim();
    if (cleanVendor.isEmpty || cleanIssue.isEmpty) {
      throw FirestoreException(
        'Ustaxona/ijrochi va nosozlik tavsifini kiriting.',
      );
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final updatedEq = equipment.copyWith(
      status: EquipmentStatus.inRepair,
      updatedAt: now,
    );
    final repair = RepairRecord(
      id: 'rep-${DateTime.now().millisecondsSinceEpoch}',
      equipmentId: equipment.id,
      equipmentName: equipment.name,
      inventoryNumber: equipment.inventoryNumber,
      sentById: actor.id,
      sentByName: actor.fullName,
      vendorOrTechnician: cleanVendor,
      issueDescription: cleanIssue,
      status: RepairStatus.open,
      sentAt: now,
    );
    final historyItem = _buildHistory(
      equipmentId: equipment.id,
      actor: actor,
      action: 'Ta’mirga jo‘natildi',
      changes:
          'Holat: ${equipment.status.label} → Ta’mirda · Ijrochi: $cleanVendor',
      createdAt: now,
    );

    final batch = _db.batch();
    batch.set(_equipmentRef.doc(updatedEq.id), updatedEq.toMap(), SetOptions(merge: true));
    batch.set(_repairsRef.doc(repair.id), repair.toMap(), SetOptions(merge: true));
    batch.set(_historyRef.doc(historyItem.id), historyItem.toMap(), SetOptions(merge: true));
    await batch.commit();

    return repair;
  }

  Future<void> returnFromRepair({
    required AppUser actor,
    required RepairRecord repair,
    required Equipment equipment,
    required EquipmentStatus targetStatus,
    required String resolutionNotes,
    required double cost,
  }) async {
    if (actor.role == UserRole.employee) {
      throw FirestoreException('Bu amal uchun ruxsatingiz yetarli emas.');
    }
    if (actor.role == UserRole.responsible &&
        equipment.responsibleUserId != actor.id) {
      throw FirestoreException(
        'Faqat o‘zingizga biriktirilgan jihozni ta’mirdan qaytara olasiz.',
      );
    }
    if (repair.status == RepairStatus.completed) {
      throw FirestoreException('Bu ta’mir allaqachon yakunlangan.');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final safeStatus = (targetStatus == EquipmentStatus.reserve ||
            targetStatus == EquipmentStatus.writtenOff)
        ? targetStatus
        : EquipmentStatus.active;
    final cleanNotes = resolutionNotes.trim().isEmpty
        ? 'Ta’mir muvaffaqiyatli yakunlandi.'
        : resolutionNotes.trim();
    final safeCost = max(0.0, cost);

    final updatedRepair = RepairRecord(
      id: repair.id,
      equipmentId: repair.equipmentId,
      equipmentName: repair.equipmentName,
      inventoryNumber: repair.inventoryNumber,
      sentById: repair.sentById,
      sentByName: repair.sentByName,
      vendorOrTechnician: repair.vendorOrTechnician,
      issueDescription: repair.issueDescription,
      status: RepairStatus.completed,
      sentAt: repair.sentAt,
      returnedAt: now,
      resolutionNotes: cleanNotes,
      cost: safeCost,
    );

    final updatedEq = equipment.copyWith(
      status: safeStatus,
      updatedAt: now,
    );

    final historyItem = _buildHistory(
      equipmentId: equipment.id,
      actor: actor,
      action: 'Ta’mirdan qaytarildi',
      changes:
          'Holat: Ta’mirda → ${safeStatus.label} · Xarajat: ${safeCost.toStringAsFixed(0)} so‘m',
      createdAt: now,
    );

    final batch = _db.batch();
    batch.set(_repairsRef.doc(updatedRepair.id), updatedRepair.toMap(), SetOptions(merge: true));
    batch.set(_equipmentRef.doc(updatedEq.id), updatedEq.toMap(), SetOptions(merge: true));
    batch.set(_historyRef.doc(historyItem.id), historyItem.toMap(), SetOptions(merge: true));
    await batch.commit();
  }

  EquipmentHistoryItem _buildHistory({
    required String equipmentId,
    required AppUser actor,
    required String action,
    required String changes,
    required String createdAt,
  }) {
    final suffix = Random().nextInt(9000) + 1000;
    return EquipmentHistoryItem(
      id: 'hist-${DateTime.now().millisecondsSinceEpoch}-$suffix',
      equipmentId: equipmentId,
      actorId: actor.id,
      actorName: actor.fullName,
      action: action,
      changes: changes,
      createdAt: createdAt,
    );
  }
}
