import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FocusModeService {
  static const _channel = MethodChannel('rythmo/dnd');

  FocusModeService();

  /// 开启专注模式 (勿扰)
  Future<void> enableFocusMode() async {
    if (!Platform.isAndroid) return;

    try {
      final isGranted = await _channel.invokeMethod<bool>('isPermissionGranted');
      if (isGranted == true) {
        await _channel.invokeMethod('enableDND');
        debugPrint('FocusModeService: Android DND enabled');
      } else {
        debugPrint('FocusModeService: Permission not granted, opening settings...');
        await _channel.invokeMethod('openPermissionSettings');
      }
    } catch (e) {
      debugPrint('FocusModeService: Error enabling focus mode: $e');
    }
  }

  /// 关闭专注模式 (恢复所有通知)
  Future<void> disableFocusMode() async {
    if (!Platform.isAndroid) return;

    try {
      await _channel.invokeMethod('disableDND');
      debugPrint('FocusModeService: Android DND disabled');
    } catch (e) {
      debugPrint('FocusModeService: Error disabling focus mode: $e');
    }
  }
}

final focusModeServiceProvider = Provider<FocusModeService>((ref) {
  return FocusModeService();
});
