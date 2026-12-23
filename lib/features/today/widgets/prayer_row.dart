part of '../today_screen.dart';

// جزء من شاشة اليوم: صف الصلاة وأيقونة حالتها وشارتها.

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.isFirst,
    required this.isLast,
    required this.prayer,
    required this.time,
    required this.numerals,
    required this.state,
    required this.record,
    required this.category,
    required this.onMark,
    required this.onUnmark,
    required this.onAddToQada,
    required this.onMosque,
  });

  /// موضع الصف في البطاقة المجمّعة، لتدوير زوايا التظليل
  /// والحدّ مع زوايا البطاقة (٢٠) بدل تربيعهما فوقها.
  final bool isFirst;
  final bool isLast;
  final PrayerId prayer;
  final DateTime time;
  final NumeralSystem numerals;
  final _PrayerState state;
  final PrayerRecord? record;

  /// تصنيف التوقيت إن سُجّلت مؤدّاة.
  final PrayerTimingCategory? category;
  final VoidCallback onMark;
  final VoidCallback onUnmark;
  final VoidCallback onAddToQada;
  final ValueChanged<bool> onMosque;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final amber = isDark ? IwanColors.amberDark : IwanColors.amber;

    final palette = IwanPalette.of(context);
    final background = switch (state) {
      _PrayerState.current => palette.soft,
      _PrayerState.missed => amber.withValues(alpha: isDark ? 0.14 : 0.10),
      _ => Colors.transparent,
    };

    // زوايا التظليل والحدّ الذهبي داخل زوايا البطاقة (١٨):
    // الصف الحالي مزاح ١dp للداخل ومدوّر ١٧، فحدّه الذهبي
    // نظيف ومقصوص داخل البطاقة بلا ازدواج عند الحواف.
    final rowRadius = BorderRadius.vertical(
      top: isFirst ? const Radius.circular(17) : Radius.zero,
      bottom: isLast ? const Radius.circular(17) : Radius.zero,
    );
    return Container(
      margin: state == _PrayerState.current
          ? EdgeInsets.fromLTRB(1, isFirst ? 1 : 0, 1, isLast ? 1 : 0)
          : EdgeInsets.zero,
      decoration: BoxDecoration(
        color: background,
        borderRadius: rowRadius,
        border: state == _PrayerState.current
            ? Border.all(color: palette.accent, width: 1.4)
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _StateIcon(
                state: state,
                onMark:
                    state == _PrayerState.current ||
                        state == _PrayerState.missed
                    ? () {
                        HapticFeedback.selectionClick();
                        onMark();
                      }
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        prayer.arabicName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: state == _PrayerState.current
                              ? FontWeight.bold
                              : null,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (state == _PrayerState.current) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: _Chip(label: 'الآن', color: palette.accent),
                      ),
                    ] else if (state == _PrayerState.next) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: _Chip(label: 'التالية', color: scheme.secondary),
                      ),
                    ] else if (state == _PrayerState.missed) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: _Chip(label: 'فات وقتها', color: amber),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                formatTime(time, numerals),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              if (state == _PrayerState.prayed)
                TextButton(onPressed: onUnmark, child: const Text('تراجع'))
              else if (state == _PrayerState.current)
                FilledButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    onMark();
                  },
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('صلّيت'),
                ),
            ],
          ),
          if (state == _PrayerState.prayed && record?.prayedAt != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34, bottom: 2),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'صُلّيت ${formatTime(record!.prayedAt!, numerals)}'
                    '${category == null ? '' : ' • ${category!.arabicLabel}'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  FilterChip(
                    label: const Text('في المسجد'),
                    avatar: Icon(
                      Icons.mosque_outlined,
                      size: 16,
                      color: record!.mosque
                          ? IwanPalette.of(context).onPrimary
                          : IwanPalette.of(context).muted,
                    ),
                    labelStyle: TextStyle(
                      color: record!.mosque
                          ? IwanPalette.of(context).onPrimary
                          : IwanPalette.of(context).ink,
                      fontWeight: FontWeight.w700,
                    ),
                    visualDensity: VisualDensity.compact,
                    selected: record!.mosque,
                    showCheckmark: false,
                    onSelected: onMosque,
                  ),
                ],
              ),
            )
          else if (state == _PrayerState.missed)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34, bottom: 2),
              // التفاف كصف المؤدّاة: على 320dp بخط كبير ينزل
              // زر لسطر ثانٍ بدل فيض الصف.
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 4,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onMark();
                    },
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    child: const Text('صلّيتها'),
                  ),
                  FilledButton.tonal(
                    onPressed: onAddToQada,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      minimumSize: const Size(0, 44),
                    ),
                    child: const Text('أضف للقضاء'),
                  ),
                ],
              ),
            )
          else if (state == _PrayerState.next)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34, bottom: 2),
              child: Text(
                'لم يدخل وقتها بعد',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StateIcon extends StatelessWidget {
  const _StateIcon({required this.state, this.onMark});

  final _PrayerState state;
  final VoidCallback? onMark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // أيقونة الحالة بصرية فقط؛ قارئ الشاشة يحتاج اسم الحالة.
    final icon = ExcludeSemantics(child: _icon(scheme, isDark));
    if (onMark != null) {
      return IconButton(
        tooltip: 'تسجيل الصلاة مؤدّاة',
        onPressed: onMark,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        icon: icon,
      );
    }
    return Semantics(
      label: switch (state) {
        _PrayerState.prayed => 'مؤدّاة',
        _PrayerState.current => 'وقتها الآن',
        _PrayerState.next => 'التالية',
        _PrayerState.missed => 'فات وقتها',
        _PrayerState.upcoming => 'لم يدخل وقتها',
      },
      child: icon,
    );
  }

  Widget _icon(ColorScheme scheme, bool isDark) {
    return switch (state) {
      _PrayerState.prayed => Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: scheme.primary,
        ),
        child: Icon(Icons.check, size: 16, color: scheme.onPrimary),
      ),
      _PrayerState.current => Icon(
        Icons.radio_button_checked,
        color: scheme.secondary,
        size: 24,
      ),
      _PrayerState.missed => Icon(
        Icons.schedule,
        color: isDark ? IwanColors.amberDark : IwanColors.amber,
        size: 22,
      ),
      _ => Icon(Icons.circle_outlined, color: scheme.outline, size: 22),
    };
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
