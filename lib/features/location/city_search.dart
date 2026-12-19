// منتقي مدينة يدوية بالعربية: بحث فوري في قائمة مضمّنة،
// مع خيار إدخال حر بالإنجليزية لمدينة غير موجودة.
import 'package:material_ui/material_ui.dart';

import '../prayer_times/prayer_models.dart';
import 'cities.dart';

/// نتيجة اختيار مدينة: إما من القائمة بإحداثياتها، أو إدخال
/// حر بالاسم فقط (بلا إحداثيات معروفة).
sealed class CitySelection {
  const CitySelection();
  AppSettings applyTo(AppSettings settings);
}

class ListedCity extends CitySelection {
  const ListedCity(this.city);
  final CityOption city;
  @override
  AppSettings applyTo(AppSettings settings) => city.applyTo(settings);
}

class FreeTextCity extends CitySelection {
  const FreeTextCity(this.city, this.country);
  final String city;
  final String country;
  @override
  AppSettings applyTo(AppSettings settings) => settings.copyWith(
    locationMode: LocationMode.manual,
    city: city,
    country: country,
    clearCoordinates: true,
  );
}

Future<CitySelection?> showCitySearch(
  BuildContext context, {
  AppSettings? current,
}) {
  return showModalBottomSheet<CitySelection>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _CitySearchSheet(current: current),
  );
}

class _CitySearchSheet extends StatefulWidget {
  const _CitySearchSheet({this.current});
  final AppSettings? current;

  @override
  State<_CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends State<_CitySearchSheet> {
  var _query = '';

  Future<void> _freeText() async {
    final result = await showDialog<FreeTextCity>(
      context: context,
      builder: (context) => const _FreeTextCityDialog(),
    );
    if (result != null && mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = searchCities(_query);
    final selected = widget.current == null
        ? null
        : cityForSettings(widget.current!);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.78,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('اختر مدينتك', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      'ابحث بالعربية؛ إحداثيات المدينة محفوظة في '
                      'التطبيق وتعمل دون إنترنت.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SearchBar(
                      hintText: 'ابحث عن مدينة…',
                      elevation: const WidgetStatePropertyAll(0),
                      backgroundColor: WidgetStatePropertyAll(
                        theme.colorScheme.surfaceContainerLow,
                      ),
                      side: WidgetStatePropertyAll(
                        BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      leading: const Icon(Icons.search),
                      autoFocus: false,
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'لا مدينة بهذا الاسم في القائمة. '
                            'جرّب اسمًا آخر أو الإدخال اليدوي أسفل.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: results.length,
                        itemBuilder: (context, index) {
                          final city = results[index];
                          final isSelected = city == selected;
                          return ListTile(
                            leading: Icon(
                              isSelected
                                  ? Icons.check_circle
                                  : Icons.location_city_outlined,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            title: Text(city.arabicName),
                            subtitle: Text(city.arabicCountry),
                            onTap: () =>
                                Navigator.of(context).pop(ListedCity(city)),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: OutlinedButton.icon(
                  onPressed: _freeText,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('مدينتي غير موجودة — إدخال يدوي'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreeTextCityDialog extends StatefulWidget {
  const _FreeTextCityDialog();

  @override
  State<_FreeTextCityDialog> createState() => _FreeTextCityDialogState();
}

class _FreeTextCityDialogState extends State<_FreeTextCityDialog> {
  final _city = TextEditingController();
  final _country = TextEditingController();

  @override
  void dispose() {
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إدخال مدينة يدويًا'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'اكتب اسم المدينة والدولة بالإنجليزية كما تعرفهما '
            'خدمة المواقيت. بلا إحداثيات معروفة، سيستخدم '
            'الحساب على الجهاز إحداثيات القاهرة احتياطيًا، '
            'لذلك القائمة العربية أدق إن وُجدت مدينتك فيها.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _city,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'المدينة (بالإنجليزية)',
              hintText: 'Cairo',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _country,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'الدولة (بالإنجليزية)',
              hintText: 'Egypt',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop(
              FreeTextCity(
                _city.text.trim().isEmpty ? 'Cairo' : _city.text.trim(),
                _country.text.trim().isEmpty ? 'Egypt' : _country.text.trim(),
              ),
            );
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
