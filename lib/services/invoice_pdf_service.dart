import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/karobar_models.dart';
import 'dm_order_parser.dart';

/// Generates branded A4 PDF invoices and opens the system PDF preview/share sheet.
class InvoicePdfService {
  const InvoicePdfService._();

  static final _violet = PdfColor.fromHex('#7C3AED');
  static final _obsidian = PdfColor.fromHex('#0B0A14');
  static final _gold = PdfColor.fromHex('#F59E0B');
  static final _slateBorder = PdfColor.fromHex('#CBD5E1');
  static final _muted = PdfColor.fromHex('#475569');

  /// Builds raw PDF bytes for [invoice].
  static Future<Uint8List> buildInvoicePdfBytes(InvoiceRecord invoice) async {
    final doc = pw.Document();
    final dateStr =
        '${invoice.createdAt.year}-${invoice.createdAt.month.toString().padLeft(2, '0')}-${invoice.createdAt.day.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              // Branded Header
              pw.Container(
                padding: const pw.EdgeInsets.all(18),
                decoration: pw.BoxDecoration(
                  color: _obsidian,
                  borderRadius: pw.BorderRadius.circular(10),
                  border: pw.Border.all(color: _violet, width: 1.5),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'KAROBAAR',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Digital Business Invoice',
                          style: pw.TextStyle(color: _gold, fontSize: 11),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          invoice.invoiceNumber,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Date: $dateStr',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 10,
                          ),
                        ),
                        pw.Text(
                          'Status: ${invoice.status.label}',
                          style: pw.TextStyle(
                            color: _gold,
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),

              // Customer & Channel Info
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: _slateBorder),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'BILLED TO',
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: _muted,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          _pdfSafe(invoice.customerName),
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        if (invoice.customerPhone.isNotEmpty)
                          pw.Text(
                            _pdfSafe(invoice.customerPhone),
                            style: pw.TextStyle(fontSize: 10.5, color: _muted),
                          ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'ORDER CHANNEL',
                          style: pw.TextStyle(
                            fontSize: 9,
                            color: _muted,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          invoice.channel.label,
                          style: pw.TextStyle(
                            fontSize: 11.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          invoice.ledgerUpdated
                              ? 'Ledger: Synced'
                              : 'Ledger: Pending',
                          style: pw.TextStyle(fontSize: 10, color: _muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 18),

              // Itemized Table
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  color: PdfColors.white,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10.5,
                ),
                headerDecoration: pw.BoxDecoration(color: _violet),
                cellStyle: const pw.TextStyle(fontSize: 10.5),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 7,
                ),
                border: pw.TableBorder.all(color: _slateBorder),
                headers: const ['Item', 'Qty', 'Unit Price', 'Line Total'],
                data: invoice.items.map((item) {
                  return [
                    _pdfSafe(item.name),
                    '${DmOrderParser.formatQty(item.quantity)} ${item.unit}',
                    DmOrderParser.formatPkr(item.unitPrice),
                    DmOrderParser.formatPkr(item.lineTotal),
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 16),

              // Totals Block
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Container(
                  width: 240,
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: _slateBorder),
                  ),
                  child: pw.Column(
                    children: [
                      _pdfRow(
                        'Subtotal',
                        DmOrderParser.formatPkr(invoice.subtotal),
                      ),
                      if (invoice.deliveryFee > 0)
                        _pdfRow(
                          'Delivery Fee',
                          DmOrderParser.formatPkr(invoice.deliveryFee),
                        ),
                      if (invoice.discount > 0)
                        _pdfRow(
                          'Discount',
                          '- ${DmOrderParser.formatPkr(invoice.discount)}',
                        ),
                      pw.Divider(color: _slateBorder),
                      _pdfRow(
                        'Total Amount',
                        DmOrderParser.formatPkr(invoice.grandTotal),
                        bold: true,
                      ),
                      _pdfRow(
                        'Paid',
                        DmOrderParser.formatPkr(invoice.paidAmount),
                      ),
                      _pdfRow(
                        'Balance Due',
                        DmOrderParser.formatPkr(invoice.balanceDue),
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ),
              pw.Spacer(),
              pw.Divider(color: _slateBorder),
              pw.Center(
                child: pw.Text(
                  'Generated by Karobaar - Your Digital Business Companion',
                  style: pw.TextStyle(fontSize: 9.5, color: _muted),
                ),
              ),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  /// Opens the native print / save-PDF / share dialog for [invoice].
  static Future<void> previewOrPrintInvoice(InvoiceRecord invoice) async {
    await Printing.layoutPdf(
      name: 'Karobaar_${invoice.invoiceNumber}.pdf',
      onLayout: (_) => buildInvoicePdfBytes(invoice),
    );
  }

  static pw.Widget _pdfRow(String label, String value, {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: bold ? 11.5 : 10,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: bold ? 11.5 : 10,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  /// Replaces characters outside basic Latin-1 so built-in Helvetica never throws.
  static String _pdfSafe(String text) {
    final buffer = StringBuffer();
    for (final rune in text.runes) {
      if (rune >= 32 && rune <= 255) {
        buffer.writeCharCode(rune);
      } else {
        buffer.write(' ');
      }
    }
    final cleaned = buffer.toString().replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    return cleaned.isEmpty ? 'Karobaar Customer' : cleaned;
  }
}
