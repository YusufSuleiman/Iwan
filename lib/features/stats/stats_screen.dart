import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'إحصائيات',
      icon: Icons.bar_chart_outlined,
      message:
          'هنا سترى أكثر صلاة تتأخر عنها، '
          'ومتوسط تأخيرك عن الأذان، ونسبة صلاتك في المسجد.',
    );
  }
}
