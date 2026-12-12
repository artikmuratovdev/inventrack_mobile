import 'package:flutter/material.dart';

enum UserRole {
  admin('ADMIN', 'Administrator'),
  responsible('RESPONSIBLE', 'Mas’ul shaxs'),
  employee('EMPLOYEE', 'Xodim');

  const UserRole(this.code, this.label);
  final String code;
  final String label;

  static UserRole fromCode(String? value) {
    return UserRole.values.firstWhere(
      (e) => e.code == value,
      orElse: () => UserRole.employee,
    );
  }
}

enum EquipmentStatus {
  active('ACTIVE', 'Faol'),
  inRepair('IN_REPAIR', 'Ta’mirda'),
  reserve('RESERVE', 'Zaxirada'),
  writtenOff('WRITTEN_OFF', 'Hisobdan chiqarilgan');

  const EquipmentStatus(this.code, this.label);
  final String code;
  final String label;

  static EquipmentStatus fromCode(String? value) {
    return EquipmentStatus.values.firstWhere(
      (e) => e.code == value,
      orElse: () => EquipmentStatus.active,
    );
  }

  Color get backgroundColor {
    switch (this) {
      case EquipmentStatus.active:
        return const Color(0xFFECFDF5);
      case EquipmentStatus.inRepair:
        return const Color(0xFFFFFBEB);
      case EquipmentStatus.reserve:
        return const Color(0xFFEFF6FF);
      case EquipmentStatus.writtenOff:
        return const Color(0xFFF1F5F9);
    }
  }

  Color get textColor {
    switch (this) {
      case EquipmentStatus.active:
        return const Color(0xFF047857);
      case EquipmentStatus.inRepair:
        return const Color(0xFFB45309);
      case EquipmentStatus.reserve:
        return const Color(0xFF1D4ED8);
      case EquipmentStatus.writtenOff:
        return const Color(0xFF475569);
    }
  }

  Color get borderColor {
    switch (this) {
      case EquipmentStatus.active:
        return const Color(0xFFA7F3D0);
      case EquipmentStatus.inRepair:
        return const Color(0xFFFDE68A);
      case EquipmentStatus.reserve:
        return const Color(0xFFBFDBFE);
      case EquipmentStatus.writtenOff:
        return const Color(0xFFCBD5E1);
    }
  }
}

enum UsageStatus {
  inUse('IN_USE', 'Foydalanilmoqda'),
  idle('IDLE', 'Bo‘sh turibdi'),
  shared('SHARED', 'Umumiy foydalanishda');

  const UsageStatus(this.code, this.label);
  final String code;
  final String label;

  static UsageStatus fromCode(String? value) {
    return UsageStatus.values.firstWhere(
      (e) => e.code == value,
      orElse: () => UsageStatus.inUse,
    );
  }
}

enum RepairStatus {
  open('OPEN', 'Ta’mirda'),
  completed('COMPLETED', 'Yakunlangan');

  const RepairStatus(this.code, this.label);
  final String code;
  final String label;

  static RepairStatus fromCode(String? value) {
    return RepairStatus.values.firstWhere(
      (e) => e.code == value,
      orElse: () => RepairStatus.open,
    );
  }

  Color get backgroundColor =>
      this == RepairStatus.open ? const Color(0xFFFFFBEB) : const Color(0xFFECFDF5);

  Color get textColor =>
      this == RepairStatus.open ? const Color(0xFFB45309) : const Color(0xFF047857);

  Color get borderColor =>
      this == RepairStatus.open ? const Color(0xFFFDE68A) : const Color(0xFFA7F3D0);
}

class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.department,
    required this.active,
    required this.createdAt,
    this.passwordHash = '',
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String department;
  final bool active;
  final String createdAt;
  final String passwordHash;

  factory AppUser.fromMap(Map<String, dynamic> map, {String? docId}) {
    return AppUser(
      id: (map['id'] as String?) ?? docId ?? '',
      fullName: (map['fullName'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      role: UserRole.fromCode(map['role'] as String?),
      department: (map['department'] as String?) ?? '',
      active: (map['active'] as bool?) ?? true,
      createdAt: (map['createdAt'] as String?) ?? '',
      passwordHash: (map['passwordHash'] as String?) ?? '',
    );
  }
}

class EquipmentTypeRef {
  const EquipmentTypeRef({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  factory EquipmentTypeRef.fromMap(Map<String, dynamic> map, {String? docId}) {
    return EquipmentTypeRef(
      id: (map['id'] as String?) ?? docId ?? '',
      name: (map['name'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
      };
}

class RoomRef {
  const RoomRef({
    required this.id,
    required this.code,
    required this.name,
    required this.floor,
  });

  final String id;
  final String code;
  final String name;
  final String floor;

  String get label => '$code-xona · $name';

  factory RoomRef.fromMap(Map<String, dynamic> map, {String? docId}) {
    return RoomRef(
      id: (map['id'] as String?) ?? docId ?? '',
      code: (map['code'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      floor: (map['floor'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'code': code,
        'name': name,
        'floor': floor,
      };
}

class Equipment {
  const Equipment({
    required this.id,
    required this.inventoryNumber,
    required this.name,
    required this.serialNumber,
    required this.typeId,
    required this.roomId,
    required this.responsibleUserId,
    required this.status,
    required this.usageStatus,
    required this.purchaseDate,
    required this.warrantyUntil,
    required this.notes,
    required this.updatedAt,
  });

  final String id;
  final String inventoryNumber;
  final String name;
  final String serialNumber;
  final String typeId;
  final String roomId;
  final String responsibleUserId;
  final EquipmentStatus status;
  final UsageStatus usageStatus;
  final String purchaseDate;
  final String warrantyUntil;
  final String notes;
  final String updatedAt;

  factory Equipment.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Equipment(
      id: (map['id'] as String?) ?? docId ?? '',
      inventoryNumber: (map['inventoryNumber'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      serialNumber: (map['serialNumber'] as String?) ?? '—',
      typeId: (map['typeId'] as String?) ?? '',
      roomId: (map['roomId'] as String?) ?? '',
      responsibleUserId: (map['responsibleUserId'] as String?) ?? '',
      status: EquipmentStatus.fromCode(map['status'] as String?),
      usageStatus: UsageStatus.fromCode(map['usageStatus'] as String?),
      purchaseDate: (map['purchaseDate'] as String?) ?? '',
      warrantyUntil: (map['warrantyUntil'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      updatedAt: (map['updatedAt'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'inventoryNumber': inventoryNumber,
        'name': name,
        'serialNumber': serialNumber,
        'typeId': typeId,
        'roomId': roomId,
        'responsibleUserId': responsibleUserId,
        'status': status.code,
        'usageStatus': usageStatus.code,
        'purchaseDate': purchaseDate,
        'warrantyUntil': warrantyUntil,
        'notes': notes,
        'updatedAt': updatedAt,
      };

  Equipment copyWith({
    String? inventoryNumber,
    String? name,
    String? serialNumber,
    String? typeId,
    String? roomId,
    String? responsibleUserId,
    EquipmentStatus? status,
    UsageStatus? usageStatus,
    String? purchaseDate,
    String? warrantyUntil,
    String? notes,
    String? updatedAt,
  }) {
    return Equipment(
      id: id,
      inventoryNumber: inventoryNumber ?? this.inventoryNumber,
      name: name ?? this.name,
      serialNumber: serialNumber ?? this.serialNumber,
      typeId: typeId ?? this.typeId,
      roomId: roomId ?? this.roomId,
      responsibleUserId: responsibleUserId ?? this.responsibleUserId,
      status: status ?? this.status,
      usageStatus: usageStatus ?? this.usageStatus,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      warrantyUntil: warrantyUntil ?? this.warrantyUntil,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class EquipmentHistoryItem {
  const EquipmentHistoryItem({
    required this.id,
    required this.equipmentId,
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.changes,
    required this.createdAt,
  });

  final String id;
  final String equipmentId;
  final String actorId;
  final String actorName;
  final String action;
  final String changes;
  final String createdAt;

  factory EquipmentHistoryItem.fromMap(Map<String, dynamic> map, {String? docId}) {
    return EquipmentHistoryItem(
      id: (map['id'] as String?) ?? docId ?? '',
      equipmentId: (map['equipmentId'] as String?) ?? '',
      actorId: (map['actorId'] as String?) ?? '',
      actorName: (map['actorName'] as String?) ?? '',
      action: (map['action'] as String?) ?? '',
      changes: (map['changes'] as String?) ?? '',
      createdAt: (map['createdAt'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'equipmentId': equipmentId,
        'actorId': actorId,
        'actorName': actorName,
        'action': action,
        'changes': changes,
        'createdAt': createdAt,
      };
}

class RepairRecord {
  const RepairRecord({
    required this.id,
    required this.equipmentId,
    required this.equipmentName,
    required this.inventoryNumber,
    required this.sentById,
    required this.sentByName,
    required this.vendorOrTechnician,
    required this.issueDescription,
    required this.status,
    required this.sentAt,
    this.returnedAt,
    this.resolutionNotes,
    this.cost,
  });

  final String id;
  final String equipmentId;
  final String equipmentName;
  final String inventoryNumber;
  final String sentById;
  final String sentByName;
  final String vendorOrTechnician;
  final String issueDescription;
  final RepairStatus status;
  final String sentAt;
  final String? returnedAt;
  final String? resolutionNotes;
  final double? cost;

  factory RepairRecord.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawCost = map['cost'];
    return RepairRecord(
      id: (map['id'] as String?) ?? docId ?? '',
      equipmentId: (map['equipmentId'] as String?) ?? '',
      equipmentName: (map['equipmentName'] as String?) ?? '',
      inventoryNumber: (map['inventoryNumber'] as String?) ?? '',
      sentById: (map['sentById'] as String?) ?? '',
      sentByName: (map['sentByName'] as String?) ?? '',
      vendorOrTechnician: (map['vendorOrTechnician'] as String?) ?? '',
      issueDescription: (map['issueDescription'] as String?) ?? '',
      status: RepairStatus.fromCode(map['status'] as String?),
      sentAt: (map['sentAt'] as String?) ?? '',
      returnedAt: map['returnedAt'] as String?,
      resolutionNotes: map['resolutionNotes'] as String?,
      cost: rawCost is num ? rawCost.toDouble() : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'equipmentId': equipmentId,
        'equipmentName': equipmentName,
        'inventoryNumber': inventoryNumber,
        'sentById': sentById,
        'sentByName': sentByName,
        'vendorOrTechnician': vendorOrTechnician,
        'issueDescription': issueDescription,
        'status': status.code,
        'sentAt': sentAt,
        if (returnedAt != null) 'returnedAt': returnedAt,
        if (resolutionNotes != null) 'resolutionNotes': resolutionNotes,
        if (cost != null) 'cost': cost,
      };
}

class ReferenceCatalog {
  const ReferenceCatalog({
    required this.types,
    required this.rooms,
    required this.users,
  });

  final List<EquipmentTypeRef> types;
  final List<RoomRef> rooms;
  final List<AppUser> users;

  String typeName(String typeId) {
    for (final t in types) {
      if (t.id == typeId) return t.name;
    }
    return 'Noma’lum tur';
  }

  String roomLabel(String roomId) {
    for (final r in rooms) {
      if (r.id == roomId) return r.label;
    }
    return 'Noma’lum xona';
  }

  String userName(String userId) {
    for (final u in users) {
      if (u.id == userId) return u.fullName;
    }
    return 'Biriktirilmagan';
  }

  List<AppUser> get responsibles => users
      .where(
        (u) =>
            u.active &&
            (u.role == UserRole.responsible || u.role == UserRole.admin),
      )
      .toList();
}
