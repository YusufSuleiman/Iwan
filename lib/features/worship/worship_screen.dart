import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class WorshipScreen extends StatelessWidget {
  const WorshipScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'عبادات متكررة',
      icon: Icons.favorite_outline,
      message:
          'هنا ستتابع الصدقة والصيام بإيقاعهما: '
          'أسبوعيًا أو شهريًا، والاثنين والخميس، والأيام البيض.',
    );
  }
}
