import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/cle_scraper_service.dart';
import '../services/gemini_service.dart';
import '../services/google_calendar_service.dart';
import '../services/koan_scraper_service.dart';
import '../services/session_manager.dart';

final sessionManagerProvider = Provider<SessionManager>((ref) {
  return SessionManager();
});

final koanScraperProvider = Provider<KoanScraperService>((ref) {
  return KoanScraperService(ref.watch(sessionManagerProvider));
});

final cleScraperProvider = Provider<CleScraperService>((ref) {
  return CleScraperService(ref.watch(sessionManagerProvider));
});

final geminiServiceProvider =
    Provider<GeminiService>((ref) => const GeminiService());

/// Googleカレンダー（OAuth）。1インスタンスを使い回す。
final googleCalendarServiceProvider =
    Provider<GoogleCalendarService>((ref) => GoogleCalendarService());
