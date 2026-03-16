import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SyncStatus {
  final bool isLoggedIn;
  final String? lastSyncAt;
  final bool isSyncing;

  SyncStatus({
    required this.isLoggedIn,
    this.lastSyncAt,
    this.isSyncing = false,
  });

  SyncStatus copyWith({
    bool? isLoggedIn,
    String? lastSyncAt,
    bool? isSyncing,
  }) {
    return SyncStatus(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}

class SyncStatusNotifier extends Notifier<SyncStatus> {
  @override
  SyncStatus build() {
    _init();
    return SyncStatus(isLoggedIn: false);
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    final lastSyncAt = prefs.getString('last_sync_at');
    state = SyncStatus(
      isLoggedIn: token != null,
      lastSyncAt: lastSyncAt,
      isSyncing: false,
    );
  }

  void updateSyncStatus({bool? isSyncing, String? lastSyncAt, bool? isLoggedIn}) {
    state = state.copyWith(
      isSyncing: isSyncing,
      lastSyncAt: lastSyncAt,
      isLoggedIn: isLoggedIn,
    );
  }

  Future<void> logout() async {
    state = state.copyWith(isLoggedIn: false, lastSyncAt: null, isSyncing: false);
  }
}

final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncStatus>(() {
  return SyncStatusNotifier();
});
