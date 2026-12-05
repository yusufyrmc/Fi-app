import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // Supabase Proje Bilgileri
  static const String supabaseProjectRef = 'hgiyuieqbsgnjovycvve';
  static const String supabaseUrl = 'https://hgiyuieqbsgnjovycvve.supabase.co';
  
  // Supabase Anon / Public JWT Key
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImhnaXl1aWVxYnNnbmpvdnljdnZlIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTU4NzA1MDQsImV4cCI6MjExMTQ0NjUwNH0.3YJ5138phiJGktaIuDoJA504DPEot9CrGC-jLcAgXDY';

  // Supabase Publishable Key
  static const String supabasePublishableKey =
      'sb_publishable_lC5xlooPIK2rJ9DfCSvlnw_na5NQI2u';

  static bool isInitialized = false;

  static Future<bool> initialize() async {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
      );
      isInitialized = true;
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('Supabase başlatma hatası: $e');
      isInitialized = false;
      return false;
    }
  }

  static SupabaseClient get client {
    if (!isInitialized) {
      throw Exception('Supabase henüz başlatılmadı.');
    }
    return Supabase.instance.client;
  }

  static bool get hasActiveSession =>
      isInitialized && Supabase.instance.client.auth.currentSession != null;
}
