import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'theme.dart';
import '../features/calendar/calendar_screen.dart';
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

  @override
  void initState() {
    super.initState();
    // لمس إشعار صلاة يفتح شاشة اليوم.
    widget.state.todayTabRequests.addListener(_openToday);
    widget.state.worshipTabRequests.addListener(_openWorship);
  }

  @override
  void dispose() {
    widget.state.todayTabRequests.removeListener(_openToday);
    widget.state.worshipTabRequests.removeListener(_openWorship);
    super.dispose();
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
      body: IndexedStack(index: _index, children: _screens),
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
