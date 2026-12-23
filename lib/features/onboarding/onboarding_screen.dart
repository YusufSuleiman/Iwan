// إعداد أول تشغيل: خطوات عربية قصيرة (موقع، طريقة حساب،
// تذكيرات) قابلة للتخطي، وتظهر مرة واحدة للمستخدم الجديد.
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../shared/widgets/arch_card.dart';
import '../location/cities.dart';
import '../location/city_search.dart';
import '../prayer_times/prayer_models.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.state});

  final AppState state;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  late AppSettings _draft = widget.state.settings;
  var _page = 0;
  var _busy = false;
  String? _locationMessage;
  bool? _notificationsGranted;

  static const _pageCount = 3;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish({bool applyDraft = true}) async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.state.completeOnboarding(applyDraft ? _draft : null);
  }

  Future<void> _useGps() async {
    setState(() {
      _busy = true;
      _locationMessage = null;
    });
    void message(String text) {
      if (mounted) setState(() => _locationMessage = text);
    }

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          !await Geolocator.isLocationServiceEnabled()) {
        message(
          'تعذّر استخدام الموقع الآن؛ اختر مدينتك يدويًا '
          'أو أكمل بالقاهرة مؤقتًا.',
        );
        return;
      }
      // مهلة صريحة حتى لا يعلّق التحديد بلا نهاية.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      setState(() {
        _draft = _draft.copyWith(
          locationMode: LocationMode.gps,
          gpsLatitude: position.latitude,
          gpsLongitude: position.longitude,
        );
        _locationMessage = 'تم تحديد موقعك بنجاح.';
      });
    } catch (_) {
      message(
        'تعذّر تحديد الموقع الآن؛ اختر مدينتك يدويًا '
        'أو أكمل بالقاهرة مؤقتًا.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickCity() async {
    final selection = await showCitySearch(context, current: _draft);
    if (selection == null || !mounted) return;
    setState(() {
      _draft = selection.applyTo(_draft);
      _locationMessage = null;
    });
  }

  Future<void> _requestNotifications() async {
    final granted = await widget.state.notifications
        .requestNotificationsPermission();
    if (!mounted) return;
    setState(() => _notificationsGranted = granted ?? false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'إيوان',
                      style: theme.textTheme.headlineSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => _finish(applyDraft: false),
                    child: const Text('تخطي الإعداد'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  _locationPage(theme),
                  _calculationPage(theme),
                  _remindersPage(theme),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _pageCount; i++)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _page ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? scheme.primary
                                : scheme.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (_page > 0) ...[
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _pageController.previousPage(
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOut,
                                ),
                          child: const Text('السابق'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          onPressed: _busy
                              ? null
                              : _page == _pageCount - 1
                              ? _finish
                              : () => _pageController.nextPage(
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOut,
                                ),
                          child: Text(
                            _page == _pageCount - 1
                                ? 'ابدأ استخدام إيوان'
                                : 'التالي',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pageShell({
    required ThemeData theme,
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    // المحتوى متمركز عموديًا حتى لا يتكدس أعلى الشاشة ويترك
    // نصفها السفلي فارغًا؛ والتمرير يبقى متاحًا للشاشات القصيرة.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ArchCard(
                padding: const EdgeInsets.fromLTRB(28, 58, 28, 24),
                child: Column(
                  children: [
                    Icon(
                      icon,
                      size: 44,
                      color: IwanPalette.of(context).accentSoft,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: IwanColors.heroForeground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: IwanColors.heroForeground.withValues(alpha: 0.9),
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ...children,
            ],
          ),
        ),
      ),
    );
  }

  Widget _locationPage(ThemeData theme) {
    final city = cityForSettings(_draft);
    final usingGps =
        _draft.locationMode == LocationMode.gps && _draft.hasGpsCoordinates;
    return _pageShell(
      theme: theme,
      icon: Icons.mosque_outlined,
      title: 'أهلًا بك في إيوان',
      subtitle:
          'صلاتك على ميقاتها وعباداتك بثبات. '
          'نبدأ بموقعك حتى تكون المواقيت دقيقة.',
      children: [
        FilledButton.tonalIcon(
          onPressed: _busy ? null : _useGps,
          icon: const Icon(Icons.my_location),
          label: Text(usingGps ? 'تم تحديد موقعي ✓' : 'استخدام موقعي الحالي'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pickCity,
          icon: const Icon(Icons.location_city_outlined),
          label: Text(
            city != null
                ? 'مدينتي: ${city.label}'
                : _draft.locationMode == LocationMode.manual
                ? 'مدينتي: ${_draft.city}، ${_draft.country}'
                : 'اختيار مدينة يدويًا',
          ),
        ),
        if (_locationMessage != null) ...[
          const SizedBox(height: 12),
          Text(
            _locationMessage!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.65,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'يمكنك تغيير الموقع في أي وقت من الإعدادات. '
          'إن تخطيت هذه الخطوة تُستخدم القاهرة مؤقتًا.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.65,
          ),
        ),
      ],
    );
  }

  Widget _calculationPage(ThemeData theme) {
    return _pageShell(
      theme: theme,
      icon: Icons.calculate_outlined,
      title: 'طريقة الحساب',
      subtitle:
          'الافتراضيات مصرية غالبًا؛ عدّلها إن كنت تتبع '
          'طريقة أو مذهبًا آخر.',
      children: [
        Text('طريقة الحساب', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _draft.method.id,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: [
            for (final method in CalculationMethodOption.all)
              DropdownMenuItem(
                value: method.id,
                child: Text(method.arabicName, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) => setState(
            () => _draft = _draft.copyWith(
              method: CalculationMethodOption.byId(id),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('مذهب العصر', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<AsrMadhab>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: AsrMadhab.majority, label: Text('الجمهور')),
            ButtonSegment(value: AsrMadhab.hanafi, label: Text('الحنفية')),
          ],
          selected: {_draft.madhab},
          onSelectionChanged: (selection) =>
              setState(() => _draft = _draft.copyWith(madhab: selection.first)),
        ),
        const SizedBox(height: 20),
        Text('الأرقام', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<NumeralSystem>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: NumeralSystem.arabicIndic,
              label: Text('عربية ٠١٢٣'),
            ),
            ButtonSegment(
              value: NumeralSystem.western,
              label: Text('غربية 0123'),
            ),
          ],
          selected: {_draft.numerals},
          onSelectionChanged: (selection) => setState(
            () => _draft = _draft.copyWith(numerals: selection.first),
          ),
        ),
      ],
    );
  }

  Widget _remindersPage(ThemeData theme) {
    return _pageShell(
      theme: theme,
      icon: Icons.notifications_outlined,
      title: 'تذكيرات هادئة',
      subtitle:
          'إشعار عند دخول وقت الصلاة وتذكيرات ما دامت '
          'لم تُسجَّل، وتتوقف فور تسجيلها.',
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('تفعيل التذكيرات'),
          value: _draft.remindersEnabled,
          onChanged: (value) =>
              setState(() => _draft = _draft.copyWith(remindersEnabled: value)),
        ),
        if (_draft.remindersEnabled) ...[
          const SizedBox(height: 8),
          SegmentedButton<ReminderPattern>(
            showSelectedIcon: false,
            segments: [
              for (final pattern in ReminderPattern.values)
                ButtonSegment(value: pattern, label: Text(pattern.arabicName)),
            ],
            selected: {_draft.reminderPattern},
            onSelectionChanged: (selection) => setState(
              () => _draft = _draft.copyWith(reminderPattern: selection.first),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _draft.reminderPattern.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.65,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: _busy ? null : _requestNotifications,
            icon: const Icon(Icons.notifications_active_outlined),
            label: Text(
              _notificationsGranted == true
                  ? 'إذن الإشعارات ممنوح ✓'
                  : 'السماح بالإشعارات',
            ),
          ),
          if (_notificationsGranted == false) ...[
            const SizedBox(height: 8),
            Text(
              'لم يُمنح الإذن؛ يمكنك منحه لاحقًا من إعدادات '
              'التطبيق أو الهاتف، وستعمل بقية الميزات عاديًا.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.65,
              ),
            ),
          ],
        ],
      ],
    );
  }
}
