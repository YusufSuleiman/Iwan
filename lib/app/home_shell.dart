import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'theme.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/prayer_times/numerals.dart';
import '../features/qada/qada_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/stats/stats_screen.dart';
import '../features/today/today_screen.dart';
import '../features/worship/worship_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});

  final AppState state;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  var _index = 0;
  var _showingCatchUpNotice = false;
  var _catchUpCheckScheduled = false;

  @override
  void initState() {
    super.initState();
    // لمس إشعار صلاة يفتح شاشة اليوم.
    widget.state.todayTabRequests.addListener(_openToday);
    widget.state.worshipTabRequests.addListener(_openWorship);
    widget.state.addListener(_scheduleCatchUpNoticeCheck);
    _scheduleCatchUpNoticeCheck();
  }

  @override
  void didUpdateWidget(HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.todayTabRequests.removeListener(_openToday);
      oldWidget.state.worshipTabRequests.removeListener(_openWorship);
      oldWidget.state.removeListener(_scheduleCatchUpNoticeCheck);
      widget.state.todayTabRequests.addListener(_openToday);
      widget.state.worshipTabRequests.addListener(_openWorship);
      widget.state.addListener(_scheduleCatchUpNoticeCheck);
      _scheduleCatchUpNoticeCheck();
    }
  }

  @override
  void dispose() {
    widget.state.todayTabRequests.removeListener(_openToday);
    widget.state.worshipTabRequests.removeListener(_openWorship);
    widget.state.removeListener(_scheduleCatchUpNoticeCheck);
    super.dispose();
  }

  /// رسالة فوائت فترة الغياب: واحدة مجمّعة بالعدد، تظهر
  /// بعد أول إطار حتى لا تُبنى أثناء بناء الشاشة، وتُقرّ
  /// عند إغلاقها فقط فلا تتكرر عند إعادة الفتح.
  void _scheduleCatchUpNoticeCheck() {
    if (_catchUpCheckScheduled || _showingCatchUpNotice) return;
    if (widget.state.pendingAutoQadaCatchUpNoticeCount == 0) return;
    _catchUpCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _catchUpCheckScheduled = false;
      _showCatchUpNoticeIfNeeded();
    });
  }

  Future<void> _showCatchUpNoticeIfNeeded() async {
    if (!mounted || _showingCatchUpNotice) return;
    final count = widget.state.pendingAutoQadaCatchUpNoticeCount;
    if (count == 0) return;
    _showingCatchUpNotice = true;
    final numerals = widget.state.settings.numerals;
    final countLabel = switch (count) {
      1 => 'صلاة فائتة واحدة',
      2 => 'صلاتان فائتتان',
      >= 3 && <= 10 => '${formatNumber(count, numerals)} صلوات فائتة',
      _ => '${formatNumber(count, numerals)} صلاة فائتة',
    };
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('فوائت فترة الغياب'),
        content: Text(
          'أثناء غيابك أُضيفت $countLabel إلى «المتبقي عليك» '
          'بتاريخها الأصلي. يمكنك مراجعتها في تبويب القضاء، '
          'والتراجع عن أي صلاة صلّيتها ونسيت تسجيلها.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('حسنًا'),
          ),
        ],
      ),
    );
    _showingCatchUpNotice = false;
    await widget.state.acknowledgeAutoQadaCatchUpNotice(count);
    // ما أُضيف أثناء عرض الرسالة يظهر في رسالة تالية.
    _scheduleCatchUpNoticeCheck();
  }

  void _openToday() {
    if (mounted) setState(() => _index = 0);
  }

  void _openWorship() {
    if (mounted) setState(() => _index = 3);
  }

  late final _screens = <Widget>[
    TodayScreen(state: widget.state),
    CalendarScreen(state: widget.state),
    QadaScreen(state: widget.state),
    WorshipScreen(state: widget.state),
    StatsScreen(state: widget.state),
    SettingsScreen(state: widget.state),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final scaler = MediaQuery.textScalerOf(context).scale(1);
    final narrowNav = MediaQuery.sizeOf(context).width < 380 || scaler > 1.15;
    return Scaffold(
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final loadError = widget.state.dataLoadError;
          return Column(
            children: [
              if (loadError != null)
                SafeArea(
                  bottom: false,
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: scheme.onErrorContainer,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            loadError,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onErrorContainer,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: IndexedStack(index: _index, children: _screens),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          margin: EdgeInsets.fromLTRB(
            narrowNav ? 8 : 16,
            6,
            narrowNav ? 8 : 16,
            10,
          ),
          decoration: BoxDecoration(
            color: IwanPalette.of(context).nav,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: scheme.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: NavigationBarTheme(
              // ست وجهات على شاشة ضيقة أو خط كبير: تسمية
              // المختارة فقط وبحجم فعلي ثابت حتى لا تلتف
              // التسمية سطرين أو تفيض.
              data: narrowNav
                  ? theme.navigationBarTheme.copyWith(
                      labelTextStyle: WidgetStateProperty.resolveWith(
                        (states) => TextStyle(
                          fontSize: 11.5 / scaler,
                          color: states.contains(WidgetState.selected)
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : theme.navigationBarTheme,
              child: NavigationBar(
                labelBehavior: narrowNav
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : NavigationDestinationLabelBehavior.alwaysShow,
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.wb_sunny_outlined),
                    selectedIcon: Icon(Icons.wb_sunny),
                    label: 'اليوم',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.calendar_month_outlined),
                    selectedIcon: Icon(Icons.calendar_month),
                    label: 'التقويم',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history),
                    label: 'القضاء',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.favorite_outline),
                    selectedIcon: Icon(Icons.favorite),
                    label: 'عبادات',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.bar_chart_outlined),
                    selectedIcon: Icon(Icons.bar_chart),
                    label: 'إحصائيات',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(Icons.settings),
                    label: 'الإعدادات',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
