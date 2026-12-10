import 'package:material_ui/material_ui.dart';

import '../models/karobar_models.dart';
import '../theme/karobar_theme.dart';

/// Shared KPI metric card styled with Dark Violet Slate surface & subtle border.
class KarobarMetricTile extends StatelessWidget {
  const KarobarMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.accent = KarobarColors.textPrimary,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: KarobarColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KarobarColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: KarobarColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders text with automatic RTL direction when Urdu/Arabic script is present.
class RtlAwareText extends StatelessWidget {
  const RtlAwareText(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final isRtl = KarobarTheme.containsRtl(text);
    return Text(
      text,
      textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// Shows a themed floating snackbar.
void showKarobarSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: RtlAwareText(message)));
}

/// Opens a lifecycle-safe dialog to add or edit an [OrderItem] without
/// disposing controllers before the exit animation completes.
Future<OrderItem?> showAddOrderItemDialog(
  BuildContext context, {
  String title = 'Add Line Item',
  String defaultUnit = 'pcs',
  String priceLabel = 'Unit Price (Rs)',
  OrderItem? initialItem,
  String confirmLabel = 'Add',
}) {
  return showDialog<OrderItem>(
    context: context,
    builder: (_) => _AddOrderItemDialog(
      title: title,
      defaultUnit: defaultUnit,
      priceLabel: priceLabel,
      initialItem: initialItem,
      confirmLabel: confirmLabel,
    ),
  );
}

class _AddOrderItemDialog extends StatefulWidget {
  const _AddOrderItemDialog({
    required this.title,
    required this.defaultUnit,
    required this.priceLabel,
    this.initialItem,
    required this.confirmLabel,
  });

  final String title;
  final String defaultUnit;
  final String priceLabel;
  final OrderItem? initialItem;
  final String confirmLabel;

  @override
  State<_AddOrderItemDialog> createState() => _AddOrderItemDialogState();
}

class _AddOrderItemDialogState extends State<_AddOrderItemDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _priceCtrl;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialItem;
    _nameCtrl = TextEditingController(text: initial?.name ?? '');
    _qtyCtrl = TextEditingController(
      text: initial != null
          ? (initial.quantity == initial.quantity.roundToDouble()
                ? initial.quantity.toInt().toString()
                : initial.quantity.toString())
          : '1',
    );
    _unitCtrl = TextEditingController(
      text: initial?.unit ?? widget.defaultUnit,
    );
    _priceCtrl = TextEditingController(
      text: initial != null
          ? (initial.unitPrice == initial.unitPrice.roundToDouble()
                ? initial.unitPrice.toInt().toString()
                : initial.unitPrice.toString())
          : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: KarobarColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Item Name'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(color: KarobarColors.textPrimary),
                    decoration: const InputDecoration(labelText: 'Qty'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _unitCtrl,
                    style: const TextStyle(color: KarobarColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Unit (kg/pcs)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(color: KarobarColors.textPrimary),
              decoration: InputDecoration(labelText: widget.priceLabel),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = _nameCtrl.text.trim();
            final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 1;
            final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;
            if (name.isEmpty || price <= 0) return;
            Navigator.of(context).pop(
              OrderItem(
                name: name,
                quantity: qty <= 0 ? 1 : qty,
                unit: _unitCtrl.text.trim().isEmpty
                    ? widget.defaultUnit
                    : _unitCtrl.text.trim(),
                unitPrice: price,
              ),
            );
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

/// Lifecycle-safe payment capture dialog returning `(amount, note)` or null.
Future<({double amount, String note})?> showRecordPaymentDialog(
  BuildContext context, {
  required String title,
  required String initialAmount,
  required String defaultNote,
  String amountLabel = 'Amount (Rs)',
  String noteLabel = 'Note',
}) {
  return showDialog<({double amount, String note})>(
    context: context,
    builder: (_) => _RecordPaymentDialog(
      title: title,
      initialAmount: initialAmount,
      defaultNote: defaultNote,
      amountLabel: amountLabel,
      noteLabel: noteLabel,
    ),
  );
}

class _RecordPaymentDialog extends StatefulWidget {
  const _RecordPaymentDialog({
    required this.title,
    required this.initialAmount,
    required this.defaultNote,
    required this.amountLabel,
    required this.noteLabel,
  });

  final String title;
  final String initialAmount;
  final String defaultNote;
  final String amountLabel;
  final String noteLabel;

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(text: widget.initialAmount);
    _noteCtrl = TextEditingController(text: widget.defaultNote);
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(color: KarobarColors.textPrimary),
            decoration: InputDecoration(labelText: widget.amountLabel),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            style: const TextStyle(color: KarobarColors.textPrimary),
            decoration: InputDecoration(labelText: widget.noteLabel),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
            if (amount <= 0) return;
            final note = _noteCtrl.text.trim().isEmpty
                ? widget.defaultNote
                : _noteCtrl.text.trim();
            Navigator.of(context).pop((amount: amount, note: note));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Lifecycle-safe single numeric input dialog.
Future<double?> showNumberInputDialog(
  BuildContext context, {
  required String title,
  required String labelText,
  required String initialValue,
  String confirmLabel = 'Update',
}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _NumberInputDialog(
      title: title,
      labelText: labelText,
      initialValue: initialValue,
      confirmLabel: confirmLabel,
    ),
  );
}

class _NumberInputDialog extends StatefulWidget {
  const _NumberInputDialog({
    required this.title,
    required this.labelText,
    required this.initialValue,
    required this.confirmLabel,
  });

  final String title;
  final String labelText;
  final String initialValue;
  final String confirmLabel;

  @override
  State<_NumberInputDialog> createState() => _NumberInputDialogState();
}

class _NumberInputDialogState extends State<_NumberInputDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(color: KarobarColors.textPrimary),
        decoration: InputDecoration(labelText: widget.labelText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final val = double.tryParse(_ctrl.text.trim());
            Navigator.of(context).pop(val);
          },
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
