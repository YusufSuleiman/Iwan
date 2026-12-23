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

part 'widgets/appearance_section.dart';
part 'widgets/backup_section.dart';
part 'widgets/location_section.dart';
part 'widgets/prayer_times_section.dart';
part 'widgets/reminders_section.dart';
part 'widgets/section_title.dart';
part 'widgets/worship_settings_section.dart';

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

  Future<void> _requestNotificationsPermission() async {
    await widget.state.notifications.requestNotificationsPermission();
    await _loadPermissionStatus();
    await widget.state.rescheduleReminders();
  }

  Future<void> _requestExactAlarmsPermission() async {
    await widget.state.notifications.requestExactAlarmsPermission();
    await _loadPermissionStatus();
    await widget.state.rescheduleReminders();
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

  /// ما سيحدث فعلًا عند تعذّر GPS، بلا ادعاء استعمال مدينة
  /// يدوية والوضع باقٍ على GPS: آخر موقع محدد إن وُجد،
  /// وإلا القاهرة مؤقتًا حتى يحدد موقعه أو يختار مدينة.
  String get _gpsFallbackMessage => widget.state.settings.hasGpsCoordinates
      ? 'سنبقى على آخر موقع محدد حتى ينجح التحديث.'
      : 'ستُستخدم القاهرة مؤقتًا حتى تحدد موقعك أو تختار مدينة يدوية.';

  void _setLocationMessage(String message) {
    if (mounted) setState(() => _locationMessage = message);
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
        _setLocationMessage(
          'لم يُمنح إذن الموقع. $_gpsFallbackMessage '
          'يمكنك منحه لاحقًا من إعدادات الهاتف.',
        );
        return;
      }
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setLocationMessage(
          'خدمة الموقع متوقفة على الهاتف. $_gpsFallbackMessage',
        );
        return;
      }
      // مهلة صريحة: بلا مهلة قد يعلّق التحديد بلا نهاية
      // داخل مبنى أو بلا إشارة.
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 20),
        ),
      );
      await widget.state.updateSettings(
        widget.state.settings.copyWith(
          locationMode: LocationMode.gps,
          gpsLatitude: position.latitude,
          gpsLongitude: position.longitude,
        ),
      );
      _setLocationMessage('تم تحديث موقعك بنجاح.');
    } catch (_) {
      _setLocationMessage('تعذّر تحديد الموقع الآن. $_gpsFallbackMessage');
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
    _setLocationMessage('تم حفظ المدينة.');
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
      // لا تُحفظ نسخة أكبر من حد الاستيراد: اكتشاف ذلك عند
      // الاستيراد بعد فقدان الهاتف لا ينفع. المشفرة فُحصت
      // في encryptBackup قبل اشتقاق المفتاح، وهذا حارس أخير.
      ensureBackupWithinImportLimit(content);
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
    // قبل بدء الاستبدال فشل أي خطوة يعني بيانات لم تتغير؛
    // بعده رسالة restoreBackup نفسها تصف ما حدث، وأي خطأ
    // غير متوقع لا يجوز أن يدّعي سلامة البيانات.
    var restoreStarted = false;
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
      restoreStarted = true;
      final outcome = await widget.state.restoreBackup(backup);
      _showMessage(
        outcome.postCommitWarning
            ? 'تم استيراد النسخة الاحتياطية، لكن تعذّر تحديث '
                  'التذكيرات الآن. أعد فتح التطبيق.'
            : 'تم استيراد النسخة الاحتياطية.',
      );
    } on BackupException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage(
        restoreStarted
            ? 'تعذّر استيراد النسخة. تحقق من بياناتك وإعداداتك '
                  'قبل إعادة المحاولة.'
            : 'تعذّر استيراد النسخة. لم تتغير بياناتك.',
      );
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

              _AppearanceSection(state: state, settings: settings),
              const SizedBox(height: 24),
              _PrayerTimesSourceSection(state: state, settings: settings),
              const SizedBox(height: 24),
              _RemindersSection(
                state: state,
                settings: settings,
                permissionStatus: _permissionStatus,
                onRequestNotificationsPermission:
                    _requestNotificationsPermission,
                onRequestExactAlarmsPermission: _requestExactAlarmsPermission,
              ),
              const SizedBox(height: 24),
              _LocationSection(
                state: state,
                settings: settings,
                locating: _locating,
                locationMessage: _locationMessage,
                onUseGps: _useGps,
                onPickCity: _pickCity,
              ),
              const SizedBox(height: 24),
              _CalculationSection(state: state, settings: settings),
              const SizedBox(height: 24),
              _WirdSettingsSection(state: state, settings: settings),
              const SizedBox(height: 24),
              _TimeAdjustmentsSection(state: state, settings: settings),
              const SizedBox(height: 24),
              _SunnahSettingsSection(state: state, settings: settings),
              const SizedBox(height: 24),
              _BackupSection(
                backupBusy: _backupBusy,
                onExportBackup: _exportBackup,
                onImportBackup: _importBackup,
              ),
            ],
          );
        },
      ),
    );
  }
}
