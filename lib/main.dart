import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'core/sync/sync_manager.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/services/tray_notif_service.dart';
import 'core/database/database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Windows/macOS/Linux SQLite ffi initialization
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Init desktop services
  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    await localNotifier.setup(
      appName: 'Rythmo',

      shortcutPolicy: ShortcutPolicy.ignore,
    );
    
    // Init launch at startup
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    launchAtStartup.setup(
      appName: packageInfo.appName,
      appPath: Platform.resolvedExecutable,
    );
  }

  runApp(
    const ProviderScope(
      child: FocusSyncApp(),
    ),
  );
}

class FocusSyncApp extends ConsumerStatefulWidget {
  const FocusSyncApp({super.key});

  @override
  ConsumerState<FocusSyncApp> createState() => _FocusSyncAppState();
}

class _FocusSyncAppState extends ConsumerState<FocusSyncApp> {
  @override
  void initState() {
    super.initState();
    // Initialize tray on first frame (Desktop only)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
        ref.read(trayServiceProvider).init();
      }
      _checkAutoSync();
    });
  }

  Future<void> _checkAutoSync() async {
    final prefs = await SharedPreferences.getInstance();
    final lastSyncStr = prefs.getString('last_sync_at');
    
    bool shouldSync = false;
    if (lastSyncStr == null) {
      shouldSync = true;
    } else {
      try {
        final lastSync = DateTime.parse(lastSyncStr);
        final diff = DateTime.now().difference(lastSync);
        if (diff.inHours >= 1) {
          shouldSync = true;
        }
      } catch (e) {
        shouldSync = true;
      }
    }

    if (shouldSync) {
      debugPrint('🔄 发现上次同步时间过久或不存在，正在自动同步...');
      ref.read(syncProvider).sync(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Rythmo',

      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.lightTheme, // Force light mode for now based on user preference
      themeMode: ThemeMode.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
