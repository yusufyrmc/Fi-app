import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/user_model.dart';

class AuthService {
  static const String _keyCurrentUser = 'fisapp_current_user_v1';
  static const String _keyRegisteredUsers = 'fisapp_registered_users_v1';

  // Giriş Yapmış Kullanıcıyı Al
  static Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keyCurrentUser);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      return UserModel.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // E-posta ve Şifre ile Kayıt Ol
  static Future<({bool success, String? error, UserModel? user})> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return (success: false, error: 'Lütfen geçerli bir e-posta adresi girin.', user: null);
    }
    if (name.trim().length < 2) {
      return (success: false, error: 'Lütfen adınızı ve soyadınızı eksiksiz girin.', user: null);
    }
    if (password.length < 6) {
      return (success: false, error: 'Şifreniz en az 6 karakter olmalıdır.', user: null);
    }

    final prefs = await SharedPreferences.getInstance();
    final usersMap = await _getRegisteredUsersMap(prefs);

    if (usersMap.containsKey(cleanEmail)) {
      return (success: false, error: 'Bu e-posta adresi ile zaten bir hesap bulunmaktadır.', user: null);
    }

    const uuid = Uuid();
    final newUser = UserModel(
      id: uuid.v4(),
      name: name.trim(),
      email: cleanEmail,
      createdAt: DateTime.now(),
    );

    // Kullanıcıyı ve şifresini kaydet
    usersMap[cleanEmail] = {
      'user': newUser.toJson(),
      'password': password,
    };
    await prefs.setString(_keyRegisteredUsers, jsonEncode(usersMap));

    // Oturumu aç
    await prefs.setString(_keyCurrentUser, jsonEncode(newUser.toJson()));
    return (success: true, error: null, user: newUser);
  }

  // E-posta ve Şifre ile Giriş Yap
  static Future<({bool success, String? error, UserModel? user})> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final usersMap = await _getRegisteredUsersMap(prefs);

    if (!usersMap.containsKey(cleanEmail)) {
      // Demo hesabı otomatik kabul et
      if (cleanEmail == 'demo@fisapp.com') {
        return await quickDemoLogin();
      }
      return (success: false, error: 'Bu e-posta adresine ait hesap bulunamadı.', user: null);
    }

    final userData = usersMap[cleanEmail] as Map<String, dynamic>;
    final savedPassword = userData['password'] as String;

    if (savedPassword != password) {
      return (success: false, error: 'Şifreniz hatalı. Lütfen kontrol edip tekrar deneyin.', user: null);
    }

    final user = UserModel.fromJson(userData['user'] as Map<String, dynamic>);
    await prefs.setString(_keyCurrentUser, jsonEncode(user.toJson()));
    return (success: true, error: null, user: user);
  }

  // Hızlı Demo Girişi (Tek tıkla test)
  static Future<({bool success, String? error, UserModel? user})> quickDemoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final demoUser = UserModel(
      id: 'demo-user-1',
      name: 'Yusuf Demir',
      email: 'demo@fisapp.com',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    );
    await prefs.setString(_keyCurrentUser, jsonEncode(demoUser.toJson()));
    return (success: true, error: null, user: demoUser);
  }

  // Çıkış Yap
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCurrentUser);
  }

  static Future<Map<String, dynamic>> _getRegisteredUsersMap(SharedPreferences prefs) async {
    final jsonStr = prefs.getString(_keyRegisteredUsers);
    if (jsonStr == null || jsonStr.isEmpty) return {};
    try {
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }
}
