import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/sync/sync_manager.dart';
import '../../../../core/network/api_client.dart';

class SyncStatusBadge extends ConsumerStatefulWidget {
  const SyncStatusBadge({super.key});

  @override
  ConsumerState<SyncStatusBadge> createState() => _SyncStatusBadgeState();
}

class _SyncStatusBadgeState extends ConsumerState<SyncStatusBadge> {
  bool _isLogined = false;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    if (mounted) {
      setState(() => _isLogined = token != null);
    }
  }

  Future<void> _handleSync() async {
    if (!_isLogined) {
      _showLoginDialog();
      return;
    }

    setState(() => _isSyncing = true);
    try {
      await ref.read(syncProvider).sync(force: true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已同步至云端')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('同步失败: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _showLoginDialog() {
    final emailController = TextEditingController(text: 'kako@example.com');
    final passwordController = TextEditingController(text: '123456');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('连接至 Focus Sync 云端'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: '邮箱'),
            ),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(labelText: '密码'),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          ElevatedButton(
            onPressed: () async {
              try {
                final apiClient = ApiClient();
                await apiClient.login(emailController.text, passwordController.text);
                if (context.mounted) {
                  Navigator.pop(context);
                  _checkLoginStatus();
                  _handleSync();
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('登录失败: $e')));
                }
              }
            },
            child: const Text('登录并同步'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            _isLogined ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
            color: _isLogined ? Colors.green : Colors.grey,
            size: 20,
          ),
          if (_isSyncing)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orange),
            ),
        ],
      ),
      onPressed: _isSyncing ? null : _handleSync,
      tooltip: _isLogined ? '云端已连接 - 点击同步' : '点击连接云端',
    );
  }
}
