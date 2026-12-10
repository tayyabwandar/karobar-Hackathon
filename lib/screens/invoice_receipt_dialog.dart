import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/karobar_models.dart';
import '../services/dm_order_parser.dart';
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
    final amountCtrl = TextEditingController(
      text: invoice.balanceDue.round().toString(),
    );
    final noteCtrl = TextEditingController(text: 'WhatsApp invoice payment');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount Received (Rs)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final parsed = double.tryParse(amountCtrl.text.trim()) ?? 0;
      if (parsed > 0) {
        store.recordPayment(
          customerName: invoice.customerName,
          customerPhone: invoice.customerPhone,
          invoiceNumber: invoice.invoiceNumber,
          amount: parsed,
          note: noteCtrl.text.trim().isEmpty
              ? 'Payment for ${invoice.invoiceNumber}'
              : noteCtrl.text.trim(),
        );
      }
    }

    amountCtrl.dispose();
    noteCtrl.dispose();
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
