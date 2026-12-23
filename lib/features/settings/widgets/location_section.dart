part of '../settings_screen.dart';

// قسم الموقع: GPS أو مدينة يدوية.

class _LocationSection extends StatelessWidget {
  const _LocationSection({
    required this.state,
    required this.settings,
    required this.locating,
    required this.locationMessage,
    required this.onUseGps,
    required this.onPickCity,
  });

  final AppState state;
  final AppSettings settings;
  final bool locating;
  final String? locationMessage;
  final Future<void> Function() onUseGps;
  final Future<void> Function() onPickCity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('الموقع'),
        SegmentedButton<LocationMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: LocationMode.gps,
              label: Text('موقع الجهاز'),
              icon: Icon(Icons.my_location_outlined),
            ),
            ButtonSegment(
              value: LocationMode.manual,
              label: Text('مدينة يدوية'),
              icon: Icon(Icons.location_city_outlined),
            ),
          ],
          selected: {settings.locationMode},
          onSelectionChanged: (selection) {
            // التبديل يغيّر الموقع الفعلي فورًا: لليدوي تأخذ
            // المدينة المحفوظة إحداثياتها من القائمة (أو تُمسح
            // إحداثيات مدينة حرة) فلا تبقى مواقيت GPS تحت اسم
            // مدينة، ولـGPS تُستعمل آخر إحداثيات محددة وحدها.
            final mode = selection.first;
            if (mode == LocationMode.manual) {
              final listed = cityByEnglishName(settings.city, settings.country);
              state.updateSettings(
                listed?.applyTo(settings) ??
                    settings.copyWith(
                      locationMode: LocationMode.manual,
                      clearCoordinates: true,
                    ),
              );
            } else {
              state.updateSettings(
                settings.copyWith(locationMode: LocationMode.gps),
              );
            }
          },
        ),
        const SizedBox(height: 12),
        if (settings.locationMode == LocationMode.gps) ...[
          FilledButton.tonalIcon(
            onPressed: locating ? null : onUseGps,
            icon: locating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: Text(
              settings.hasGpsCoordinates
                  ? 'تحديث موقعي الآن'
                  : 'تحديد موقعي الآن',
            ),
          ),
          if (!settings.hasGpsCoordinates)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'لم يُحدَّد موقعك بعد، فتُستخدم القاهرة مؤقتًا.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ] else ...[
          Builder(
            builder: (context) {
              final city = cityForSettings(settings);
              return FilledButton.tonalIcon(
                onPressed: onPickCity,
                icon: const Icon(Icons.search),
                label: Text(
                  city != null
                      ? '${city.label} — تغيير المدينة'
                      : '${settings.city}، ${settings.country} '
                            '— اختيار مدينة بالعربية',
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            'ابحث بالعربية في قائمة مدن مضمّنة بإحداثياتها، '
            'فتعمل المواقيت بدقة مع مصدرَي الحساب والخدمة. '
            'ومدينة غير موجودة يمكن إدخالها يدويًا '
            'بالإنجليزية من داخل البحث.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
        if (locationMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            locationMessage!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
