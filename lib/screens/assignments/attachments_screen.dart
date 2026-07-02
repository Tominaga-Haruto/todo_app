import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/assignment_providers.dart';

/// CLE添付ファイルの一元管理画面（講義ごとにグルーピング）
class AttachmentsScreen extends ConsumerWidget {
  const AttachmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final byCourse = ref.watch(attachmentsByCourseProvider);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('CLE添付ファイル')),
      body: byCourse.isEmpty
          ? const Center(child: Text('添付ファイルはありません'))
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                for (final entry in byCourse.entries)
                  Card(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                    child: ExpansionTile(
                      initiallyExpanded: true,
                      shape: const Border(),
                      leading: Icon(Icons.folder_outlined,
                          color: scheme.primary),
                      title: Text(
                        entry.key,
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text('${entry.value.length} ファイル'),
                      children: [
                        for (final f in entry.value)
                          ListTile(
                            dense: true,
                            leading: Icon(f.icon, size: 20),
                            title: Text(
                              f.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(f.sizeLabel),
                            trailing: IconButton(
                              tooltip: 'ダウンロード',
                              icon: const Icon(Icons.download_outlined,
                                  size: 20),
                              onPressed: () => ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                      '「${f.name}」をダウンロードしました（モック）'),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
