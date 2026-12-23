// حوارات كلمة مرور النسخة الاحتياطية: اختيار الحماية عند
// التصدير (مع تأكيد كلمة المرور وتحذير النسيان)، وإدخالها
// عند استيراد نسخة محمية.
import 'package:material_ui/material_ui.dart';

/// نتيجة اختيار حماية التصدير: [encrypted] false تعني نسخة
/// عادية، وtrue مع [password] نسخة محمية.
typedef ExportProtection = ({bool encrypted, String? password});

/// يعيد null إن ألغى المستخدم.
Future<ExportProtection?> showExportProtectionDialog(BuildContext context) {
  return showDialog<ExportProtection>(
    context: context,
    builder: (_) => const _ExportProtectionDialog(),
  );
}

/// يعيد كلمة المرور المدخلة، أو null إن ألغى المستخدم.
/// [wrongPassword] يعرض تنبيه محاولة سابقة خاطئة.
Future<String?> showImportPasswordDialog(
  BuildContext context, {
  bool wrongPassword = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ImportPasswordDialog(wrongPassword: wrongPassword),
  );
}

class _ExportProtectionDialog extends StatefulWidget {
  const _ExportProtectionDialog();

  @override
  State<_ExportProtectionDialog> createState() =>
      _ExportProtectionDialogState();
}

class _ExportProtectionDialogState extends State<_ExportProtectionDialog> {
  bool _encrypted = true;
  bool _showPassword = false;
  String? _error;
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_encrypted) {
      Navigator.of(context).pop((encrypted: false, password: null));
      return;
    }
    if (_password.text.length < 8) {
      setState(() => _error = 'كلمة المرور قصيرة؛ اجعلها ٨ أحرف على الأقل.');
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() => _error = 'كلمتا المرور غير متطابقتين.');
      return;
    }
    Navigator.of(context).pop((encrypted: true, password: _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('تصدير نسخة احتياطية'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: true,
                  label: Text('محمية بكلمة مرور'),
                  icon: Icon(Icons.lock_outline),
                ),
                ButtonSegment(
                  value: false,
                  label: Text('بدون حماية'),
                  icon: Icon(Icons.lock_open_outlined),
                ),
              ],
              selected: {_encrypted},
              onSelectionChanged: (selection) =>
                  setState(() => _encrypted = selection.first),
            ),
            const SizedBox(height: 16),
            if (_encrypted) ...[
              _PasswordField(
                controller: _password,
                label: 'كلمة المرور',
                show: _showPassword,
                onToggleShow: () =>
                    setState(() => _showPassword = !_showPassword),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              _PasswordField(
                controller: _confirm,
                label: 'تأكيد كلمة المرور',
                show: _showPassword,
                onToggleShow: () =>
                    setState(() => _showPassword = !_showPassword),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 12),
              Text(
                'احفظ كلمة المرور جيدًا؛ إن نسيتها فلن يمكن فتح '
                'النسخة أبدًا، ولا نستطيع استرجاعها لك.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  height: 1.6,
                ),
              ),
            ] else
              Text(
                'الملف سيكون نصيًا مقروءًا لأي من يفتحه، وقد '
                'يشمل موقعك. احفظه في مكان خاص.',
                style: theme.textTheme.bodySmall?.copyWith(height: 1.6),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _submit, child: const Text('متابعة')),
      ],
    );
  }
}

class _ImportPasswordDialog extends StatefulWidget {
  const _ImportPasswordDialog({required this.wrongPassword});

  final bool wrongPassword;

  @override
  State<_ImportPasswordDialog> createState() => _ImportPasswordDialogState();
}

class _ImportPasswordDialogState extends State<_ImportPasswordDialog> {
  bool _showPassword = false;
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_password.text.isEmpty) return;
    Navigator.of(context).pop(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('نسخة محمية بكلمة مرور'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('أدخل كلمة مرور هذه النسخة لاستيرادها.'),
          const SizedBox(height: 16),
          _PasswordField(
            controller: _password,
            label: 'كلمة المرور',
            show: _showPassword,
            onToggleShow: () => setState(() => _showPassword = !_showPassword),
            autofocus: true,
            onSubmitted: (_) => _submit(),
          ),
          if (widget.wrongPassword) ...[
            const SizedBox(height: 12),
            Text(
              'كلمة المرور غير صحيحة، أو ملف النسخة تالف. '
              'حاول مرة أخرى.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(onPressed: _submit, child: const Text('فتح النسخة')),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.show,
    required this.onToggleShow,
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool show;
  final VoidCallback onToggleShow;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: !show,
      autofocus: autofocus,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      autocorrect: false,
      enableSuggestions: false,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          onPressed: onToggleShow,
          icon: Icon(show ? Icons.visibility_off : Icons.visibility),
          tooltip: show ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور',
        ),
      ),
    );
  }
}
