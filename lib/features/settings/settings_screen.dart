import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../backup/backup.dart';
import '../backup/backup_crypto.dart';
import '../backup/backup_dialogs.dart';
import '../backup/backup_file.dart';
import '../location/cities.dart';
import '../location/city_search.dart';
import '../notifications/notification_service.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../worship/wird_models.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  String? _locationMessage;
  bool _locating = false;
  bool _backupBusy = false;
  NotificationPermissionStatus _permissionStatus =
      NotificationPermissionStatus.unknown;

  Future<void> _loadPermissionStatus() async {
    final status = await widget.state.notifications.permissionStatus();
    if (mounted) setState(() => _permissionStatus = status);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadPermissionStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // منح إذن من إعدادات النظام ثم العودة: تحديث الحالة المعروضة.
    if (state == AppLifecycleState.resumed) _loadPermissionStatus();
  }

  Future<void> _useGps() async {
    setState(() {
      _locating = true;
      _locationMessage = null;
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _locationMessage =
              'لم يُمنح إذن الموقع، فسنستخدم المدينة اليدوية. '
              'يمكنك منحه لاحقًا من إعدادات الهاتف.';
        });
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() {
          _locationMessage =
              'خدمة الموقع متوقفة على الهاتف، فسنستخدم المدينة اليدوية.';
        });
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      await widget.state.updateSettings(
        widget.state.settings.copyWith(
          locationMode: LocationMode.gps,
          latitude: position.latitude,
          longitude: position.longitude,
        ),
      );
      setState(() => _locationMessage = 'تم تحديث موقعك بنجاح.');
    } catch (_) {
      setState(() {
        _locationMessage = 'تعذّر تحديد الموقع الآن، فسنستخدم المدينة اليدوية.';
      });
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickCity() async {
    final selection = await showCitySearch(
      context,
      current: widget.state.settings,
    );
    if (selection == null || !mounted) return;
    await widget.state.updateSettings(selection.applyTo(widget.state.settings));
    setState(() => _locationMessage = 'تم حفظ المدينة.');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportBackup() async {
    final protection = await showExportProtectionDialog(context);
    if (protection == null || !mounted) return; // ألغى المستخدم.
    setState(() => _backupBusy = true);
    try {
      final backup = await widget.state.buildBackup();
      final content = protection.encrypted
          ? await encryptBackup(backup.encode(), protection.password!)
          : backup.encode();
      final saved = await saveBackupFile(
        backupFileName(DateTime.now()),
        content,
      );
      if (saved) {
        _showMessage(
          protection.encrypted
              ? 'تم حفظ النسخة الاحتياطية المحمية بكلمة مرور.'
              : 'تم حفظ النسخة الاحتياطية.',
        );
      }
    } on BackupException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('تعذّر إنشاء النسخة الاحتياطية. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _backupBusy = true);
    try {
      final raw = await openBackupFile();
      if (raw == null || !mounted) return; // ألغى المستخدم الاختيار.
      // نسخة محمية: مطالبة بكلمة المرور مع إعادة المحاولة عند
      // الخطأ، وفك التشفير قبل أي تحقق أو تغيير في البيانات.
      String? plain = raw;
      if (backupNeedsPassword(raw)) {
        plain = await _decryptWithPrompt(raw);
        if (plain == null || !mounted) return; // ألغى المستخدم.
      }
      // التحقق الكامل قبل أي تغيير في البيانات الحالية.
      final backup = IwanBackup.decode(plain);
      if (!mounted) return;
      final confirmed = await _confirmRestore(backup);
      if (confirmed != true) return;
      await widget.state.restoreBackup(backup);
      _showMessage('تم استيراد النسخة الاحتياطية.');
    } on BackupException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('تعذّر استيراد النسخة. لم تتغير بياناتك.');
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  /// يطالب بكلمة مرور النسخة المحمية ويفك تشفيرها، مع إعادة
  /// المطالبة عند كلمة خاطئة. يعيد null عند الإلغاء.
  Future<String?> _decryptWithPrompt(String raw) async {
    var wrongPassword = false;
    while (true) {
      final password = await showImportPasswordDialog(
        context,
        wrongPassword: wrongPassword,
      );
      if (password == null || !mounted) return null;
      try {
        return await decryptBackup(raw, password);
      } on BackupException catch (e) {
        // كلمة خاطئة أو ملف معبث به: إعادة المطالبة؛ غير ذلك
        // (ملف تالف البنية) يُعرض كما هو.
        if (!e.message.contains('كلمة المرور غير صحيحة')) rethrow;
        wrongPassword = true;
      }
    }
  }

  Future<bool?> _confirmRestore(IwanBackup backup) {
    final numerals = widget.state.settings.numerals;
    String count(int value) => formatNumber(value, numerals);
    final exported = backup.exportedAt.toLocal();
    final exportedLabel =
        '${count(exported.year)}/${count(exported.month)}/${count(exported.day)}';
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('استيراد نسخة احتياطية؟'),
        content: Text(
          'نسخة بتاريخ $exportedLabel فيها '
          '${count(backup.records.length)} سجل صلاة، و'
          '${count(backup.qadaMovements.length)} حركة قضاء، و'
          '${count(backup.worshipCheckIns.length)} تسجيل عبادة، '
          'وإعدادات التطبيق.\n\n'
          'الاستيراد يستبدل كل بياناتك الحالية ولا يدمجها. '
          'إن أردت الاحتفاظ بها، صدّر نسخة منها أولًا.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('استبدال واستيراد'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = widget.state;

    return SafeArea(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final settings = state.settings;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text('الإعدادات', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 20),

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
              const SizedBox(height: 24),

              _SectionTitle('مصدر المواقيت'),
              SegmentedButton<PrayerTimesSourceKind>(
                segments: const [
                  ButtonSegment(
                    value: PrayerTimesSourceKind.api,
                    label: Text('API'),
                    icon: Icon(Icons.cloud_outlined),
                  ),
                  ButtonSegment(
                    value: PrayerTimesSourceKind.local,
                    label: Text('حساب على الجهاز'),
                    icon: Icon(Icons.phone_android_outlined),
                  ),
                ],
                selected: {settings.source},
                onSelectionChanged: (selection) => state.updateSettings(
                  settings.copyWith(source: selection.first),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                settings.source == PrayerTimesSourceKind.api
                    ? 'تُجلب المواقيت من خدمة AlAdhan المجانية وتُخزَّن '
                          'على جهازك شهرًا كاملًا. يُرسَل للخدمة اسم '
                          'المدينة والدولة أو إحداثياتك فقط، وفقط في '
                          'هذا الوضع.'
                    : 'تُحسب المواقيت فلكيًا على جهازك، دون إنترنت '
                          'ودون إرسال موقعك لأي جهة.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),

              _SectionTitle('تذكيرات الصلاة'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تفعيل التذكيرات'),
                subtitle: const Text(
                  'إشعار عند دخول وقت الصلاة وتذكيرات هادئة '
                  'ما دامت لم تُسجَّل، وتتوقف فور تسجيلها.',
                ),
                value: settings.remindersEnabled,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(remindersEnabled: value),
                ),
              ),
              if (settings.remindersEnabled) ...[
                const SizedBox(height: 8),
                SegmentedButton<ReminderPattern>(
                  segments: [
                    for (final pattern in ReminderPattern.values)
                      ButtonSegment(
                        value: pattern,
                        label: Text(pattern.arabicName),
                      ),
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
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(hadithEnabled: value),
                ),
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
                granted: _permissionStatus.notificationsEnabled,
                onRequest: () async {
                  await state.notifications.requestNotificationsPermission();
                  await _loadPermissionStatus();
                  await state.rescheduleReminders();
                },
              ),
              _PermissionRow(
                label: 'الجدولة الدقيقة',
                granted: _permissionStatus.exactAlarmsAllowed,
                onRequest: () async {
                  await state.notifications.requestExactAlarmsPermission();
                  await _loadPermissionStatus();
                  await state.rescheduleReminders();
                },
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
              const SizedBox(height: 24),

              _SectionTitle('الموقع'),
              SegmentedButton<LocationMode>(
                segments: const [
                  ButtonSegment(
                    value: LocationMode.gps,
                    label: Text('GPS'),
                    icon: Icon(Icons.my_location_outlined),
                  ),
                  ButtonSegment(
                    value: LocationMode.manual,
                    label: Text('مدينة يدوية'),
                    icon: Icon(Icons.location_city_outlined),
                  ),
                ],
                selected: {settings.locationMode},
                onSelectionChanged: (selection) => state.updateSettings(
                  settings.copyWith(locationMode: selection.first),
                ),
              ),
              const SizedBox(height: 12),
              if (settings.locationMode == LocationMode.gps) ...[
                FilledButton.tonalIcon(
                  onPressed: _locating ? null : _useGps,
                  icon: _locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(
                    settings.hasCoordinates
                        ? 'تحديث موقعي الآن'
                        : 'تحديد موقعي الآن',
                  ),
                ),
                if (!settings.hasCoordinates)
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
                      onPressed: _pickCity,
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
              if (_locationMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _locationMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 24),

              _SectionTitle('طريقة الحساب'),
              DropdownButtonFormField<String>(
                initialValue: settings.method.id,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: [
                  for (final method in CalculationMethodOption.all)
                    DropdownMenuItem(
                      value: method.id,
                      child: Text(method.arabicName),
                    ),
                ],
                onChanged: (id) => state.updateSettings(
                  settings.copyWith(method: CalculationMethodOption.byId(id)),
                ),
              ),
              const SizedBox(height: 24),

              _SectionTitle('مذهب العصر'),
              SegmentedButton<AsrMadhab>(
                segments: const [
                  ButtonSegment(
                    value: AsrMadhab.majority,
                    label: Text('الجمهور'),
                  ),
                  ButtonSegment(
                    value: AsrMadhab.hanafi,
                    label: Text('الحنفية'),
                  ),
                ],
                selected: {settings.madhab},
                onSelectionChanged: (selection) => state.updateSettings(
                  settings.copyWith(madhab: selection.first),
                ),
              ),
              const SizedBox(height: 24),

              _SectionTitle('الأرقام'),
              SegmentedButton<NumeralSystem>(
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
                selected: {settings.numerals},
                onSelectionChanged: (selection) => state.updateSettings(
                  settings.copyWith(numerals: selection.first),
                ),
              ),
              const SizedBox(height: 24),

              _SectionTitle('تعديل التاريخ الهجري'),
              Text(
                'التاريخ الهجري حسابي وقد يختلف يومًا عن رؤية بلدك؛ '
                'يؤثر في الأيام البيض للصيام.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: [
                  ButtonSegment(
                    value: -1,
                    label: Text(formatNumber(-1, settings.numerals)),
                  ),
                  ButtonSegment(
                    value: 0,
                    label: Text(formatNumber(0, settings.numerals)),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text('+${formatNumber(1, settings.numerals)}'),
                  ),
                ],
                selected: {settings.hijriAdjustment},
                onSelectionChanged: (selection) => state.updateSettings(
                  settings.copyWith(hijriAdjustment: selection.first),
                ),
              ),
              const SizedBox(height: 24),

              _SectionTitle('تصنيف وقت الصلاة'),
              Text(
                'الظهر والعصر والمغرب تُعدّ «متأخرة في وقتها» بعد '
                'هذا الحدّ من الأذان، وفائتة عند الصلاة التالية. '
                'الفجر لا متأخرة فيه: في وقتها قبل الشروق وفائتة '
                'بعده. والعشاء في وقتها حتى ثلث الليل ومتأخرة '
                'بعده حتى فجر الغد وفائتة عنده، ويُحسب الثلث '
                'تلقائيًا من المغرب لفجر الغد. '
                'صلاة المسجد في وقتها دائمًا.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 8),
              _LateThresholdRow(
                value: settings.lateThresholdMinutes,
                numerals: settings.numerals,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(lateThresholdMinutes: value),
                ),
              ),
              const SizedBox(height: 24),

              _SectionTitle('ورد القرآن'),
              Text(
                'هدف يومي على المصحف المدني (٦٠٤ صفحات)، '
                'وتذكير مسائي اختياري إن لم يكتمل. '
                'التسجيل والموضع من شاشة العبادات.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<WirdGoalUnit>(
                segments: const [
                  ButtonSegment(
                    value: WirdGoalUnit.pages,
                    label: Text('بالصفحات'),
                  ),
                  ButtonSegment(
                    value: WirdGoalUnit.ajza,
                    label: Text('بالأجزاء'),
                  ),
                ],
                selected: {settings.wirdGoalUnit},
                onSelectionChanged: (selection) {
                  final unit = selection.first;
                  final pages = unit == WirdGoalUnit.ajza
                      ? ((settings.wirdDailyGoalPages / pagesPerJuz).ceil() *
                            pagesPerJuz)
                      : settings.wirdDailyGoalPages;
                  state.updateSettings(
                    settings.copyWith(
                      wirdGoalUnit: unit,
                      wirdDailyGoalPages: pages.clamp(1, mushafPages),
                    ),
                  );
                },
              ),
              _WirdGoalRow(
                label: settings.wirdGoalUnit == WirdGoalUnit.ajza
                    ? 'أجزاء في اليوم'
                    : 'صفحات في اليوم',
                value: settings.wirdGoalUnit == WirdGoalUnit.ajza
                    ? (settings.wirdDailyGoalPages / pagesPerJuz).ceil()
                    : settings.wirdDailyGoalPages,
                numerals: settings.numerals,
                min: 1,
                max: settings.wirdGoalUnit == WirdGoalUnit.ajza ? 30 : 100,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(
                    wirdDailyGoalPages:
                        settings.wirdGoalUnit == WirdGoalUnit.ajza
                        ? value * pagesPerJuz
                        : value,
                  ),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تذكير الورد'),
                subtitle: const Text('إن لم يكتمل هدف اليوم'),
                value: settings.wirdReminderEnabled,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(wirdReminderEnabled: value),
                ),
              ),
              if (settings.wirdReminderEnabled)
                _WirdGoalRow(
                  label: 'ساعة التذكير',
                  value: settings.wirdReminderHour,
                  numerals: settings.numerals,
                  min: 0,
                  max: 23,
                  onChanged: (value) => state.updateSettings(
                    settings.copyWith(wirdReminderHour: value),
                  ),
                ),
              const SizedBox(height: 24),

              _SectionTitle('تعديل المواقيت بالدقائق'),
              Text(
                'لمطابقة مسجدك المحلي إن اختلف بدقيقة أو أكثر. '
                'يُطبَّق على المصدرين.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              for (final prayer in PrayerId.values)
                _AdjustmentRow(
                  prayer: prayer,
                  value: settings.adjustmentFor(prayer),
                  numerals: settings.numerals,
                  onChanged: (value) {
                    final adjustments = {...settings.adjustments};
                    if (value == 0) {
                      adjustments.remove(prayer);
                    } else {
                      adjustments[prayer] = value;
                    }
                    state.updateSettings(
                      settings.copyWith(adjustments: adjustments),
                    );
                  },
                ),
              const SizedBox(height: 24),

              _SectionTitle('السنن والنوافل'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تتبع السنن اليومية'),
                subtitle: const Text(
                  'الرواتب والضحى والوتر في بطاقة أسفل صلوات اليوم. '
                  'مغلقة افتراضيًا؛ عند إغلاقها تختفي تمامًا ولا '
                  'تدخل في نسب الفرائض أبدًا، وإحصاؤها منفصل.',
                ),
                value: settings.sunnahEnabled,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(sunnahEnabled: value),
                ),
              ),
              if (settings.sunnahEnabled) ...[
                const SizedBox(height: 8),
                Text(
                  'راتبة الظهر القبلية',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(
                      value: 4,
                      label: Text(
                        '${formatNumber(4, settings.numerals)} ركعات قبل الظهر',
                      ),
                    ),
                    ButtonSegment(
                      value: 2,
                      label: Text(
                        '${formatNumber(2, settings.numerals)} ركعتان قبل الظهر',
                      ),
                    ),
                  ],
                  selected: {settings.sunnahDhuhrBeforeRakats},
                  onSelectionChanged: (selection) => state.updateSettings(
                    settings.copyWith(sunnahDhuhrBeforeRakats: selection.first),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  settings.sunnahDhuhrBeforeRakats == 4
                      ? 'أربع قبل الظهر وركعتان بعدها، فيكتمل مجموع '
                            'الرواتب ${formatNumber(12, settings.numerals)} ركعة: '
                            'ركعتان قبل الفجر، و${formatNumber(6, settings.numerals)} '
                            'مع الظهر، وركعتان بعد المغرب، وركعتان بعد العشاء.'
                      : 'ركعتان قبل الظهر وركعتان بعدها، فيكون مجموع '
                            'الرواتب ${formatNumber(10, settings.numerals)} ركعات.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
              ],
              const SizedBox(height: 24),

              _SectionTitle('النسخ الاحتياطي'),
              Text(
                'ملف واحد فيه سجلات الصلاة والقضاء والعبادات '
                'والإعدادات، تنقله لهاتف جديد أو تحفظه خارج '
                'التطبيق. يمكنك حمايته بكلمة مرور، وإلا فهو '
                'نصي مقروء وقد يشمل موقعك، فاحفظه في مكان خاص.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _backupBusy ? null : _exportBackup,
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('تصدير نسخة'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _backupBusy ? null : _importBackup,
                      icon: const Icon(Icons.download_outlined),
                      label: const Text('استيراد نسخة'),
                    ),
                  ),
                ],
              ),
              if (_backupBusy)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

/// حدّ التأخير بالدقائق: خطوات خمس دقائق بين ٥ و١٢٠.
class _LateThresholdRow extends StatelessWidget {
  const _LateThresholdRow({
    required this.value,
    required this.numerals,
    required this.onChanged,
  });

  final int value;
  final NumeralSystem numerals;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const Expanded(child: Text('متأخرة بعد الأذان بـ')),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > 5 ? () => onChanged(value - 5) : null,
        ),
        SizedBox(
          width: 86,
          child: Text(
            formatMinutes(value, numerals),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < 120 ? () => onChanged(value + 5) : null,
        ),
      ],
    );
  }
}

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow({
    required this.prayer,
    required this.value,
    required this.numerals,
    required this.onChanged,
  });

  final PrayerId prayer;
  final int value;
  final NumeralSystem numerals;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = value == 0
        ? formatNumber(0, numerals)
        : '${value > 0 ? '+' : '−'}${formatNumber(value.abs(), numerals)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(prayer.arabicName)),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value > -30 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 52,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: value < 30 ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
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

/// صف عدّاد بسيط لهدف الورد وساعة تذكيره.
class _WirdGoalRow extends StatelessWidget {
  const _WirdGoalRow({
    required this.label,
    required this.value,
    required this.numerals,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final NumeralSystem numerals;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text(
          formatNumber(value, numerals),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
