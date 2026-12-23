part of '../settings_screen.dart';

// قسم تذكيرات الصلاة وصف حالة الإذن.

class _RemindersSection extends StatelessWidget {
  const _RemindersSection({
    required this.state,
    required this.settings,
    required this.permissionStatus,
    required this.onRequestNotificationsPermission,
    required this.onRequestExactAlarmsPermission,
  });

  final AppState state;
  final AppSettings settings;
  final NotificationPermissionStatus permissionStatus;
  final Future<void> Function() onRequestNotificationsPermission;
  final Future<void> Function() onRequestExactAlarmsPermission;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('تذكيرات الصلاة'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('تفعيل التذكيرات'),
          subtitle: const Text(
            'إشعار عند دخول وقت الصلاة وتذكيرات هادئة '
            'ما دامت لم تُسجَّل، وتتوقف فور تسجيلها.',
          ),
          value: settings.remindersEnabled,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(remindersEnabled: value)),
        ),
        if (settings.remindersEnabled) ...[
          const SizedBox(height: 8),
          SegmentedButton<ReminderPattern>(
            showSelectedIcon: false,
            segments: [
              for (final pattern in ReminderPattern.values)
                ButtonSegment(value: pattern, label: Text(pattern.arabicName)),
            ],
            selected: {settings.reminderPattern},
            onSelectionChanged: (selection) => state.updateSettings(
              settings.copyWith(reminderPattern: selection.first),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            settings.reminderPattern.description,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('حديث مع التنبيهات'),
          subtitle: const Text(
            'الأذان وحده، وبعده بخمس دقائق أول حديث، '
            'وحديث مختلف مع كل تنبيه ما دامت الصلاة '
            'لم تُسجَّل. لا قائمة أحاديث للتصفح.',
          ),
          value: settings.hadithEnabled,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(hadithEnabled: value)),
        ),
        if (settings.hadithEnabled)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('أحاديث المسجد والجماعة'),
            subtitle: const Text(
              'أغلقها إن كنت تصلي في بيتك أو لك عذر أو لا '
              'تجب عليك الجمعة، فتقتصر الأحاديث على غيرها.',
            ),
            value: settings.mosqueJamaahHadithEnabled,
            onChanged: (value) => state.updateSettings(
              settings.copyWith(mosqueJamaahHadithEnabled: value),
            ),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('تذكير القضاء'),
          subtitle: const Text(
            'ثلاث مرات أسبوعيًا مساءً إن كان عليك قضاء، '
            'ويصمت في يوم قضيت فيه.',
          ),
          value: settings.qadaReminderEnabled,
          onChanged: (value) => state.updateSettings(
            settings.copyWith(qadaReminderEnabled: value),
          ),
        ),
        const SizedBox(height: 12),
        _PermissionRow(
          label: 'إذن الإشعارات',
          granted: permissionStatus.notificationsEnabled,
          onRequest: onRequestNotificationsPermission,
        ),
        _PermissionRow(
          label: 'الجدولة الدقيقة',
          granted: permissionStatus.exactAlarmsAllowed,
          onRequest: onRequestExactAlarmsPermission,
        ),
        const SizedBox(height: 8),
        Text(
          'دون إذن الجدولة الدقيقة قد يتأخر الإشعار دقائق. '
          'وفي بعض الهواتف تؤخّر إعدادات توفير البطارية '
          'الإشعارات؛ إن لاحظت تأخيرًا، اسمح لإيوان بالعمل '
          'في الخلفية من إعدادات البطارية.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

/// صف حالة إذن: ممنوح/غير ممنوح/غير معروف مع زر طلب عند الحاجة.
class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.granted,
    required this.onRequest,
  });

  final String label;
  final bool? granted;
  final Future<void> Function() onRequest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, text) = switch (granted) {
      true => (Icons.check_circle_outline, 'ممنوح'),
      false => (Icons.error_outline, 'غير ممنوح'),
      null => (Icons.help_outline, 'غير معروف'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(child: Text('$label: $text')),
          if (granted != true)
            TextButton(onPressed: onRequest, child: const Text('طلب الإذن')),
        ],
      ),
    );
  }
}
