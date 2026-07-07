import 'package:flutter/material.dart';

/// 添付ファイル一元管理画面。
///
/// スクレイピングアーキテクチャでは添付ファイルのメタ情報を安定取得できないため、
/// 現状は導線のみ（未使用）。CLEの実DOM対応時に一覧取得を実装する。
class AttachmentsScreen extends StatelessWidget {
  const AttachmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CLE添付ファイル')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            '添付ファイルの一覧取得は今後の対応予定です。\n'
            '各課題の詳細からCLEを開いてご確認ください。',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
