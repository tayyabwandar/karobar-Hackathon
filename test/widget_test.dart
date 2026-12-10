import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:karobar/main.dart';
import 'package:karobar/models/karobar_models.dart';
import 'package:karobar/screens/ai_chat_screen.dart';
import 'package:karobar/screens/home_screen.dart';
import 'package:karobar/screens/ledger_risk_tab.dart';
import 'package:karobar/screens/splash_screen.dart';
import 'package:karobar/services/ai_chat_controller.dart';
import 'package:karobar/services/dm_order_parser.dart';
import 'package:karobar/services/gemini_business_service.dart';
import 'package:karobar/services/invoice_pdf_service.dart';
import 'package:karobar/services/karobar_store.dart';
import 'package:karobar/services/reorder_negotiation_engine.dart';
import 'package:karobar/services/supplier_bill_detector.dart';
import 'package:karobar/theme/karobar_theme.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('DmOrderParser parses English and Urdu DM orders accurately', () {
    const sampleDm = '''
Name: Haji Aslam General Store
Phone: 0300-4521890
5 kg Basmati Rice @ 380
10 kg Sugar @ 155
Delivery: 250
Advance: 2000
''';

    final parsed = DmOrderParser.parse(sampleDm, channel: OrderChannel.whatsapp);
    expect(parsed.customerName, 'Haji Aslam General Store');
    expect(parsed.customerPhone, '0300-4521890');
    expect(parsed.items.length, 2);
    expect(parsed.items[0].name, 'Basmati Rice');
    expect(parsed.items[0].quantity, 5);
    expect(parsed.items[0].unit, 'kg');
    expect(parsed.items[0].unitPrice, 380);
    expect(parsed.deliveryFee, 250);
    expect(parsed.paidAmount, 2000);
    // (5*380) + (10*155) + 250 = 1900 + 1550 + 250 = 3700
    expect(parsed.grandTotal, 3700);
    expect(parsed.balanceDue, 1700);
  });

  test('KarobarStore posts invoice debit and credit ledger entries', () {
    final store = KarobarStore();
    final initialInvoiceCount = store.invoices.length;

    final parsed = DmOrderParser.parse(
      DmOrderParser.sampleTemplates[1].message,
      channel: OrderChannel.instagram,
    );
    final invoice = store.createInvoiceFromParsedOrder(parsed);

    expect(store.invoices.length, initialInvoiceCount + 1);
    expect(invoice.customerName, 'Sana Tariq');
    // 2*4200 + 1*1450 + 250 - 350 = 9750; paid 5000 => 4750 due
    expect(invoice.grandTotal, 9750);
    expect(invoice.balanceDue, 4750);
    expect(invoice.status, InvoiceStatus.partial);

    final sanaLedger = store.customerLedgers.firstWhere(
      (l) => l.customerName == 'Sana Tariq',
    );
    expect(sanaLedger.totalBilled, 9750);
    expect(sanaLedger.totalPaid, 5000);
    expect(sanaLedger.balanceDue, 4750);

    store.recordPayment(
      customerName: 'Sana Tariq',
      invoiceNumber: invoice.invoiceNumber,
      amount: 4750,
    );

    final settled = store.invoices.firstWhere(
      (i) => i.invoiceNumber == invoice.invoiceNumber,
    );
    expect(settled.status, InvoiceStatus.paid);
    expect(settled.balanceDue, 0);
  });

  test('SupplierBillDetector flags price hikes and extra cost impact', () {
    final store = KarobarStore();
    final parsed = SupplierBillDetector.parse(
      SupplierBillDetector.sampleBills[0].rawText,
    );

    expect(parsed.supplierName, 'Lahore Wholesale Traders');
    expect(parsed.items.length, 4);

    final record = store.recordSupplierBill(parsed);
    // Rice: 320->375 (+55 * 50 = 2750), Oil: 480->535 (+55 * 24 = 1320), Sugar: 140->148 (+8 * 40 = 320)
    expect(record.hikeCount, 3);
    expect(record.totalExtraCost, 4390);
    expect(store.supplierHikeAlerts.length, 3);
    expect(store.totalHikeExtraCost, 4390);
  });

  test('CreditRiskEngine scores overdue manual & invoice credit and runs reminders', () {
    final store = KarobarStore();
    expect(store.invoices, isEmpty);
    expect(store.creditProfiles, isEmpty);

    // Add an overdue manual lending entry (passed return date & > Rs 10,000 limit)
    store.addManualLedgerEntry(
      customerName: 'Usman Traders',
      shopOrCompanyName: 'Usman Wholesale',
      customerPhone: '0333-1112233',
      amount: 14500,
      lendingDate: DateTime.now().subtract(const Duration(days: 15)),
      returnDate: DateTime.now().subtract(const Duration(days: 3)),
    );

    // Add a settled customer invoice
    final paidOrder = DmOrderParser.parse(
      DmOrderParser.sampleTemplates[1].message,
      channel: OrderChannel.instagram,
    ).copyWith(paidAmount: 9750);
    store.createInvoiceFromParsedOrder(paidOrder);

    final profiles = store.creditProfiles;
    final usman = profiles.firstWhere((p) => p.customerName == 'Usman Traders');
    expect(usman.riskLevel, CreditRiskLevel.high);
    expect(usman.riskScore, greaterThanOrEqualTo(65));
    expect(usman.recommendedTone, ReminderTone.urgent);
    expect(usman.summary.shopOrCompanyName, 'Usman Wholesale');
    expect(usman.summary.customerPhone, '0333-1112233');

    final sana = profiles.firstWhere((p) => p.customerName == 'Sana Tariq');
    expect(sana.riskLevel, CreditRiskLevel.low);
    expect(sana.riskScore, 0);

    expect(store.dueAutoReminders.length, 1);
    final batch = store.triggerAutoReminderSweep();
    expect(batch.length, 1);
    expect(store.dueAutoReminders.length, 0);
    expect(store.reminderLogs.length, 1);
  });

  test('ReorderNegotiationEngine drafts bulk RFQs and restocks inventory', () {
    final store = KarobarStore();
    // Record a hike bill first so Rice has prev=320 and latest=375.
    store.recordSupplierBill(
      SupplierBillDetector.parse(SupplierBillDetector.sampleBills[0].rawText),
    );

    final suggestions = store.reorderSuggestions;
    final rice = suggestions.firstWhere((s) => s.itemName == 'Basmati Rice');
    expect(rice.urgency, ReorderUrgency.critical);
    expect(rice.hasRecentHike, isTrue);
    expect(rice.targetUnitPriceFor(NegotiationStrategy.matchPrevious), 320);

    final draft = ReorderNegotiationEngine.formatNegotiationDraft(
      supplierName: 'Lahore Wholesale Traders',
      items: [rice],
      strategy: NegotiationStrategy.matchPrevious,
    );
    expect(draft, contains('Basmati Rice'));
    expect(draft, contains('Requested Savings'));

    final beforeLow = store.itemsNeedingReorder.length;
    store.placeWholesaleReorder(
      supplierName: 'Lahore Wholesale Traders',
      items: [rice],
      strategy: NegotiationStrategy.matchPrevious,
    );
    expect(store.itemsNeedingReorder.length, lessThan(beforeLow));
  });

  test('GeminiBusinessService injects live Karobaar data and parses reply', () async {
    final store = KarobarStore();
    store.addManualLedgerEntry(
      customerName: 'Bilal Kiryana Mart',
      shopOrCompanyName: 'Bilal Store',
      customerPhone: '0333-9120455',
      amount: 14650,
      lendingDate: DateTime.now().subtract(const Duration(days: 10)),
      returnDate: DateTime.now().subtract(const Duration(days: 2)),
    );
    late Map<String, String> capturedHeaders;
    late Map<String, dynamic> capturedBody;

    final mockClient = MockClient((request) async {
      capturedHeaders = request.headers;
      capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text':
                        'Prioritize collecting Rs 14,650 from Bilal Kiryana Mart.',
                  },
                ],
              },
            },
          ],
        }),
        200,
      );
    });

    final service = GeminiBusinessService(httpClient: mockClient);
    final reply = await service.sendMessage(
      apiKey: 'AIzaTestKey123',
      model: 'gemini-2.5-flash',
      history: const [],
      userMessage: 'Who has highest credit risk?',
      store: store,
    );

    expect(capturedHeaders['x-goog-api-key'], 'AIzaTestKey123');
    final sysText =
        ((capturedBody['systemInstruction'] as Map)['parts'] as List).first['text']
            as String;
    expect(sysText, contains('Bilal Kiryana Mart'));
    expect(sysText, contains('KAROBAAR LIVE BUSINESS SNAPSHOT'));
    expect(reply, contains('Bilal Kiryana Mart'));
    service.dispose();
  });

  test('InvoicePdfService generates valid PDF bytes for an invoice', () async {
    final store = KarobarStore();
    final parsed = DmOrderParser.parse(
      DmOrderParser.sampleTemplates[0].message,
    );
    final invoice = store.createInvoiceFromParsedOrder(parsed);
    final pdfBytes = await InvoicePdfService.buildInvoicePdfBytes(invoice);
    expect(pdfBytes.length, greaterThan(500));
    expect(utf8.decode(pdfBytes.sublist(0, 4)), '%PDF');
  });

  testWidgets(
    'Karobaar Lottie splash transitions to Provider DM automator & ledger',
    (WidgetTester tester) async {
      await tester.pumpWidget(const KarobarApp());

      expect(find.byType(KarobaarSplashScreen), findsOneWidget);
      expect(find.byType(Lottie), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('KAROBAAR'), findsOneWidget);
      expect(find.text('کاروبار'), findsOneWidget);
      expect(find.text('Your Digital Business Companion'), findsOneWidget);
      expect(find.text('Welcome'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 3500));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byType(KarobarHomeScreen), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Inventory'), findsOneWidget);
      expect(find.text('Sales'), findsOneWidget);
      expect(find.text('Billing'), findsOneWidget);
      expect(find.text('Analytics'), findsOneWidget);
      expect(find.text('Instant Invoice from WhatsApp / DM'), findsOneWidget);

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, KarobarColors.bgCanvas);

      // Tap Billing module card -> add manual item -> must not crash on dispose!
      await tester.tap(find.text('Billing'));
      await tester.pumpAndSettle();
      expect(find.text('Add Line Item'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Item Name'),
        'Test Spice Pack',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Unit Price (Rs)'),
        '120',
      );
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Test Spice Pack'), findsOneWidget);

      // Verify Orders tab UI cleanup (no channel chips or Paste button; single Scan Order)
      expect(find.text('Paste'), findsNothing);
      expect(find.text('Facebook'), findsNothing);
      expect(find.text('Scan Order'), findsOneWidget);

      // Tap first quick-demo DM template to auto-parse it.
      await tester.tap(find.text('WhatsApp Grocery Order'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.text('Invoice Draft Preview'), findsOneWidget);
      expect(find.text('Generate Invoice'), findsOneWidget);
      expect(find.text('Update Ledger'), findsOneWidget);
      expect(find.text('Generate PDF Invoice'), findsOneWidget);

      // Scroll to separated CTA and generate invoice without updating ledger yet.
      await tester.ensureVisible(find.text('Generate Invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generate Invoice'));
      await tester.pumpAndSettle();

      // Digital invoice dialog opens with Lottie success check, PDF button, and Update Ledger button.
      expect(find.text('Karobaar Digital Invoice'), findsOneWidget);
      expect(find.byType(Lottie), findsOneWidget);
      expect(find.text('KBR-1001'), findsOneWidget);
      expect(find.text('Generate PDF Invoice'), findsOneWidget);

      // Sync to Ledger right from the receipt dialog!
      final dialogUpdateLedger = find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Update Ledger'),
      );
      await tester.ensureVisible(dialogUpdateLedger);
      await tester.pumpAndSettle();
      await tester.tap(dialogUpdateLedger);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Close'));
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Switch to Ledger tab and verify manual entry & customer risk flow.
      await tester.tap(find.text('Ledger'));
      await tester.pumpAndSettle();

      final ledgerScrollable = find
          .descendant(
            of: find.byType(LedgerRiskTab),
            matching: find.byType(Scrollable),
          )
          .first;

      expect(find.text('Auto-Reminder Engine'), findsOneWidget);
      expect(find.text('Add Manual Lending / Udhaar Entry'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Haji Aslam General Store'),
        200,
        scrollable: ledgerScrollable,
      );
      expect(find.text('Haji Aslam General Store'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Add Manual Lending / Udhaar Entry'),
        -200,
        scrollable: ledgerScrollable,
      );
      await tester.tap(find.text('Add Manual Lending / Udhaar Entry'));
      await tester.pumpAndSettle();

      expect(find.text('Add Manual Ledger Entry'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Name'),
        'Tariq Mahmood',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Shop or Company Name'),
        'Tariq Kiryana',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Phone Number'),
        '0321-5559988',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Amount (Rs)'),
        '6500',
      );
      await tester.tap(find.text('Add Entry'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Tariq Mahmood'),
        200,
        scrollable: ledgerScrollable,
      );
      expect(find.text('Tariq Mahmood'), findsOneWidget);
      expect(find.textContaining('Tariq Kiryana'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.textContaining('Run Auto-Reminders'),
        -200,
        scrollable: ledgerScrollable,
      );
      await tester.ensureVisible(find.textContaining('Run Auto-Reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Run Auto-Reminders'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Auto-Reminders Ready'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Switch to Hikes tab and verify supplier bill hike detection.
      await tester.tap(find.text('Hikes'));
      await tester.pumpAndSettle();

      expect(find.text('Supplier Bill Price-Hike Detector'), findsOneWidget);
      await tester.tap(find.text('Wholesale Hike Bill (3 Hikes)'));
      await tester.pumpAndSettle();

      expect(find.text('Bill Scan & Rate Audit'), findsOneWidget);
      await tester.ensureVisible(find.text('Save Bill & Log Price Hikes'));
      await tester.tap(find.text('Save Bill & Log Price Hikes'));
      await tester.pumpAndSettle();

      expect(find.text('+17.2%'), findsOneWidget);
      expect(find.text('Copy Dispute Message'), findsNWidgets(3));

      // Switch to Reorder tab and verify Smart Reorder & Negotiation Drafter.
      await tester.tap(find.text('Reorder'));
      await tester.pumpAndSettle();

      expect(find.text('Supplier Negotiation Drafter'), findsOneWidget);

      await tester.tap(find.text('5% Bulk Off'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Mark Ordered'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('Mark Ordered'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark Ordered'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Smart Wholesale Reorder List'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Smart Wholesale Reorder List'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('LED Bulb 12W'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('LED Bulb 12W'), findsOneWidget);
    },
  );

  testWidgets('Karobaar AI Chatbot works directly with preconfigured API key', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text':
                        'Today you have 0 invoices and all accounts are clear.',
                  },
                ],
              },
            },
          ],
        }),
        200,
      );
    });

    final aiCtrl = AiChatController(
      service: GeminiBusinessService(httpClient: mockClient),
      persistSettings: false,
    );

    await tester.pumpWidget(KarobarApp(aiChatController: aiCtrl));
    await tester.pump(const Duration(milliseconds: 3500));
    await tester.pump(const Duration(milliseconds: 700));

    await tester.tap(find.text('AI Chat'));
    await tester.pumpAndSettle();

    expect(find.byType(KarobarAiChatScreen), findsOneWidget);
    expect(find.text('Set Key'), findsNothing);

    await tester.enterText(
      find.widgetWithText(
        TextField,
        'Ask about sales, Udhaar, hikes, or reorder...',
      ),
      'Summarize my sales today',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(
      find.text('Today you have 0 invoices and all accounts are clear.'),
      findsOneWidget,
    );
  });

  test('KarobarStore updateInvoice and deleteInvoice sync ledger entries', () {
    final store = KarobarStore();
    final parsed = DmOrderParser.parse(
      DmOrderParser.sampleTemplates[0].message,
    );
    final original = store.createInvoiceFromParsedOrder(parsed);
    expect(original.customerName, 'Haji Aslam General Store');
    expect(original.paidAmount, 2000);

    // Edit paid amount and discount on the created invoice
    final updated = original.copyWith(discount: 500, paidAmount: 5000);
    expect(store.updateInvoice(updated), isTrue);

    final afterEdit = store.invoices.firstWhere(
      (i) => i.invoiceNumber == original.invoiceNumber,
    );
    expect(afterEdit.discount, 500);
    expect(afterEdit.paidAmount, 5000);

    final ledger = store.customerLedgers.firstWhere(
      (l) => l.customerName == 'Haji Aslam General Store',
    );
    expect(ledger.totalBilled, afterEdit.grandTotal);
    expect(ledger.totalPaid, 5000);
    expect(ledger.balanceDue, afterEdit.balanceDue);

    // Delete invoice and verify invoice and linked ledger entries are removed
    expect(store.deleteInvoice(original.invoiceNumber), isTrue);
    expect(
      store.invoices.any((i) => i.invoiceNumber == original.invoiceNumber),
      isFalse,
    );
    expect(
      store.ledgerEntries.any((e) => e.invoiceNumber == original.invoiceNumber),
      isFalse,
    );
  });

  testWidgets('Invoices tab provides edit and delete actions per entry', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KarobarApp());
    await tester.pump(const Duration(milliseconds: 3500));
    await tester.pump(const Duration(milliseconds: 700));

    // Create one real invoice from quick demo message
    await tester.tap(find.text('Instagram Boutique DM'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Generate Invoice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate Invoice'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Close'));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Invoices'));
    await tester.pumpAndSettle();

    expect(find.text('Sana Tariq'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    // Edit the entry
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();

    expect(find.text('Edit KBR-1001'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Customer Name'),
      'Sana Boutique Updated',
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Sana Boutique Updated'), findsOneWidget);
    expect(find.text('Sana Tariq'), findsNothing);

    // Delete the entry via confirmation dialog
    await tester.tap(find.text('Delete').first);
    await tester.pumpAndSettle();

    expect(find.text('Delete KBR-1001?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Sana Boutique Updated'), findsNothing);
    expect(find.text('No invoices found.'), findsOneWidget);
  });
}
