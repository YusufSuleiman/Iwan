import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class QadaScreen extends StatelessWidget {
  const QadaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'القضاء',
      icon: Icons.history_outlined,
      message:
          'هنا ستظهر أرصدة الصلوات الفائتة، '
          'وإضافتها بالصلوات أو الأيام أو الشهور، '
          'وتسجيل ما قضيتَه منها.',
    );
  }
}
