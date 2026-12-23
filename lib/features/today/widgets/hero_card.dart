part of '../today_screen.dart';

// جزء من شاشة اليوم: بطاقة البطل (الصلاة الحالية والتالية).

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.sky,
    required this.current,
    required this.currentPrayed,
    required this.next,
    required this.now,
    required this.numerals,
    required this.windowStart,
    required this.windowEnd,
    required this.endLabel,
    required this.onMarkCurrent,
  });

  final ArchSkyState sky;
  final PrayerId? current;
  final bool currentPrayed;
  final ({PrayerId id, DateTime time, bool isTomorrow})? next;
  final DateTime now;
  final NumeralSystem numerals;
  final DateTime? windowStart;
  final DateTime? windowEnd;
  final String? endLabel;
  final VoidCallback? onMarkCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const fg = IwanColors.heroForeground;

    // قوس طويل كالتصور: السماء هي البطل. المسافات الإضافية
    // تقلّ على الشاشات الضيقة ومع تكبير الخط حتى لا يتضخم
    // القوس بلا داعٍ، والمحتوى يطول بحرية داخل التمرير.
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        var air = 1.0;
        if (constraints.maxWidth < 340) air *= 0.62;
        if (textScale > 1.15) air *= 0.55;
        return ArchCard(
          sky: sky,
          tall: true,
          padding: EdgeInsets.fromLTRB(28, 56, 28, 30 * air + 8),
          child: current != null
              ? _currentContent(theme, fg, air)
              : _nextContent(theme, fg, air),
        );
      },
    );
  }

  Widget _currentContent(ThemeData theme, Color fg, double air) {
    final total = windowEnd!.difference(windowStart!).inSeconds;
    final elapsed = now.difference(windowStart!).inSeconds;
    final fraction = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);
    return Column(
      children: [
        Text(
          'وقت صلاة',
          style: theme.textTheme.titleMedium?.copyWith(
            color: fg.withValues(alpha: 0.96),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          current!.arabicName,
          style: theme.textTheme.displayMedium?.copyWith(
            color: fg,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'الأذان ${formatTime(windowStart!, numerals)}'
          '  •  ينتهي وقتها ${formatTime(windowEnd!, numerals)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: fg.withValues(alpha: 0.96),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          sky.phaseLabel,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFFF3E5BB),
            shadows: const [Shadow(color: Color(0x8C000000), blurRadius: 10)],
          ),
        ),
        SizedBox(height: 54 * air + 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            semanticsLabel:
                'انقضى من وقت ${current!.arabicName} '
                '${formatNumber((fraction * 100).round(), numerals)} بالمئة',
            value: fraction,
            minHeight: 6,
            color: const Color(0xFFE8C877),
            backgroundColor: fg.withValues(alpha: 0.25),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatTime(windowStart!, numerals),
              style: theme.textTheme.bodySmall?.copyWith(
                color: fg.withValues(alpha: 0.96),
              ),
            ),
            Flexible(
              child: Text(
                'متبقٍّ من وقتها ${formatCountdown(windowEnd!.difference(now), numerals)}',
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: fg.withValues(alpha: 0.96),
                ),
              ),
            ),
            Text(
              '$endLabel ${formatTime(windowEnd!, numerals)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: fg.withValues(alpha: 0.96),
              ),
            ),
          ],
        ),
        SizedBox(height: 34 * air + 6),
        if (currentPrayed)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: Color(0xFFE8C877)),
              const SizedBox(width: 8),
              Text(
                'صُلّيت، تقبّل الله',
                style: theme.textTheme.titleMedium?.copyWith(color: fg),
              ),
            ],
          )
        else
          FilledButton(
            onPressed: onMarkCurrent == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onMarkCurrent!();
                  },
            style: FilledButton.styleFrom(
              // زر البطل من عائلة الثيم: إبرازه الفاتح وحبر قوسه
              // الداكن، لا ذهبي ثابت دخيل على كل الثيمات.
              backgroundColor: theme.extension<IwanPalette>()!.accentSoft,
              // حبر داكن على الإبراز الفاتح في الوضعين: ink فاتحًا
              // وحبر القوس داكنًا، وكلاهما مقروء فوق accentSoft.
              foregroundColor: theme.brightness == Brightness.light
                  ? theme.extension<IwanPalette>()!.ink
                  : theme.extension<IwanPalette>()!.archA,
              overlayColor:
                  (theme.brightness == Brightness.light
                          ? theme.extension<IwanPalette>()!.ink
                          : theme.extension<IwanPalette>()!.archA)
                      .withValues(alpha: 0.18),
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 12),
            ),
            child: Text('صلّيت ${current!.arabicName}'),
          ),
        if (next != null) ...[
          SizedBox(height: 18 * air + 4),
          Text(
            // When the current window ends at the next prayer, the
            // "متبقٍّ من وقتها" countdown above already covers it;
            // only add a second countdown when the times differ
            // (Fajr ends at sunrise, Isha at next Fajr).
            'التالية ${next!.id.arabicName} '
            '${formatTime(next!.time, numerals)}'
            '${next!.time == windowEnd ? '' : ' • بعد ${formatCountdown(next!.time.difference(now), numerals)}'}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: fg.withValues(alpha: 0.96),
            ),
          ),
        ],
      ],
    );
  }

  Widget _nextContent(ThemeData theme, Color fg, double air) {
    return Column(
      children: [
        Text(
          'الصلاة التالية',
          style: theme.textTheme.titleMedium?.copyWith(
            color: fg.withValues(alpha: 0.96),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          next?.id.arabicName ?? '—',
          style: theme.textTheme.displayMedium?.copyWith(
            color: fg,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          sky.phaseLabel,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFFF3E5BB),
            shadows: const [Shadow(color: Color(0x8C000000), blurRadius: 10)],
          ),
        ),
        SizedBox(height: 64 * air + 8),
        if (next != null)
          Text(
            'متبقٍّ ${formatCountdown(next!.time.difference(now), numerals)}'
            '  •  ${formatTime(next!.time, numerals)}',
            style: theme.textTheme.titleLarge?.copyWith(color: fg),
          ),
        SizedBox(height: 44 * air),
      ],
    );
  }
}
