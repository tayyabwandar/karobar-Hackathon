import '../models/karobar_models.dart';

/// Sample DM template for quick 1-tap demos in the automator.
class DmSampleTemplate {
  const DmSampleTemplate({
    required this.title,
    required this.channel,
    required this.message,
  });

  final String title;
  final OrderChannel channel;
  final String message;
}

/// Parses incoming WhatsApp, Instagram, and Facebook order messages in English,
/// Roman Urdu, and Urdu into structured [ParsedOrder] records.
class DmOrderParser {
  const DmOrderParser._();

  static const List<DmSampleTemplate> sampleTemplates = [
    DmSampleTemplate(
      title: 'WhatsApp Grocery Order',
      channel: OrderChannel.whatsapp,
      message: '''Name: Haji Aslam General Store
Phone: 0300-4521890
5 kg Basmati Rice @ 380
10 kg Sugar @ 155
4 bottle Cooking Oil @ 520
Delivery: 250
Advance: 2000''',
    ),
    DmSampleTemplate(
      title: 'Instagram Boutique DM',
      channel: OrderChannel.instagram,
      message: '''Customer: Sana Tariq (@sana.styles)
Phone: 0321-8891204
2x Embroidered Lawn Suit @ 4200
1x Chiffon Dupatta @ 1450
DC: 250
Discount: 350
Paid: 5000''',
    ),
    DmSampleTemplate(
      title: 'Credit / Ledger Order',
      channel: OrderChannel.whatsapp,
      message: '''Bilal Ahmed
0333-9120455
2 bag Flour @ 1650
3 pack Tea Leaves @ 480
6 pcs Milk Pack @ 290
Add to credit ledger''',
    ),
    DmSampleTemplate(
      title: 'Wholesale Kiryana Order',
      channel: OrderChannel.whatsapp,
      message: '''Name: Madina Kiryana Store
Phone: 0302-5544332
10 kg Basmati Rice @ 385
15 kg Sugar @ 155
6 bottle Cooking Oil @ 540
Delivery: 200
Advance: 3000''',
    ),
  ];

  static final RegExp _phoneRegex = RegExp(r'(?:\+92|0)?3\d{2}[-\s]?\d{7}');
  static final RegExp _handleRegex = RegExp(r'@([A-Za-z0-9._]{3,})');

  static const _unitKeywords = <String, String>{
    'kg': 'kg',
    'kilo': 'kg',
    'کلو': 'kg',
    'pcs': 'pcs',
    'pc': 'pcs',
    'piece': 'pcs',
    'pieces': 'pcs',
    'عدد': 'pcs',
    'پیس': 'pcs',
    'box': 'box',
    'boxes': 'box',
    'ڈبہ': 'box',
    'ڈبے': 'box',
    'bag': 'bag',
    'bags': 'bag',
    'تھیلا': 'bag',
    'تھیلے': 'bag',
    'pack': 'pack',
    'packs': 'pack',
    'packet': 'pack',
    'پیکٹ': 'pack',
    'bottle': 'bottle',
    'bottles': 'bottle',
    'بوتل': 'bottle',
    'suit': 'suit',
    'suits': 'suit',
    'سوٹ': 'suit',
    'dozen': 'dozen',
    'درجن': 'dozen',
    'meter': 'meter',
    'meters': 'meter',
    'میٹر': 'meter',
  };

  /// Converts a raw DM message into a structured [ParsedOrder].
  static ParsedOrder parse(
    String rawInput, {
    OrderChannel channel = OrderChannel.whatsapp,
  }) {
    final normalized = normalizeDigits(rawInput).trim();
    final lines = normalized
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    String customerName = '';
    String customerPhone = '';
    double deliveryFee = 0;
    double discount = 0;
    double paidAmount = 0;
    bool explicitCredit = false;
    final items = <OrderItem>[];
    final extraNotes = <String>[];

    // Extract phone anywhere in the message first.
    final phoneMatch = _phoneRegex.firstMatch(normalized);
    if (phoneMatch != null) {
      customerPhone = phoneMatch.group(0)!.replaceAll(RegExp(r'\s+'), '');
    }

    for (final rawLine in lines) {
      final line = rawLine
          .replaceFirst(RegExp(r'^(?:[-•*]+|\d+[.)]+)\s*'), '')
          .trim();
      if (line.isEmpty) continue;

      final lower = line.toLowerCase();

      // Explicit customer name line
      final namePrefixMatch = RegExp(
        r'^(?:name|customer|from|client|نام|کسٹمر|خریدار)\s*[:：-]\s*(.+)$',
        caseSensitive: false,
      ).firstMatch(line);
      if (namePrefixMatch != null) {
        customerName = _cleanCustomerName(namePrefixMatch.group(1)!);
        continue;
      }

      // Explicit phone line
      if (RegExp(
        r'^(?:phone|mobile|cell|contact|tel|فون|موبائل|نمبر)\s*[:：-]?',
        caseSensitive: false,
      ).hasMatch(line)) {
        final match = _phoneRegex.firstMatch(line);
        if (match != null) {
          customerPhone = match.group(0)!.replaceAll(RegExp(r'\s+'), '');
        }
        continue;
      }

      // Pure phone number line
      if (_phoneRegex.hasMatch(line) &&
          line.replaceAll(_phoneRegex, '').trim().isEmpty) {
        continue;
      }

      // Delivery fee line
      final deliveryVal = _extractKeywordAmount(line, [
        'delivery charges',
        'delivery fee',
        'delivery',
        'dc',
        'ڈلیوری چارجز',
        'ڈلیوری',
        'کرایہ',
      ]);
      if (deliveryVal != null) {
        deliveryFee += deliveryVal;
        continue;
      }

      // Discount line
      final discountVal = _extractKeywordAmount(line, [
        'discount',
        'disc',
        'less',
        'ڈسکاؤنٹ',
        'رعایت',
        'کمی',
      ]);
      if (discountVal != null) {
        discount += discountVal;
        continue;
      }

      // Advance / Paid amount line
      final paidVal = _extractKeywordAmount(line, [
        'advance',
        'paid',
        'received',
        'deposit',
        'ایڈوانس',
        'وصول',
        'جمع',
        'ادائیگی',
      ]);
      if (paidVal != null) {
        paidAmount += paidVal;
        continue;
      }

      // Credit / Ledger intent
      if (lower.contains('udhaar') ||
          lower.contains('udhar') ||
          lower.contains('khata') ||
          lower.contains('credit') ||
          lower.contains('ledger') ||
          line.contains('ادھار') ||
          line.contains('کھاتہ')) {
        explicitCredit = true;
        extraNotes.add(line);
        continue;
      }

      // Try parsing as an order item (supports comma-separated items too).
      final segments = line.contains(',') && !RegExp(r'\d,\d{3}').hasMatch(line)
          ? line.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty)
          : [line];

      bool lineHadItems = false;
      for (final segment in segments) {
        final parsedItem = parseItemSegment(segment);
        if (parsedItem != null) {
          items.add(parsedItem);
          lineHadItems = true;
        }
      }
      if (lineHadItems) continue;

      // Fallback: if no customer name found yet, treat a short non-numeric header line as name.
      if (customerName.isEmpty && !RegExp(r'\d{2,}').hasMatch(line)) {
        customerName = _cleanCustomerName(line);
      } else {
        extraNotes.add(line);
      }
    }

    if (customerName.isEmpty) {
      final handleMatch = _handleRegex.firstMatch(normalized);
      if (handleMatch != null) {
        customerName = '@${handleMatch.group(1)!}';
      } else {
        customerName = 'Walk-in Customer';
      }
    }

    if (explicitCredit && paidAmount == 0) {
      paidAmount = 0;
    }

    return ParsedOrder(
      customerName: customerName,
      customerPhone: customerPhone,
      channel: channel,
      rawMessage: rawInput,
      items: items,
      discount: discount,
      deliveryFee: deliveryFee,
      paidAmount: paidAmount,
      notes: extraNotes.join(' • '),
    );
  }

  /// Parses a single itemized line (e.g. `5 kg Basmati Rice @ 380`).
  static OrderItem? parseItemSegment(String segment) {
    final cleaned = segment
        .replaceAll(RegExp(r'\b(?:rs\.?|pkr|rupees)\b', caseSensitive: false), '')
        .replaceAll('روپے', '')
        .trim();

    if (cleaned.isEmpty) return null;

    // Pattern A: explicit unit price using @ / each / فی
    final atIndex = _findPriceSeparatorIndex(cleaned);
    if (atIndex != null) {
      final left = cleaned.substring(0, atIndex.start).trim();
      final right = cleaned.substring(atIndex.end).trim();
      final priceMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(right);
      if (priceMatch != null && left.isNotEmpty) {
        final unitPrice = double.tryParse(priceMatch.group(1)!) ?? 0;
        final qtyAndName = _extractQtyUnitAndName(left);
        if (qtyAndName.name.isNotEmpty && unitPrice > 0) {
          return OrderItem(
            name: qtyAndName.name,
            quantity: qtyAndName.quantity,
            unit: qtyAndName.unit,
            unitPrice: unitPrice,
          );
        }
      }
    }

    // Pattern B: "Item = 1500" or "2x Item = 3000" (total price after '=')
    if (cleaned.contains('=')) {
      final parts = cleaned.split('=');
      if (parts.length == 2) {
        final left = parts[0].trim();
        final priceMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(parts[1]);
        if (priceMatch != null && left.isNotEmpty) {
          final total = double.tryParse(priceMatch.group(1)!) ?? 0;
          final qtyAndName = _extractQtyUnitAndName(left);
          if (qtyAndName.name.isNotEmpty && total > 0) {
            final unitPrice = qtyAndName.quantity > 0
                ? total / qtyAndName.quantity
                : total;
            return OrderItem(
              name: qtyAndName.name,
              quantity: qtyAndName.quantity,
              unit: qtyAndName.unit,
              unitPrice: unitPrice,
            );
          }
        }
      }
    }

    // Pattern C: trailing price number, e.g. "2 Chicken Biryani 450" or "Rice x2 1800"
    final trailingMatch = RegExp(
      r'^(.+?)\s*[-–:]?\s*(\d+(?:\.\d+)?)\s*$',
    ).firstMatch(cleaned);
    if (trailingMatch != null) {
      final left = trailingMatch.group(1)!.trim();
      final price = double.tryParse(trailingMatch.group(2)!) ?? 0;
      if (left.isNotEmpty && price > 0) {
        final qtyAndName = _extractQtyUnitAndName(left);
        if (qtyAndName.name.isNotEmpty &&
            RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(qtyAndName.name)) {
          return OrderItem(
            name: qtyAndName.name,
            quantity: qtyAndName.quantity,
            unit: qtyAndName.unit,
            unitPrice: price,
          );
        }
      }
    }

    return null;
  }

  static RegExpMatch? _findPriceSeparatorIndex(String text) {
    return RegExp(
      r'(?:@|فی\s+|each\s+|per\s+\w+\s*)',
      caseSensitive: false,
    ).firstMatch(text);
  }

  static ({double quantity, String unit, String name}) _extractQtyUnitAndName(
    String rawLeft,
  ) {
    var working = rawLeft.trim();
    double quantity = 1;
    String unit = 'pcs';

    // Leading quantity like "2x Kurta" or "2 x Kurta" or "5 kg Atta"
    final leadingQty = RegExp(
      r'^(\d+(?:\.\d+)?)\s*[x×*]?\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(working);
    if (leadingQty != null) {
      quantity = double.tryParse(leadingQty.group(1)!) ?? 1;
      working = leadingQty.group(2)!.trim();
    } else {
      final xQty = RegExp(
        r'\b[x×*]\s*(\d+(?:\.\d+)?)\b|\b(\d+(?:\.\d+)?)\s*[x×*]\b',
        caseSensitive: false,
      ).firstMatch(working);
      if (xQty != null) {
        final qtyStr = xQty.group(1) ?? xQty.group(2)!;
        quantity = double.tryParse(qtyStr) ?? 1;
        working = working.replaceFirst(xQty.group(0)!, ' ').trim();
      } else {
        final embeddedQty = RegExp(
          r'(?:^|\s)(\d+(?:\.\d+)?)\s*([A-Za-z\u0600-\u06FF]+)?$',
        ).firstMatch(working);
        if (embeddedQty != null) {
          quantity = double.tryParse(embeddedQty.group(1)!) ?? 1;
          final maybeUnit = embeddedQty.group(2)?.toLowerCase();
          if (maybeUnit != null && _unitKeywords.containsKey(maybeUnit)) {
            unit = _unitKeywords[maybeUnit]!;
          }
          working = working.substring(0, embeddedQty.start).trim();
        }
      }
    }

    // Check if the first or last word of remaining name is a unit.
    final words = working
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isNotEmpty) {
      final firstLower = words.first.toLowerCase();
      if (_unitKeywords.containsKey(firstLower) && words.length > 1) {
        unit = _unitKeywords[firstLower]!;
        words.removeAt(0);
      } else if (words.length > 1 &&
          _unitKeywords.containsKey(words.last.toLowerCase())) {
        unit = _unitKeywords[words.last.toLowerCase()]!;
        words.removeLast();
      }
    }

    return (
      quantity: quantity <= 0 ? 1 : quantity,
      unit: unit,
      name: words.join(' ').trim(),
    );
  }

  static double? _extractKeywordAmount(String line, List<String> keywords) {
    final lower = line.toLowerCase();
    for (final keyword in keywords) {
      if (lower.startsWith(keyword) || lower.contains('$keyword:')) {
        final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(line);
        if (match != null) {
          return double.tryParse(match.group(1)!);
        }
      }
    }
    return null;
  }

  static String _cleanCustomerName(String raw) {
    return raw
        .replaceAll(_phoneRegex, '')
        .replaceAll(RegExp(r'\([^)]*\)'), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }

  /// Normalizes Urdu and Arabic-Indic numerals to ASCII digits.
  static String normalizeDigits(String input) {
    const urduDigits = '۰۱۲۳۴۵۶۷۸۹';
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    var out = input;
    for (int i = 0; i < 10; i++) {
      out = out.replaceAll(urduDigits[i], '$i');
      out = out.replaceAll(arabicDigits[i], '$i');
    }
    return out;
  }

  /// Formats PKR amounts cleanly without unnecessary decimals.
  static String formatPkr(double amount) {
    if ((amount - amount.roundToDouble()).abs() < 0.01) {
      final digits = amount.round().toString();
      final buffer = StringBuffer();
      for (int i = 0; i < digits.length; i++) {
        final posFromEnd = digits.length - i;
        buffer.write(digits[i]);
        if (posFromEnd > 1 && posFromEnd % 3 == 1) {
          buffer.write(',');
        }
      }
      return 'Rs $buffer';
    }
    return 'Rs ${amount.toStringAsFixed(0)}';
  }

  /// Formats quantity neatly (e.g. `2` instead of `2.0`).
  static String formatQty(double qty) {
    if ((qty - qty.roundToDouble()).abs() < 0.01) {
      return qty.round().toString();
    }
    return qty.toStringAsFixed(1);
  }

  /// Builds a ready-to-send WhatsApp invoice receipt message in English.
  static String formatWhatsAppInvoice(InvoiceRecord invoice) {
    final buffer = StringBuffer()
      ..writeln('🧾 *Karobaar Digital Invoice*')
      ..writeln('Invoice #: *${invoice.invoiceNumber}*')
      ..writeln('Customer: ${invoice.customerName}')
      ..writeln('Channel: ${invoice.channel.label}')
      ..writeln('──────────────────');

    for (final item in invoice.items) {
      buffer.writeln(
        '• ${item.name} (${formatQty(item.quantity)} ${item.unit} × ${formatPkr(item.unitPrice)}) = ${formatPkr(item.lineTotal)}',
      );
    }

    buffer.writeln('──────────────────');
    if (invoice.deliveryFee > 0) {
      buffer.writeln('Delivery Fee: ${formatPkr(invoice.deliveryFee)}');
    }
    if (invoice.discount > 0) {
      buffer.writeln('Discount: -${formatPkr(invoice.discount)}');
    }
    buffer
      ..writeln('Total Amount: *${formatPkr(invoice.grandTotal)}*')
      ..writeln('Paid: ${formatPkr(invoice.paidAmount)}')
      ..writeln('Balance Due: *${formatPkr(invoice.balanceDue)}*')
      ..writeln('Status: ${invoice.status.label}')
      ..writeln('')
      ..write('Thank you for your business! — Karobaar');
    return buffer.toString();
  }

  /// Builds a polite WhatsApp ledger payment reminder in English.
  static String formatLedgerReminder(CustomerLedgerSummary summary) {
    return 'Hello ${summary.customerName},\n'
        'Per your Karobaar ledger, out of ${formatPkr(summary.totalBilled)} billed, '
        '${formatPkr(summary.totalPaid)} has been received, leaving a balance due of '
        '*${formatPkr(summary.balanceDue)}*.\n'
        'Please let us know once paid. Thank you!\n— Karobaar';
  }
}
