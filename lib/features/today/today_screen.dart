import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/arch_card.dart';

/// مواقيت مؤقتة للعرض فقط؛ ستأتي لاحقًا من مصدر المواقيت
/// (حساب على الجهاز أو AlAdhan API) حسب إعدادات المستخدم.
const _placeholderPrayers = <({String name, String time})>[
  (name: 'الفجر', time: '05:10'),
  (name: 'الظهر', time: '11:50'),
  (name: 'العصر', time: '14:45'),
  (name: 'المغرب', time: '17:05'),
  (name: 'العشاء', time: '18:30'),
];

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final _prayed = <String>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('إيوان', style: theme.textTheme.headlineMedium),
              Icon(Icons.mosque_outlined, color: scheme.secondary),
            ],
          ),
          const SizedBox(height: 20),
          ArchCard(
            color: scheme.primary,
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 28),
            child: Column(
              children: [
                Text(
                  'الصلاة التالية',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'العصر',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'متبقٍّ ٠١:٢٣:٤٥',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'مواقيت تجريبية للعرض',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onPrimary.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('صلوات اليوم', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          for (final prayer in _placeholderPrayers) ...[
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                leading: Icon(
                  _prayed.contains(prayer.name)
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  color: _prayed.contains(prayer.name)
                      ? scheme.primary
                      : scheme.outline,
                ),
                title: Text(prayer.name),
                subtitle: Text(prayer.time),
                trailing: _prayed.contains(prayer.name)
                    ? TextButton(
                        onPressed: () =>
                            setState(() => _prayed.remove(prayer.name)),
                        child: const Text('تمت ✓'),
                      )
                    : FilledButton.tonal(
                        onPressed: () =>
                            setState(() => _prayed.add(prayer.name)),
                        child: const Text('صلّيت'),
                      ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
