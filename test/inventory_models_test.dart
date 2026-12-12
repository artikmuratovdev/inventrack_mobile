import 'package:flutter_test/flutter_test.dart';
import 'package:inventrack_mobile/models/inventory_models.dart';
import 'package:inventrack_mobile/services/firestore_service.dart';

void main() {
  group('Password hashing compatibility', () {
    test('matches InvenTrack-Frontend server/store.ts SHA-256 hash', () {
      // Expected sha256('inventrack-salt-v1:password123')
      expect(
        FirestoreService.hashPassword('password123'),
        equals(
          '7c6dcd737273aabf096894e7b6cb41deb5a45674175d267dde23a5a40283082a',
        ),
      );
    });
  });

  group('Firestore model mapping', () {
    test('Equipment roundtrip preserves fields', () {
      final raw = <String, dynamic>{
        'id': 'eq-1001',
        'inventoryNumber': 'INV-2026-001',
        'name': 'MacBook Pro 14 M3 Pro',
        'serialNumber': 'C02YM41KJG5H',
        'typeId': 'type-laptop',
        'roomId': 'room-304',
        'responsibleUserId': 'u-resp-1',
        'status': 'ACTIVE',
        'usageStatus': 'IN_USE',
        'purchaseDate': '2025-03-14',
        'warrantyUntil': '2028-03-14',
        'notes': 'Asosiy noutbuk',
        'updatedAt': '2026-11-12T10:20:00.000Z',
      };

      final eq = Equipment.fromMap(raw);
      expect(eq.status, EquipmentStatus.active);
      expect(eq.usageStatus, UsageStatus.inUse);
      expect(eq.toMap(), equals(raw));
    });

    test('AppUser and RepairRecord parse roles and statuses', () {
      final user = AppUser.fromMap({
        'id': 'u-admin',
        'fullName': 'G‘olibjon Karimov',
        'email': 'admin@inventrack.uz',
        'role': 'ADMIN',
        'department': 'IT',
        'active': true,
        'createdAt': '2026-01-10T09:00:00.000Z',
      });
      expect(user.role, UserRole.admin);

      final repair = RepairRecord.fromMap({
        'id': 'rep-201',
        'equipmentId': 'eq-1004',
        'equipmentName': 'Lenovo ThinkPad T14 Gen 4',
        'inventoryNumber': 'INV-2026-004',
        'sentById': 'u-resp-1',
        'sentByName': 'Nurmuhammad Tursunov',
        'vendorOrTechnician': 'TechnoService',
        'issueDescription': 'Batareya muammosi',
        'status': 'OPEN',
        'sentAt': '2026-11-15T11:15:00.000Z',
        'cost': 450000,
      });
      expect(repair.status, RepairStatus.open);
      expect(repair.cost, 450000.0);
    });
  });
}
