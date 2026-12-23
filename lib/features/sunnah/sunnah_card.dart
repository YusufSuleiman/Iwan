// بطاقة سنن اليوم في شاشة اليوم، أسفل الفرائض: لا تظهر أصلًا
// إلا إن فعّلها المستخدم من الإعدادات، فلا تزاحم تدفق الفرائض.
// كل صف لمسة واحدة (تم/تراجع) على نهج تسجيل الصلاة.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart' show NumeralSystem, PrayerId;
import 'sunnah_models.dart';

class SunnahCard extends StatelessWidget {
  const SunnahCard({
    super.key,
    required this.state,
    required this.date,
    this.times,
  });

  final AppState state;

  /// يوم التسجيل (اليوم المعروض في شاشة اليوم).
  final DateTime date;

  /// مواقيت اليوم لبوابة دخول وقت كل سنة؛ غيابها يلغي
  /// البوابة بدل منع التسجيل بلا معلومة.
  final Map<PrayerId, DateTime>? times;

  Future<void> _toggle(BuildContext context, SunnahItem item, bool done) async {
    if (done && times != null) {
      final entry = sunnahEntryTime(item, times!);
      if (entry != null && DateTime.now().isBefore(entry)) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('لم يدخل وقت ${item.arabicName} بعد'),
            content: const Text('تسجيلها الآن رغم ذلك؟'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('سجّلها'),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
      }
    }
    await state.setSunnahDone(date, item, done);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings = state.settings;
    final numerals = settings.numerals;
    final doneCount = state.sunnahDoneCountFor(date);
    final total = SunnahItem.values.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                'سنن اليوم',
                style: theme.textTheme.titleLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${formatNumber(doneCount, numerals)}/'
              '${formatNumber(total, numerals)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          'الرواتب ${formatNumber(rawatibDailyRakats(settings.sunnahDhuhrBeforeRakats), numerals)} '
          'ركعة، ومعها الضحى والوتر.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: scheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: Column(
              children: [
                for (var i = 0; i < SunnahItem.values.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 56,
                      color: scheme.outlineVariant,
                    ),
                  _SunnahRow(
                    item: SunnahItem.values[i],
                    entered:
                        times == null ||
                        !(sunnahEntryTime(
                              SunnahItem.values[i],
                              times!,
                            )?.isAfter(DateTime.now()) ??
                            false),
                    done: state.sunnahDoneFor(date, SunnahItem.values[i]),
                    dhuhrBeforeRakats: settings.sunnahDhuhrBeforeRakats,
                    numerals: numerals,
                    onToggle: (done) =>
                        _toggle(context, SunnahItem.values[i], done),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SunnahRow extends StatelessWidget {
  const _SunnahRow({
    required this.item,
    required this.entered,
    required this.done,
    required this.dhuhrBeforeRakats,
    required this.numerals,
    required this.onToggle,
  });

  final SunnahItem item;

  /// دخل وقتها؛ قبل ذلك يظهر «لم يدخل وقتها» بدل «سجّلها».
  final bool entered;
  final bool done;
  final int dhuhrBeforeRakats;
  final NumeralSystem numerals;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rakats = item.rakats(dhuhrBeforeRakats: dhuhrBeforeRakats);
    final detail = rakats == null
        ? item.detail
        : '${item.detail} • ${formatNumber(rakats, numerals)} '
              '${rakats == 2 ? 'ركعتان' : 'ركعات'}';

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onToggle(!done);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            if (done)
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                ),
                child: Icon(Icons.check, size: 16, color: scheme.onPrimary),
              )
            else
              Icon(Icons.circle_outlined, color: scheme.outline, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.arabicName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: done ? FontWeight.bold : null,
                    ),
                  ),
                  Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              done
                  ? 'تمّت'
                  : entered
                  ? 'سجّلها'
                  : 'لم يدخل وقتها',
              style: theme.textTheme.labelLarge?.copyWith(
                color: done ? scheme.primary : scheme.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
