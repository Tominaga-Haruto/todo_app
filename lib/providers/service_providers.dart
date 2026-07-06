import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/gemini_service.dart';
import '../services/google_calendar_service.dart';
import '../services/ics_parser_service.dart';

final icsServiceProvider =
    Provider<IcsParserService>((ref) => const IcsParserService());

final geminiServiceProvider =
    Provider<GeminiService>((ref) => const GeminiService());

final googleCalendarServiceProvider =
    Provider<GoogleCalendarService>((ref) => const GoogleCalendarService());
