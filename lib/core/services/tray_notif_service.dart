import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_notifier/local_notifier.dart';
import 'package:tray_manager/tray_manager.dart';

import '../../../features/timer/providers/timer_provider.dart';

class TrayAndNotifService with TrayListener {
  final Ref _ref;
  TimerState? _lastStatus;

  TrayAndNotifService(this._ref);

  Future<void> init() async {
    // Init tray
    trayManager.addListener(this);

    await trayManager.setIcon('assets/tray_icon.png');
    await trayManager.setTitle('◎');
    await _updateMenu();
  }

  Future<void> _updateMenu() async {
    final state = _ref.read(focusTimerProvider);
    final isRunning = state.status == TimerState.running;

    await trayManager.setContextMenu(Menu(
      items: [
        MenuItem(
          label: isRunning ? '⏸  Pause' : '▶  Start Focus',
          key: isRunning ? 'pause' : 'start',
        ),
        MenuItem.separator(),
        MenuItem(label: '⏹  Reset', key: 'reset'),
        MenuItem.separator(),
        MenuItem(label: 'Open Window', key: 'open'),
        MenuItem(label: 'Quit', key: 'quit'),
      ],
    ));
  }

  void updateTray() {
    final state = _ref.read(focusTimerProvider);
    final isRunning = state.status == TimerState.running;
    final remaining = _formatTime(state.remainingSeconds);

    final title = isRunning ? remaining : '◎';
    trayManager.setTitle(title);

    // Only recreate context menu if the actual timer status changed
    if (_lastStatus != state.status) {
      _lastStatus = state.status;
      _updateMenu();
    }
  }

  Future<void> showCompletionNotif({bool isRest = false}) async {
    final notif = LocalNotification(
      title: isRest ? '☕ Rest complete, ready to focus!' : '✅ Focus session complete!',
      body: isRest ? 'Your break is over. Let\'s get back to it.' : 'Great work! Take a short break.',
    );
    await notif.show();
  }

  @override
  void onTrayIconMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    final notifier = _ref.read(focusTimerProvider.notifier);
    switch (menuItem.key) {
      case 'start':
        notifier.start();
      case 'pause':
        notifier.pause();
      case 'reset':
        notifier.reset();
      case 'quit':
        // Simple app exit
        // ignore: avoid_dynamic_calls
        trayManager.destroy();
    }
    updateTray();
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void dispose() {
    trayManager.removeListener(this);
  }
}

final trayServiceProvider = Provider<TrayAndNotifService>((ref) {
  final service = TrayAndNotifService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});
