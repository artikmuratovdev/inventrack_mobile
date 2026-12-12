import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventrack_mobile/models/inventory_models.dart';
import 'package:inventrack_mobile/services/firestore_service.dart';
import 'package:inventrack_mobile/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFirestoreService implements FirestoreService {
  final typesController = StreamController<List<EquipmentTypeRef>>.broadcast();
  final roomsController = StreamController<List<RoomRef>>.broadcast();
  final usersController = StreamController<List<AppUser>>.broadcast();
  final equipmentController = StreamController<List<Equipment>>.broadcast();
  final repairsController = StreamController<List<RepairRecord>>.broadcast();
  final historyController =
      StreamController<List<EquipmentHistoryItem>>.broadcast();

  static const demoAdmin = AppUser(
    id: 'u-admin',
    fullName: 'Test Admin',
    email: 'admin@inventrack.uz',
    role: UserRole.admin,
    department: 'IT',
    active: true,
    createdAt: '2026-01-01T00:00:00.000Z',
  );

  @override
  Future<AppUser> login({
    required String email,
    required String password,
  }) async =>
      demoAdmin;

  @override
  Future<AppUser?> getUserById(String userId) async =>
      userId == demoAdmin.id ? demoAdmin : null;

  @override
  Stream<List<EquipmentTypeRef>> watchTypes() => typesController.stream;

  @override
  Stream<List<RoomRef>> watchRooms() => roomsController.stream;

  @override
  Stream<List<AppUser>> watchUsers() => usersController.stream;

  @override
  Stream<List<Equipment>> watchEquipmentForUser(AppUser user) =>
      equipmentController.stream;

  @override
  Stream<List<RepairRecord>> watchRepairs() => repairsController.stream;

  @override
  Stream<List<EquipmentHistoryItem>> watchRecentHistory({int limit = 100}) =>
      historyController.stream;

  Future<void> dispose() async {
    await typesController.close();
    await roomsController.close();
    await usersController.close();
    await equipmentController.close();
    await repairsController.close();
    await historyController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('login keeps all 6 Firestore stream listeners active and receives data',
      () async {
    final fake = _FakeFirestoreService();
    final controller = AppController(firestore: fake);

    await controller.login('admin@inventrack.uz', 'password123');
    // Allow microtasks to drain (previously _cancelStreams cancelled 5 streams).
    await Future<void>.delayed(Duration.zero);

    expect(fake.typesController.hasListener, isTrue);
    expect(fake.roomsController.hasListener, isTrue);
    expect(fake.usersController.hasListener, isTrue);
    expect(fake.equipmentController.hasListener, isTrue);
    expect(fake.repairsController.hasListener, isTrue);
    expect(fake.historyController.hasListener, isTrue);

    fake.typesController.add(const [
      EquipmentTypeRef(id: 'type-laptop', name: 'Noutbuk'),
    ]);
    fake.roomsController.add(const [
      RoomRef(id: 'room-101', code: '101', name: 'Kabinet', floor: '1'),
    ]);
    fake.usersController.add(const [_FakeFirestoreService.demoAdmin]);
    fake.equipmentController.add(const [
      Equipment(
        id: 'eq-1001',
        inventoryNumber: 'INV-2026-001',
        name: 'MacBook Pro',
        serialNumber: 'SN1',
        typeId: 'type-laptop',
        roomId: 'room-101',
        responsibleUserId: 'u-admin',
        status: EquipmentStatus.active,
        usageStatus: UsageStatus.inUse,
        purchaseDate: '2026-01-01',
        warrantyUntil: '2028-01-01',
        notes: '',
        updatedAt: '2026-01-01T00:00:00.000Z',
      ),
    ]);
    fake.repairsController.add(const [
      RepairRecord(
        id: 'rep-1',
        equipmentId: 'eq-1001',
        equipmentName: 'MacBook Pro',
        inventoryNumber: 'INV-2026-001',
        sentById: 'u-admin',
        sentByName: 'Test Admin',
        vendorOrTechnician: 'Service',
        issueDescription: 'Test',
        status: RepairStatus.open,
        sentAt: '2026-01-02T00:00:00.000Z',
      ),
    ]);
    fake.historyController.add(const [
      EquipmentHistoryItem(
        id: 'hist-1',
        equipmentId: 'eq-1001',
        actorId: 'u-admin',
        actorName: 'Test Admin',
        action: 'Created',
        changes: 'Init',
        createdAt: '2026-01-01T00:00:00.000Z',
      ),
    ]);

    await Future<void>.delayed(Duration.zero);

    expect(controller.catalog.types, hasLength(1));
    expect(controller.catalog.rooms, hasLength(1));
    expect(controller.catalog.users, hasLength(1));
    expect(controller.equipment, hasLength(1));
    expect(controller.repairs, hasLength(1));
    expect(controller.recentHistory, hasLength(1));

    await controller.logout();
    expect(fake.equipmentController.hasListener, isFalse);
    expect(controller.equipment, isEmpty);
    expect(controller.catalog.types, isEmpty);

    controller.dispose();
    await fake.dispose();
  });
}
