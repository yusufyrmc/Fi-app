import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../config/supabase_config.dart';
import '../models/user_model.dart';
import 'storage_service.dart';

class SupabaseAuthService {
  static const String _keyCachedUser = 'fisapp_cached_user_v1';

  // Ek paket gerektirmeyen deterministik şifre özeti
  static String _hashPassword(String password) {
    final bytes = utf8.encode('fisapp_2026_salt::$password');
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 << 5) + h2 + b) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}_${bytes.length}';
  }

  // Giriş Yapmış Kullanıcıyı Kontrol Et
  static Future<UserModel?> getCurrentUser() async {
    if (SupabaseConfig.isInitialized) {
      final session = SupabaseConfig.client.auth.currentSession;
      final supaUser = SupabaseConfig.client.auth.currentUser;

      if (session != null && supaUser != null) {
        final name = (supaUser.userMetadata?['full_name'] as String?) ??
            supaUser.email?.split('@').first ??
            'Kullanıcı';

        final user = UserModel(
          id: supaUser.id,
          name: name,
          email: supaUser.email ?? '',
          createdAt: DateTime.tryParse(supaUser.createdAt) ?? DateTime.now(),
        );

        await _cacheUser(user);
        return user;
      }
    }

    // Yerel önbellekten getir
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keyCachedUser);
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final cached = UserModel.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);
        // Eski hatalı fallback ('user-...') oturumlarını temizle
        if (cached.id.startsWith('user-')) {
          await prefs.remove(_keyCachedUser);
          return null;
        }
        return cached;
      } catch (_) {}
    }

    return null;
  }

  // Supabase ile Kayıt Ol (Auth + user_profiles garantili kayıt)
  static Future<({bool success, String? error, UserModel? user})> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = fullName.trim();

    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return (success: false, error: 'Lütfen geçerli bir e-posta adresi girin.', user: null);
    }
    if (cleanName.length < 2) {
      return (success: false, error: 'Lütfen adınızı ve soyadınızı girin.', user: null);
    }
    if (password.length < 6) {
      return (success: false, error: 'Şifreniz en az 6 karakter olmalıdır.', user: null);
    }

    if (!SupabaseConfig.isInitialized) {
      return (
        success: false,
        error: 'Supabase bağlantısı başlatılamadı. İnternet bağlantınızı kontrol edin.',
        user: null
      );
    }

    // 1. Önce bu e-posta user_profiles tablosunda var mı kontrol et
    try {
      final existing = await SupabaseConfig.client
          .from('user_profiles')
          .select('id')
          .eq('email', cleanEmail)
          .maybeSingle();

      if (existing != null) {
        return (
          success: false,
          error: 'Bu e-posta adresiyle zaten kayıtlı bir kullanıcı var. Giriş Yap sekmesini kullanın.',
          user: null,
        );
      }
    } on PostgrestException catch (e) {
      return (success: false, error: _translateDbError(e), user: null);
    } catch (e) {
      return (success: false, error: 'Supabase bağlantı hatası: $e', user: null);
    }

    // 2. Supabase Auth üzerinden kayıt dene (rate limit veya onay maili takılsa da devam edeceğiz)
    String userId = const Uuid().v4();
    try {
      final AuthResponse res = await SupabaseConfig.client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'full_name': cleanName},
      );
      if (res.user != null) {
        userId = res.user!.id;
      }
    } on AuthException catch (e) {
      final lower = e.message.toLowerCase();
      if (lower.contains('already registered') || lower.contains('email already')) {
        return (
          success: false,
          error: 'Bu e-posta adresiyle zaten kayıtlı bir hesap var. Lütfen Giriş Yap sekmesinden giriş yapın.',
          user: null,
        );
      }
      // Rate limit veya email confirm hatalarında bloke olmayıp user_profiles üzerinden devam ediyoruz
    } catch (_) {
      // Ağ veya auth hatasında user_profiles kaydı denenir
    }

    // 3. Kullanıcı profilini Supabase user_profiles tablosuna kaydet
    final passwordHash = _hashPassword(password);
    try {
      await SupabaseConfig.client.from('user_profiles').upsert({
        'id': userId,
        'full_name': cleanName,
        'email': cleanEmail,
        'password_hash': passwordHash,
        'monthly_budget': 25000.0,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } on PostgrestException catch (e) {
      return (success: false, error: _translateDbError(e), user: null);
    } catch (e) {
      return (success: false, error: 'Profil Supabase\'e kaydedilemedi: $e', user: null);
    }

    final appUser = UserModel(
      id: userId,
      name: cleanName,
      email: cleanEmail,
      createdAt: DateTime.now(),
    );

    await StorageService.setMonthlyBudget(25000.0, userId: userId);
    await _cacheUser(appUser);
    return (success: true, error: null, user: appUser);
  }

  // Supabase ile Giriş Yap (Auth veya user_profiles doğrulamalı)
  static Future<({bool success, String? error, UserModel? user})> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return (success: false, error: 'Lütfen geçerli bir e-posta adresi girin.', user: null);
    }
    if (password.isEmpty) {
      return (success: false, error: 'Lütfen şifrenizi girin.', user: null);
    }

    // Hızlı demo girişi kontrolü
    if (cleanEmail == 'demo@fisapp.com' && password == '123456') {
      return await quickDemoLogin();
    }

    if (!SupabaseConfig.isInitialized) {
      return (
        success: false,
        error: 'Supabase bağlantısı kurulamadı. İnternetinizi kontrol edin.',
        user: null
      );
    }

    // 1. Profil tablosundan mevcut kaydı kontrol et
    Map<String, dynamic>? profileRow;
    try {
      profileRow = await SupabaseConfig.client
          .from('user_profiles')
          .select('id, full_name, email, password_hash, monthly_budget')
          .eq('email', cleanEmail)
          .maybeSingle();
    } on PostgrestException catch (e) {
      return (success: false, error: _translateDbError(e), user: null);
    } catch (e) {
      return (success: false, error: 'Supabase bağlantı hatası: $e', user: null);
    }

    // 2. Supabase Auth ile giriş dene
    String? authErrorMsg;
    try {
      final AuthResponse res = await SupabaseConfig.client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );

      final user = res.user;
      if (user != null) {
        final effectiveId = (profileRow != null && profileRow['id'] != null)
            ? profileRow['id'] as String
            : user.id;

        String fullName = (profileRow?['full_name'] as String?) ??
            (user.userMetadata?['full_name'] as String?) ??
            cleanEmail.split('@').first;
        if (fullName.isEmpty) fullName = cleanEmail.split('@').first;

        final budget = (profileRow?['monthly_budget'] as num?)?.toDouble() ?? 25000.0;
        await StorageService.setMonthlyBudget(budget, userId: effectiveId);

        // Profil yoksa oluştur
        if (profileRow == null) {
          try {
            await SupabaseConfig.client.from('user_profiles').upsert({
              'id': effectiveId,
              'full_name': fullName,
              'email': cleanEmail,
              'password_hash': _hashPassword(password),
              'monthly_budget': budget,
              'updated_at': DateTime.now().toIso8601String(),
            });
          } catch (_) {}
        }

        final appUser = UserModel(
          id: effectiveId,
          name: fullName,
          email: cleanEmail,
          createdAt: DateTime.tryParse(user.createdAt) ?? DateTime.now(),
        );
        await _cacheUser(appUser);
        return (success: true, error: null, user: appUser);
      }
    } on AuthException catch (e) {
      authErrorMsg = e.message;
    } catch (e) {
      authErrorMsg = e.toString();
    }

    // 3. Auth e-posta onayı veya rate limit nedeniyle reddettiyse, user_profiles tablosundan şifre doğrula
    if (profileRow != null) {
      final storedHash = (profileRow['password_hash'] as String?) ?? '';
      final inputHash = _hashPassword(password);

      if (storedHash.isNotEmpty && storedHash == inputHash) {
        final userId = profileRow['id'] as String;
        final fullName = (profileRow['full_name'] as String?) ?? cleanEmail.split('@').first;
        final budget = (profileRow['monthly_budget'] as num?)?.toDouble() ?? 25000.0;
        await StorageService.setMonthlyBudget(budget, userId: userId);

        final appUser = UserModel(
          id: userId,
          name: fullName,
          email: cleanEmail,
          createdAt: DateTime.now(),
        );
        await _cacheUser(appUser);
        return (success: true, error: null, user: appUser);
      }

      if (storedHash.isEmpty && (authErrorMsg?.toLowerCase().contains('not confirmed') ?? false)) {
        return (
          success: false,
          error: 'Bu hesap için e-posta onayı bekleniyor. Lütfen yeni bir hesap oluşturun veya e-postanızı onaylayın.',
          user: null,
        );
      }

      return (
        success: false,
        error: 'E-posta adresiniz veya şifreniz hatalı. Lütfen kontrol edin.',
        user: null,
      );
    }

    if (authErrorMsg != null) {
      return (success: false, error: _translateAuthError(authErrorMsg), user: null);
    }

    return (
      success: false,
      error: 'Bu e-posta ile kayıtlı hesap bulunamadı. Lütfen Kayıt Ol sekmesinden hesap oluşturun.',
      user: null,
    );
  }

  // Şifre Sıfırlama E-postası Gönder
  static Future<({bool success, String? error})> resetPassword(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (!SupabaseConfig.isInitialized) {
      return (success: false, error: 'Supabase bağlantısı kurulamadı.');
    }
    try {
      await SupabaseConfig.client.auth.resetPasswordForEmail(cleanEmail);
      return (success: true, error: null);
    } on AuthException catch (e) {
      return (success: false, error: _translateAuthError(e.message));
    } catch (e) {
      return (success: false, error: 'Hata: $e');
    }
  }

  // Hızlı Demo Girişi (Sabit demo-user-1 hesabı; RLS kapalıysa buluta da yazar)
  static Future<({bool success, String? error, UserModel? user})> quickDemoLogin() async {
    final demoUser = UserModel(
      id: 'demo-user-1',
      name: 'Yusuf Demir',
      email: 'demo@fisapp.com',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    );

    if (SupabaseConfig.isInitialized) {
      try {
        await SupabaseConfig.client.from('user_profiles').upsert({
          'id': demoUser.id,
          'full_name': demoUser.name,
          'email': demoUser.email,
          'password_hash': _hashPassword('123456'),
          'monthly_budget': 25000.0,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (_) {}
    }

    await _cacheUser(demoUser);
    return (success: true, error: null, user: demoUser);
  }

  // Çıkış Yap
  static Future<void> signOut() async {
    if (SupabaseConfig.isInitialized) {
      try {
        await SupabaseConfig.client.auth.signOut();
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCachedUser);
  }

  // Yerel Önbelleğe Kaydet
  static Future<void> _cacheUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCachedUser, jsonEncode(user.toJson()));
  }

  // Önbellekteki Kullanıcı Adını Güncelle
  static Future<UserModel> updateCachedUserName(UserModel user, String newName) async {
    final updated = UserModel(
      id: user.id,
      name: newName.trim(),
      email: user.email,
      createdAt: user.createdAt,
    );
    await _cacheUser(updated);
    return updated;
  }

  static String _translateDbError(PostgrestException e) {
    if (e.code == '42501') {
      return 'Supabase RLS kilidi açık (42501). Lütfen supabase_schema.sql kodunu Supabase SQL Editor\'de çalıştırın.';
    }
    if (e.code == '42P01') {
      return 'Supabase tabloları bulunamadı (42P01). Lütfen supabase_schema.sql kodunu Supabase SQL Editor\'de çalıştırın.';
    }
    return 'Supabase veritabanı hatası (${e.code ?? ""}): ${e.message}';
  }

  // Hata Mesajlarını Türkçeleştir
  static String _translateAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials') || lower.contains('invalid_credentials')) {
      return 'E-posta adresiniz veya şifreniz hatalı. Lütfen kontrol edin.';
    }
    if (lower.contains('email not confirmed')) {
      return 'E-posta adresiniz henüz onaylanmamış. Lütfen Kayıt Ol sekmesinden yeniden hesap açın veya e-postanızı onaylayın.';
    }
    if (lower.contains('user already registered') || lower.contains('email already')) {
      return 'Bu e-posta adresiyle zaten kayıtlı bir kullanıcı var.';
    }
    if (lower.contains('password should be at least')) {
      return 'Şifreniz en az 6 karakter olmalıdır.';
    }
    if (lower.contains('rate limit')) {
      return 'Supabase e-posta limiti aşıldı. Yeni kayıtlar doğrudan profil tablosu üzerinden devam edecektir.';
    }
    return message;
  }
}
