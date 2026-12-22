part of '../settings_screen.dart';

// قسم المظهر: منتقيا الثيم والخط.

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({required this.state, required this.settings});

  final AppState state;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('ثيم الألوان'),
        _ThemePicker(
          selected: settings.themeId,
          onChanged: (id) =>
              state.updateSettings(settings.copyWith(themeId: id)),
        ),
        const SizedBox(height: 8),
        Text(
          'سماء قوس اليوم تتبع وقت الصلاة دائمًا، '
          'مهما كان الثيم المختار.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),

        _SectionTitle('خط التطبيق'),
        _FontPicker(
          selected: settings.fontId,
          onChanged: (id) =>
              state.updateSettings(settings.copyWith(fontId: id)),
        ),
        const SizedBox(height: 8),
        Text(
          'الخط المختار يطبق على التطبيق كله حفاظًا على التناسق. '
          'الويدجت على الشاشة الرئيسية يبقى بخط النظام.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// منتقي الثيمات: بطاقة معاينة لكل ثيم بقوسه وألوانه في وضع
/// الجهاز الحالي، والاختيار يطبق فورًا على التطبيق كله.
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.selected, required this.onChanged});

  final IwanThemeId selected;
  final ValueChanged<IwanThemeId> onChanged;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    // شبكة ثلاثة أعمدة: كل البطاقات ظاهرة كاملة، بدل تمرير أفقي
    // تبدو فيه البطاقة الأخيرة مقصوصة عند حافة الشاشة.
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 24) / 3;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final id in IwanThemeId.values)
              Semantics(
                button: true,
                selected: id == selected,
                label: 'ثيم ${id.arabicName}، ${id.tagline}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => onChanged(id),
                  child: Container(
                    width: cardWidth,
                    height: 148,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: iwanPalette(id, brightness).card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: id == selected
                            ? iwanPalette(id, brightness).accent
                            : iwanPalette(id, brightness).line,
                        width: id == selected ? 2.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: iwanPalette(
                                id,
                                brightness,
                              ).archGradient,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(44),
                                bottom: Radius.circular(12),
                              ),
                              border: Border.all(
                                color: iwanPalette(
                                  id,
                                  brightness,
                                ).accentSoft.withValues(alpha: 0.7),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              id == selected
                                  ? Icons.check_circle
                                  : Icons.brightness_2_outlined,
                              color: iwanPalette(id, brightness).accentSoft,
                              size: 26,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          id.arabicName,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: iwanPalette(id, brightness).ink,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          id.tagline,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: iwanPalette(id, brightness).muted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final color in [
                              iwanPalette(id, brightness).primary,
                              iwanPalette(id, brightness).accent,
                              iwanPalette(id, brightness).accentSoft,
                              iwanPalette(id, brightness).soft,
                            ])
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: iwanPalette(id, brightness).line,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// منتقي الخطوط: بطاقة لكل خط معروضة بخطها نفسه، والاختيار
/// خط واحد يطبق فورًا على التطبيق كله.
class _FontPicker extends StatelessWidget {
  const _FontPicker({required this.selected, required this.onChanged});

  final IwanFontId selected;
  final ValueChanged<IwanFontId> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = IwanPalette.of(context);
    // شبكة ثلاثة أعمدة كمنتقي الثيمات: لا بطاقة مقصوصة عند الحافة.
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 24) / 3;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final id in IwanFontId.values)
              Semantics(
                button: true,
                selected: id == selected,
                label: 'خط ${id.arabicName}، ${id.tagline}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => onChanged(id),
                  child: Container(
                    width: cardWidth,
                    height: 132,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: id == selected ? palette.accent : palette.line,
                        width: id == selected ? 2.4 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                id.arabicName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: id.fontFamily,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: palette.ink,
                                ),
                              ),
                            ),
                            if (id == selected)
                              Icon(
                                Icons.check_circle,
                                size: 20,
                                color: palette.accent,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Text(
                            'صلاة الفجر\nتقبّل الله',
                            style: TextStyle(
                              fontFamily: id.fontFamily,
                              fontSize: 16,
                              height: 1.5,
                              color: palette.primary,
                            ),
                          ),
                        ),
                        Text(
                          id.tagline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
