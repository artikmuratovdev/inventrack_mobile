import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/inventory_models.dart';
import '../services/firestore_service.dart';

class AppController extends ChangeNotifier {
  AppController({required this.firestore});

  static const _sessionUserKey = 'inventrack_user_id';

  final FirestoreService firestore;

  AppUser? _user;
  bool _restoring = true;

  List<EquipmentTypeRef> _types = const [];
  List<RoomRef> _rooms = const [];
  List<AppUser> _users = const [];
  List<Equipment> _equipment = const [];
  List<RepairRecord> _repairs = const [];
  List<EquipmentHistoryItem> _history = const [];

  StreamSubscription<List<EquipmentTypeRef>>? _typesSub;
  StreamSubscription<List<RoomRef>>? _roomsSub;
  StreamSubscription<List<AppUser>>? _usersSub;
  StreamSubscription<List<Equipment>>? _eqSub;
  StreamSubscription<List<RepairRecord>>? _repSub;
  StreamSubscription<List<EquipmentHistoryItem>>? _histSub;

  String? _streamError;

  AppUser? get user => _user;
  bool get restoring => _restoring;
  String? get streamError => _streamError;

  ReferenceCatalog get catalog => ReferenceCatalog(
        types: _types,
        rooms: _rooms,
        users: _users,
      );

  List<Equipment> get equipment => _equipment;
  List<RepairRecord> get repairs {
    final visibleIds = _equipment.map((e) => e.id).toSet();
    return _repairs.where((r) => visibleIds.contains(r.equipmentId)).toList();
  }

  List<EquipmentHistoryItem> get recentHistory {
    final visibleIds = _equipment.map((e) => e.id).toSet();
    return _history.where((h) => visibleIds.contains(h.equipmentId)).toList();
  }

  Future<void> restoreSession() async {
    _restoring = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString(_sessionUserKey);
      if (savedId != null && savedId.isNotEmpty) {
        final found = await firestore.getUserById(savedId);
        if (found != null) {
          _user = found;
          await _startStreams(found);
        } else {
          await prefs.remove(_sessionUserKey);
        }
      }
    } catch (e) {
      _streamError = e.toString();
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  Future<void> login(String email, String password) async {
    final loggedIn = await firestore.login(email: email, password: password);
    _user = loggedIn;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionUserKey, loggedIn.id);
    await _startStreams(loggedIn);
    notifyListeners();
  }

  Future<void> logout() async {
    await _cancelStreams();
    _user = null;
    _types = const [];
    _rooms = const [];
    _users = const [];
    _equipment = const [];
    _repairs = const [];
    _history = const [];
    _streamError = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserKey);
    notifyListeners();
  }

  Future<void> _startStreams(AppUser activeUser) async {
    await _cancelStreams();
    if (_user?.id != activeUser.id) return;
    _streamError = null;

    _typesSub = firestore.watchTypes().listen(
      (data) {
        _types = data;
        notifyListeners();
      },
      onError: _onStreamError,
    );
    _roomsSub = firestore.watchRooms().listen(
      (data) {
        _rooms = data;
        notifyListeners();
      },
      onError: _onStreamError,
    );
    _usersSub = firestore.watchUsers().listen(
      (data) {
        _users = data;
        notifyListeners();
      },
      onError: _onStreamError,
    );
    _eqSub = firestore.watchEquipmentForUser(activeUser).listen(
      (data) {
        _equipment = data;
        notifyListeners();
      },
      onError: _onStreamError,
    );
    _repSub = firestore.watchRepairs().listen(
      (data) {
        _repairs = data;
        notifyListeners();
      },
      onError: _onStreamError,
    );
    _histSub = firestore.watchRecentHistory().listen(
      (data) {
        _history = data;
        notifyListeners();
      },
      onError: _onStreamError,
    );
  }

  void _onStreamError(Object error) {
    _streamError = error.toString();
    notifyListeners();
  }

  Future<void> _cancelStreams() async {
    final subs = <StreamSubscription<dynamic>?>[
      _typesSub,
      _roomsSub,
      _usersSub,
      _eqSub,
      _repSub,
      _histSub,
    ];
    _typesSub = null;
    _roomsSub = null;
    _usersSub = null;
    _eqSub = null;
    _repSub = null;
    _histSub = null;

    await Future.wait(
      subs.whereType<StreamSubscription<dynamic>>().map((s) => s.cancel()),
    );
  }

  @override
  void dispose() {
    _cancelStreams();
    super.dispose();
  }
}
