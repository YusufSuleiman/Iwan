part of '../qada_screen.dart';

// جزء من شاشة القضاء: حوار التعديل اليدوي.

/// حوار التعديل اليدوي لصلاة واحدة مع سبب ومعاينة المتبقي الجديد.
class _AdjustDialog extends StatefulWidget {
  const _AdjustDialog({required this.state, required this.prayer});

  final AppState state;
  final PrayerId prayer;

  @override
  State<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends State<_AdjustDialog> {
  var _delta = 1;
  final _noteController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final numerals = widget.state.settings.numerals;
    final balance = widget.state.qadaBalances[widget.prayer];
    final newBalance = balance + _delta;
    return AlertDialog(
      title: Text('تعديل متبقي ${widget.prayer.arabicName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المتبقي الحالي ${formatNumber(balance, numerals)}، '
            'وسيصبح ${formatNumber(newBalance, numerals)}.',
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'إنقاص',
                onPressed: () => setState(() => _delta--),
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 72,
                child: Text(
                  _delta > 0
                      ? '+${formatNumber(_delta, numerals)}'
                      : '−${formatNumber(-_delta, numerals)}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'زيادة',
                onPressed: () => setState(() => _delta++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'سبب التعديل',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _delta == 0 || newBalance < 0 ? null : _confirm,
          child: const Text('حفظ التعديل'),
        ),
      ],
    );
  }

  Future<void> _confirm() async {
    final note = _noteController.text.trim();
    try {
      await widget.state.adjustQada(
        widget.prayer,
        _delta,
        note: note.isEmpty ? null : note,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } on QadaBalanceException catch (e) {
      setState(() => _error = e.message);
    }
  }
}
