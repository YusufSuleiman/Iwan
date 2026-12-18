import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/placeholder_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderScreen(
      title: 'الإعدادات',
      icon: Icons.settings_outlined,
      message:
          'هنا ستختار مصدر المواقيت والموقع وطريقة الحساب '
          'ومذهب العصر، وتضبط التذكيرات.',
    );
  }
}
