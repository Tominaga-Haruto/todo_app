import 'dart:async';
import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/notice.dart';

class GeminiException implements Exception {
  const GeminiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// AI自動振り分け（掲示の重要度判定）サービス。
/// バックエンドは Gemini API（gemini-2.5-flash）。APIキーは .env から読み込み、
/// コードにはハードコードしない。UI上には「Gemini」の表記は出さない。
class GeminiService {
  const GeminiService();

  static const _model = 'gemini-2.5-flash';
  static const _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '$_model:generateContent';

  /// ユーザーが設定した条件・キーワードに基づき、重要な掲示のID集合を返す
  Future<Set<String>> pickImportantNoticeIds({
    required List<Notice> notices,
    required String condition,
  }) async {
    final apiKey = (dotenv.env['GEMINI_API_KEY'] ?? '').trim();
    if (apiKey.isEmpty) {
      throw const GeminiException(
        'APIキーが未設定です。プロジェクト直下の .env に GEMINI_API_KEY を設定してください。',
      );
    }
    if (notices.isEmpty) return const {};

    final noticesJson = [
      for (final n in notices)
        {
          'id': n.id,
          'category': n.category.label,
          'title': n.title,
          'body': n.body.length > 200 ? n.body.substring(0, 200) : n.body,
        },
    ];

    final prompt = '''
あなたは大学の掲示を仕分けるアシスタントです。
以下の「ユーザーの条件」に合致する、学生にとって重要な掲示を選び、
そのidだけをJSON配列（例: ["n1","n3"]）で返してください。説明文は不要です。
該当がなければ空配列 [] を返してください。

ユーザーの条件: $condition

掲示一覧(JSON):
${jsonEncode(noticesJson)}
''';

    final http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$_endpoint?key=$apiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
              'generationConfig': {
                'responseMimeType': 'application/json',
                'temperature': 0,
              },
            }),
          )
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const GeminiException('AI判定がタイムアウトしました（60秒）');
    } catch (e) {
      throw GeminiException('AI判定の通信に失敗しました: $e');
    }

    if (response.statusCode != 200) {
      String detail = 'HTTP ${response.statusCode}';
      try {
        final err = jsonDecode(utf8.decode(response.bodyBytes));
        final message = (err as Map)['error']?['message'];
        if (message != null) detail = '$detail: $message';
      } catch (_) {}
      throw GeminiException('AI判定に失敗しました ($detail)');
    }

    final String text;
    try {
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final candidates = data['candidates'] as List;
      final content = (candidates.first as Map)['content'] as Map;
      final parts = content['parts'] as List;
      text = (parts.first as Map)['text'] as String;
    } catch (_) {
      throw const GeminiException('AIの応答を解析できませんでした');
    }

    var cleaned = text.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '')
          .replaceFirst(RegExp(r'```\s*$'), '')
          .trim();
    }
    try {
      final list = jsonDecode(cleaned) as List;
      final validIds = {for (final n in notices) n.id};
      return {
        for (final id in list)
          if (validIds.contains(id.toString())) id.toString(),
      };
    } catch (_) {
      throw const GeminiException('AIの応答をJSONとして解析できませんでした');
    }
  }
}
