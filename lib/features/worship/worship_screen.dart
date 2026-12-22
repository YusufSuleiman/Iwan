// شاشة العبادات المتكررة: الصدقة بإيقاع أسبوعي/شهري (تم/لم يتم
// فقط، بلا مبالغ أبدًا)، والصيام بأنماطه كلها (الاثنين والخميس،
// الأيام البيض، أسبوعي، هدف شهري). لغة هادئة بلا تأنيب ولا
// سلاسل عقابية؛ الاستمرارية تُعرض كعدّ لطيف لا كسلسلة تنكسر.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import 'hijri.dart';
import 'wird_models.dart';
import 'worship_models.dart';

part 'widgets/wird_card.dart';
part 'widgets/charity_card.dart';
part 'widgets/fasting_card.dart';
part 'widgets/worship_controls.dart';

class WorshipScreen extends StatelessWidget {
  const WorshipScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final settings = state.settings;
          final numerals = settings.numerals;
          final today = DateTime.now();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text('عبادات متكررة', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                'قليلٌ دائم خيرٌ من كثيرٍ منقطع. سجّل بهدوء، '
                'وكل مرة تُحسب.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 14),
              _WirdCard(state: state, today: today, numerals: numerals),
              const SizedBox(height: 14),
              _CharityCard(state: state, today: today, numerals: numerals),
              const SizedBox(height: 14),
              _FastingCard(state: state, today: today, numerals: numerals),
              const SizedBox(height: 14),
              Card(
                child: SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('تذكيرات العبادات'),
                  subtitle: const Text(
                    'إشعار لطيف صباح يوم الصيام وفي يوم الصدقة. '
                    'مغلقة افتراضيًا، فعّلها متى شئت.',
                  ),
                  value: settings.worshipRemindersEnabled,
                  onChanged: (value) => state.updateSettings(
                    settings.copyWith(worshipRemindersEnabled: value),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
