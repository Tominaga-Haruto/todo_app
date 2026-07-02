import 'package:flutter/material.dart';

import '../models/assignment.dart';
import '../models/lecture.dart';
import '../models/notice.dart';

/// KOAN / CLE から取得する想定のデータをすべてモックで生成する。
/// 日付は常に「今日」を基準に生成するため、いつ起動してもデモが成立する。
class MockData {
  MockData._();

  static DateTime _at(int addDays, int hour, [int minute = 0]) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + addDays, hour, minute);
  }

  // ---------------------------------------------------------------- 課題
  static List<Assignment> assignments() => [
        Assignment(
          id: 'a1',
          title: 'レポート課題3「線形システムの安定性」',
          courseName: 'システム数理',
          dueDate: _at(0, 23, 59),
          status: AssignmentStatus.inProgress,
          description: '教科書 第7章を読み、状態方程式で表されたシステムの安定判別についてまとめること。'
              'A4用紙2枚以内、PDF形式でCLEに提出。',
          attachments: const [
            AttachmentFile(name: '課題3_指示書.pdf', sizeLabel: '1.2 MB'),
            AttachmentFile(name: 'サンプルデータ.csv', sizeLabel: '340 KB'),
          ],
        ),
        Assignment(
          id: 'a2',
          title: '小テスト 第10回',
          courseName: '確率論',
          dueDate: _at(0, 21, 0),
          description: 'CLE上で受験する小テスト。制限時間20分。範囲は大数の法則・中心極限定理。',
        ),
        Assignment(
          id: 'a3',
          title: '実験レポート「フィードバック制御系の設計」',
          courseName: '基礎工学実験',
          dueDate: _at(1, 17, 0),
          description: '実験データを整理し、ボード線図を含むレポートを提出すること。',
          attachments: const [
            AttachmentFile(name: '実験手順書.pdf', sizeLabel: '2.8 MB'),
          ],
        ),
        Assignment(
          id: 'a4',
          title: '演習問題 第11章',
          courseName: '電磁気学I',
          dueDate: _at(2, 12, 0),
          status: AssignmentStatus.inProgress,
          description: '第11章 章末問題1〜8。手書き可、スキャンして提出。',
        ),
        Assignment(
          id: 'a5',
          title: '中間レポート',
          courseName: '解析力学',
          dueDate: _at(4, 23, 59),
          description: 'ラグランジュ方程式の導出と応用例について論述すること。',
          attachments: const [
            AttachmentFile(name: 'レポート様式.docx', sizeLabel: '58 KB'),
          ],
        ),
        Assignment(
          id: 'a6',
          title: 'プログラミング課題4（探索アルゴリズム）',
          courseName: '知能システム学序論',
          dueDate: _at(6, 23, 59),
          description: 'A*探索を実装し、迷路問題を解くプログラムを提出すること。',
          attachments: const [
            AttachmentFile(name: 'maze_dataset.zip', sizeLabel: '4.1 MB'),
            AttachmentFile(name: '課題説明.pdf', sizeLabel: '890 KB'),
          ],
        ),
        Assignment(
          id: 'a7',
          title: 'エッセイ提出（Unit 8）',
          courseName: '英語（アカデミック・ライティング）',
          dueDate: _at(8, 23, 59),
          description: '300語程度の英語エッセイ。テーマ: Technology and Society。',
        ),
        Assignment(
          id: 'a8',
          title: 'レポート課題2「伝達関数とブロック線図」',
          courseName: 'システム数理',
          dueDate: _at(-3, 23, 59),
          status: AssignmentStatus.done,
          score: 85,
          description: '提出済みの課題。CLEで採点結果が公開されている。',
          attachments: const [
            AttachmentFile(name: '課題2_指示書.pdf', sizeLabel: '980 KB'),
          ],
        ),
        Assignment(
          id: 'a9',
          title: '小テスト 第9回',
          courseName: '確率論',
          dueDate: _at(-7, 21, 0),
          status: AssignmentStatus.done,
          score: 9,
          maxScore: 10,
          description: '受験済みの小テスト。',
        ),
      ];

  // ---------------------------------------------------------------- 授業
  static List<Lecture> lectures() => const [
        Lecture(
            id: 'l1',
            name: '線形代数続論',
            room: '基礎工A棟 A101',
            teacher: '佐藤 教授',
            weekday: DateTime.monday,
            period: 1,
            color: Color(0xFF1E88E5),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l1'),
        Lecture(
            id: 'l2',
            name: '電磁気学I',
            room: '基礎工B棟 B203',
            teacher: '田中 准教授',
            weekday: DateTime.monday,
            period: 3,
            color: Color(0xFF43A047),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l2'),
        Lecture(
            id: 'l3',
            name: '確率論',
            room: '基礎工C棟 C302',
            teacher: '鈴木 教授',
            weekday: DateTime.tuesday,
            period: 2,
            color: Color(0xFFE53935),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l3'),
        Lecture(
            id: 'l4',
            name: '英語（アカデミック・ライティング）',
            room: '豊中総合学館 305',
            teacher: 'Smith 講師',
            weekday: DateTime.tuesday,
            period: 4,
            color: Color(0xFF8E24AA),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l4'),
        Lecture(
            id: 'l5',
            name: 'システム数理',
            room: '基礎工A棟 A205',
            teacher: '高橋 教授',
            weekday: DateTime.wednesday,
            period: 1,
            color: Color(0xFFF4511E),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l5'),
        Lecture(
            id: 'l6',
            name: '基礎工学実験',
            room: '実験棟 2F',
            teacher: '伊藤 准教授',
            weekday: DateTime.wednesday,
            period: 3,
            color: Color(0xFF00897B),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l6'),
        Lecture(
            id: 'l7',
            name: '解析力学',
            room: '基礎工B棟 B105',
            teacher: '渡辺 教授',
            weekday: DateTime.thursday,
            period: 2,
            color: Color(0xFF3949AB),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l7'),
        Lecture(
            id: 'l8',
            name: '知能システム学序論',
            room: '基礎工C棟 C401',
            teacher: '山本 准教授',
            weekday: DateTime.thursday,
            period: 4,
            color: Color(0xFF6D4C41),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l8'),
        Lecture(
            id: 'l9',
            name: '振動・波動論',
            room: '基礎工A棟 A102',
            teacher: '中村 教授',
            weekday: DateTime.friday,
            period: 2,
            color: Color(0xFF00ACC1),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l9'),
        Lecture(
            id: 'l10',
            name: '回路理論',
            room: '基礎工B棟 B204',
            teacher: '小林 講師',
            weekday: DateTime.friday,
            period: 3,
            color: Color(0xFFC0CA33),
            syllabusUrl: 'https://koan.osaka-u.ac.jp/syllabus/2026/sys/l10'),
      ];

  // ---------------------------------------------------------------- 掲示
  static List<Notice> notices() => [
        Notice(
          id: 'n1',
          title: '【休講】振動・波動論（金曜2限）休講のお知らせ',
          body: '担当教員の学会出張のため、今週金曜の振動・波動論は休講とします。'
              '補講は後日実施予定です。日程が確定し次第、改めて掲示します。',
          category: NoticeCategory.cancellation,
          postedAt: _at(0, 8, 30),
        ),
        Notice(
          id: 'n2',
          title: '【教室変更】知能システム学序論（木曜4限） C401 → B301',
          body: '受講者数の増加に伴い、次回以降の知能システム学序論の教室を'
              '基礎工C棟C401から基礎工B棟B301に変更します。間違えないよう注意してください。',
          category: NoticeCategory.roomChange,
          postedAt: _at(-1, 15, 0),
        ),
        Notice(
          id: 'n3',
          title: '【休講】基礎工学実験（水曜3限）機器点検のため',
          body: '実験装置の定期点検のため、来週の基礎工学実験は休講とします。'
              '実験レポートの提出期限に変更はありません。',
          category: NoticeCategory.cancellation,
          postedAt: _at(-2, 10, 0),
        ),
        Notice(
          id: 'n4',
          title: '【呼出】学生呼出（奨学金関係）',
          body: '日本学生支援機構奨学金の継続手続きについて、対象の学生は'
              '基礎工学部学務係まで至急お越しください。締切を過ぎると継続できない場合があります。',
          category: NoticeCategory.call,
          postedAt: _at(0, 9, 0),
        ),
        Notice(
          id: 'n5',
          title: '期末試験時間割の公開について',
          body: '前期期末試験の時間割をKOANで公開しました。'
              '試験教室・持込可否の条件を必ず確認してください。',
          category: NoticeCategory.lecture,
          postedAt: _at(-1, 12, 0),
        ),
        Notice(
          id: 'n6',
          title: '授業料免除（後期分）申請受付のお知らせ',
          body: '後期分授業料免除の申請受付を開始します。'
              '申請書類はマイハンダイからダウンロードできます。締切厳守。',
          category: NoticeCategory.office,
          postedAt: _at(-3, 9, 0),
        ),
        Notice(
          id: 'n7',
          title: '集中講義「データ科学入門」履修登録について',
          body: '夏季集中講義「データ科学入門」の履修登録をKOANで受け付けます。'
              '定員に達し次第締め切ります。',
          category: NoticeCategory.lecture,
          postedAt: _at(-4, 14, 0),
        ),
        Notice(
          id: 'n8',
          title: '図書館 開館時間変更のお知らせ（試験期間）',
          body: '試験期間中、理工学図書館の開館時間を延長します。詳細は図書館Webサイトを確認してください。',
          category: NoticeCategory.other,
          postedAt: _at(-5, 11, 0),
        ),
      ];

  // ------------------------------------------------- Googleカレンダー(モック)
  static List<GoogleCalendarEvent> googleEvents() => const [
        GoogleCalendarEvent(
            title: 'バイト（塾講師）',
            weekday: DateTime.tuesday,
            timeLabel: '18:00〜22:00'),
        GoogleCalendarEvent(
            title: '軽音サークル',
            weekday: DateTime.thursday,
            timeLabel: '19:00〜21:00'),
        GoogleCalendarEvent(
            title: 'TOEIC対策勉強会',
            weekday: DateTime.saturday,
            timeLabel: '10:00〜12:00'),
      ];
}
