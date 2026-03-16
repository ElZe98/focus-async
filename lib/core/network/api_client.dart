import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static const String _baseUrl = 'http://106.53.46.147:18375'; 
  final Dio _dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  ApiClient() {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('jwt_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
    ));
  }

  // 登录并保存 Token
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });
      final data = response.data as Map<String, dynamic>;
      if (data.containsKey('token')) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('jwt_token', data['token']);
        await prefs.setString('user_id', data['userId'].toString());
      }
      return data;
    } catch (e) {
      rethrow;
    }
  }

  // Pull 同步
  Future<Map<String, dynamic>> pull(String? lastSyncAt) async {
    try {
      final response = await _dio.get('/sync/pull', queryParameters: {
        if (lastSyncAt != null) 'lastSyncAt': lastSyncAt,
      });
      return response.data as Map<String, dynamic>;
    } catch (e) {
      rethrow;
    }
  }

  // Push 同步
  Future<void> push(
    List<Map<String, dynamic>> records, 
    List<Map<String, dynamic>> tasks, {
    List<Map<String, dynamic>>? tags,
    List<Map<String, dynamic>>? taskTags,
    List<Map<String, dynamic>>? habits,
    List<Map<String, dynamic>>? habitLogs,
  }) async {
    try {
      await _dio.post('/sync/push', data: {
        'records': records,
        'tasks': tasks,
        'tags': tags ?? [],
        'taskTags': taskTags ?? [],
        'habits': habits ?? [],
        'habitLogs': habitLogs ?? [],
      });
    } catch (e) {
      rethrow;
    }
  }

  // 退出登录
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');
    await prefs.remove('user_id');
  }
}
