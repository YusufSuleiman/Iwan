part of '../settings_screen.dart';

// قسم النسخ الاحتياطي: تصدير واستيراد.

class _BackupSection extends StatelessWidget {
  const _BackupSection({
    required this.backupBusy,
    required this.onExportBackup,
    required this.onImportBackup,
  });

  final bool backupBusy;
  final Future<void> Function() onExportBackup;
  final Future<void> Function() onImportBackup;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('النسخ الاحتياطي'),
        Text(
          'ملف واحد فيه سجلات الصلاة والقضاء والعبادات '
          'والإعدادات، تنقله لهاتف جديد أو تحفظه خارج '
          'التطبيق. يمكنك حمايته بكلمة مرور، وإلا فهو '
          'نصي مقروء وقد يشمل موقعك، فاحفظه في مكان خاص.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: backupBusy ? null : onExportBackup,
                icon: const Icon(Icons.upload_file_outlined),
                label: const Text('تصدير نسخة'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: backupBusy ? null : onImportBackup,
                icon: const Icon(Icons.download_outlined),
                label: const Text('استيراد نسخة'),
              ),
            ),
          ],
        ),
        if (backupBusy)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LinearProgressIndicator(),
          ),
      ],
    );
  }
}
