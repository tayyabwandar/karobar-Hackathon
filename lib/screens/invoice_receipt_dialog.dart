import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/karobar_models.dart';
import '../services/dm_order_parser.dart';
import '../services/invoice_pdf_service.dart';
import '../services/karobar_store.dart';
import '../theme/karobar_theme.dart';
import '../widgets/karobar_widgets.dart';

/// Displays an itemized digital receipt with a Lottie verification badge,
/// 1-tap WhatsApp copy, and payment settlement actions.
Future<void> showInvoiceReceiptDialog(
  BuildContext context, {
  required InvoiceRecord invoice,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return Consumer<KarobarStore>(
        builder: (context, store, _) {
          final latest = store.invoices.firstWhere(
            (inv) => inv.invoiceNumber == invoice.invoiceNumber,
            orElse: () => invoice,
          );
          return _InvoiceReceiptDialog(invoice: latest);
        },
      );
    },
  );
}

class _InvoiceReceiptDialog extends StatelessWidget {
  const _InvoiceReceiptDialog({required this.invoice});

  final InvoiceRecord invoice;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (invoice.status) {
      InvoiceStatus.paid => KarobarColors.success,
      InvoiceStatus.partial => KarobarColors.accentSecondary,
      InvoiceStatus.unpaid => KarobarColors.danger,
    };

    return Dialog(
      backgroundColor: KarobarColors.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: KarobarColors.borderSubtle),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Violet-accented header banner with Lottie confirmation check
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    KarobarColors.accentPrimary.withValues(alpha: 0.35),
                    KarobarColors.bgSurfaceElevated,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                border: const Border(
                  bottom: BorderSide(color: KarobarColors.borderSubtle),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Lottie.asset(
                        'assets/animations/invoice_success.json',
                        width: 34,
                        height: 34,
                        repeat: false,
                        frameRate: FrameRate.max,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Karobaar Digital Invoice',
                          style: TextStyle(
                            color: KarobarColors.accentSecondaryLight,
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Text(
                          invoice.status.label,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: KarobarColors.textSecondary,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        invoice.invoiceNumber,
                        style: const TextStyle(
                          color: KarobarColors.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Channel: ${invoice.channel.label}',
                        style: const TextStyle(
                          color: KarobarColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: KarobarColors.bgCanvas,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: KarobarColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.person_outline_rounded,
                          color: KarobarColors.accentSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RtlAwareText(
                                invoice.customerName,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: KarobarColors.textPrimary,
                                ),
                              ),
                              if (invoice.customerPhone.isNotEmpty)
                                Text(
                                  invoice.customerPhone,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: KarobarColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  const Text(
                    'Order Details',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: KarobarColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...invoice.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RtlAwareText(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: KarobarColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${DmOrderParser.formatQty(item.quantity)} ${item.unit} × ${DmOrderParser.formatPkr(item.unitPrice)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: KarobarColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            DmOrderParser.formatPkr(item.lineTotal),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: KarobarColors.accentSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 22),

                  _SummaryRow(
                    label: 'Subtotal',
                    value: DmOrderParser.formatPkr(invoice.subtotal),
                  ),
                  if (invoice.deliveryFee > 0)
                    _SummaryRow(
                      label: 'Delivery Fee',
                      value: DmOrderParser.formatPkr(invoice.deliveryFee),
                    ),
                  if (invoice.discount > 0)
                    _SummaryRow(
                      label: 'Discount',
                      value: '- ${DmOrderParser.formatPkr(invoice.discount)}',
                      valueColor: KarobarColors.success,
                    ),
                  const SizedBox(height: 6),
                  _SummaryRow(
                    label: 'Total Amount',
                    value: DmOrderParser.formatPkr(invoice.grandTotal),
                    isBold: true,
                  ),
                  _SummaryRow(
                    label: 'Paid',
                    value: DmOrderParser.formatPkr(invoice.paidAmount),
                    valueColor: KarobarColors.success,
                  ),
                  _SummaryRow(
                    label: 'Balance Due',
                    value: DmOrderParser.formatPkr(invoice.balanceDue),
                    isBold: true,
                    valueColor: invoice.balanceDue > 0
                        ? KarobarColors.danger
                        : KarobarColors.success,
                  ),
                  const SizedBox(height: 18),

                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: KarobarColors.accentPrimary,
                      foregroundColor: KarobarColors.textPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () async {
                      final text = DmOrderParser.formatWhatsAppInvoice(invoice);
                      await Clipboard.setData(ClipboardData(text: text));
                      if (!context.mounted) return;
                      showKarobarSnack(
                        context,
                        'WhatsApp invoice copied to clipboard!',
                      );
                    },
                    icon: const Icon(
                      Icons.copy_rounded,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    label: const Text('Copy WhatsApp Receipt'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KarobarColors.textPrimary,
                      side: const BorderSide(
                        color: KarobarColors.accentSecondary,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () =>
                        InvoicePdfService.previewOrPrintInvoice(invoice),
                    icon: const Icon(
                      Icons.picture_as_pdf_rounded,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    label: const Text('Generate PDF Invoice'),
                  ),
                  if (!invoice.ledgerUpdated) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KarobarColors.accentSecondaryLight,
                        side: const BorderSide(
                          color: KarobarColors.accentSecondaryLight,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        final ok = context
                            .read<KarobarStore>()
                            .syncInvoiceToLedger(invoice.invoiceNumber);
                        if (ok) {
                          showKarobarSnack(
                            context,
                            '${invoice.invoiceNumber} posted to Ledger!',
                          );
                        }
                      },
                      icon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                      label: const Text('Update Ledger'),
                    ),
                  ],
                  if (invoice.balanceDue > 0.01) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: KarobarColors.textPrimary,
                        side: const BorderSide(
                          color: KarobarColors.accentPrimary,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => _promptSettlePayment(context, invoice),
                      icon: const Icon(
                        Icons.payments_outlined,
                        color: KarobarColors.accentSecondary,
                      ),
                      label: const Text('Record Payment'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: KarobarColors.accentSecondaryLight,
                            side: const BorderSide(
                              color: KarobarColors.borderSubtle,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onPressed: () =>
                              showEditInvoiceDialog(context, invoice: invoice),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Edit'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: KarobarColors.danger,
                            side: BorderSide(
                              color: KarobarColors.danger.withValues(alpha: 0.6),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          onPressed: () async {
                            final deleted = await confirmAndDeleteInvoice(
                              context,
                              invoice: invoice,
                            );
                            if (deleted && context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                          ),
                          label: const Text('Delete'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _promptSettlePayment(
    BuildContext context,
    InvoiceRecord invoice,
  ) async {
    final store = context.read<KarobarStore>();
    final result = await showRecordPaymentDialog(
      context,
      title: 'Record Payment',
      initialAmount: invoice.balanceDue.round().toString(),
      defaultNote: 'WhatsApp invoice payment',
      amountLabel: 'Amount Received (Rs)',
    );
    if (result != null) {
      store.recordPayment(
        customerName: invoice.customerName,
        customerPhone: invoice.customerPhone,
        invoiceNumber: invoice.invoiceNumber,
        amount: result.amount,
        note: result.note,
      );
    }
  }
}

/// Prompts for confirmation and deletes [invoice] from [KarobarStore].
Future<bool> confirmAndDeleteInvoice(
  BuildContext context, {
  required InvoiceRecord invoice,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete ${invoice.invoiceNumber}?'),
      content: Text(
        'Remove invoice for ${invoice.customerName} '
        '(${DmOrderParser.formatPkr(invoice.grandTotal)})? '
        'Linked ledger entries will also be removed.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: KarobarColors.danger,
            foregroundColor: KarobarColors.textPrimary,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return false;
  final deleted = context.read<KarobarStore>().deleteInvoice(
    invoice.invoiceNumber,
  );
  if (deleted) {
    showKarobarSnack(context, 'Deleted invoice ${invoice.invoiceNumber}');
  }
  return deleted;
}

/// Opens a lifecycle-safe dialog to edit an existing [InvoiceRecord].
Future<void> showEditInvoiceDialog(
  BuildContext context, {
  required InvoiceRecord invoice,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EditInvoiceDialog(invoice: invoice),
  );
}

class _EditInvoiceDialog extends StatefulWidget {
  const _EditInvoiceDialog({required this.invoice});

  final InvoiceRecord invoice;

  @override
  State<_EditInvoiceDialog> createState() => _EditInvoiceDialogState();
}

class _EditInvoiceDialogState extends State<_EditInvoiceDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _deliveryCtrl;
  late final TextEditingController _discountCtrl;
  late final TextEditingController _paidCtrl;
  late OrderChannel _channel;
  late List<OrderItem> _items;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final inv = widget.invoice;
    _nameCtrl = TextEditingController(text: inv.customerName);
    _phoneCtrl = TextEditingController(text: inv.customerPhone);
    _deliveryCtrl = TextEditingController(text: _numStr(inv.deliveryFee));
    _discountCtrl = TextEditingController(text: _numStr(inv.discount));
    _paidCtrl = TextEditingController(text: _numStr(inv.paidAmount));
    _channel = inv.channel;
    _items = List<OrderItem>.from(inv.items);
  }

  String _numStr(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _deliveryCtrl.dispose();
    _discountCtrl.dispose();
    _paidCtrl.dispose();
    super.dispose();
  }

  double get _deliveryFee =>
      (double.tryParse(_deliveryCtrl.text.trim()) ?? 0).clamp(0.0, 9999999.0);

  double get _discount =>
      (double.tryParse(_discountCtrl.text.trim()) ?? 0).clamp(0.0, 9999999.0);

  double get _subtotal => _items.fold(0, (sum, item) => sum + item.lineTotal);

  double get _grandTotal {
    final total = _subtotal + _deliveryFee - _discount;
    return total < 0 ? 0 : total;
  }

  double get _paidAmount =>
      (double.tryParse(_paidCtrl.text.trim()) ?? 0).clamp(0.0, _grandTotal);

  double get _balanceDue {
    final due = _grandTotal - _paidAmount;
    return due < 0 ? 0 : due;
  }

  Future<void> _addItem() async {
    final created = await showAddOrderItemDialog(context);
    if (!mounted || created == null) return;
    setState(() {
      _items.add(created);
      _errorText = null;
    });
  }

  Future<void> _editItem(int index) async {
    final edited = await showAddOrderItemDialog(
      context,
      title: 'Edit Line Item',
      initialItem: _items[index],
      confirmLabel: 'Save',
    );
    if (!mounted || edited == null) return;
    setState(() {
      _items[index] = edited;
      _errorText = null;
    });
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'Customer name is required.');
      return;
    }
    if (_items.isEmpty) {
      setState(() => _errorText = 'Add at least one line item.');
      return;
    }

    final updated = widget.invoice.copyWith(
      customerName: name,
      customerPhone: _phoneCtrl.text.trim(),
      channel: _channel,
      items: List.unmodifiable(_items),
      deliveryFee: _deliveryFee,
      discount: _discount,
      paidAmount: _paidAmount,
    );

    context.read<KarobarStore>().updateInvoice(updated);
    Navigator.of(context).pop();
    showKarobarSnack(
      context,
      'Updated invoice ${widget.invoice.invoiceNumber}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${widget.invoice.invoiceNumber}'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameCtrl,
                style: const TextStyle(color: KarobarColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Customer Name',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: KarobarColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<OrderChannel>(
                initialValue: _channel,
                dropdownColor: KarobarColors.bgSurfaceElevated,
                style: const TextStyle(color: KarobarColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Channel',
                  isDense: true,
                ),
                items: OrderChannel.values
                    .map(
                      (c) => DropdownMenuItem(value: c, child: Text(c.label)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _channel = val);
                },
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Line Items',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: KarobarColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _addItem,
                    icon: const Icon(Icons.add_circle_outline, size: 17),
                    label: const Text('Add Item'),
                  ),
                ],
              ),
              ...List.generate(_items.length, (index) {
                final item = _items[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
                  decoration: BoxDecoration(
                    color: KarobarColors.bgCanvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: KarobarColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RtlAwareText(
                              item.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                                color: KarobarColors.textPrimary,
                              ),
                            ),
                            Text(
                              '${DmOrderParser.formatQty(item.quantity)} ${item.unit} × ${DmOrderParser.formatPkr(item.unitPrice)} = ${DmOrderParser.formatPkr(item.lineTotal)}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: KarobarColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit item',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _editItem(index),
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 17,
                          color: KarobarColors.accentSecondaryLight,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove item',
                        visualDensity: VisualDensity.compact,
                        onPressed: _items.length > 1
                            ? () => setState(() => _items.removeAt(index))
                            : null,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 17,
                          color: _items.length > 1
                              ? KarobarColors.danger
                              : KarobarColors.textSecondary.withValues(
                                  alpha: 0.4,
                                ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _deliveryCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Delivery',
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _discountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Discount',
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _paidCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Paid (Rs)',
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: KarobarColors.accentPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: KarobarColors.accentPrimary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total: ${DmOrderParser.formatPkr(_grandTotal)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: KarobarColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Due: ${DmOrderParser.formatPkr(_balanceDue)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: _balanceDue > 0.01
                            ? KarobarColors.danger
                            : KarobarColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorText!,
                  style: const TextStyle(
                    color: KarobarColors.danger,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save Changes')),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 15 : 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: KarobarColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 16 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: valueColor ?? KarobarColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
