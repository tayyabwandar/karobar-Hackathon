import '../models/karobar_models.dart';
import 'dm_order_parser.dart';

/// Evaluates customer credit (Udhaar) risk and generates tone-appropriate
/// automated payment reminders.
class CreditRiskEngine {
  const CreditRiskEngine._();

  static const double defaultCreditLimit = 10000;

  /// Computes a transparent 0-100 risk score and profile for [summary].
  static CustomerCreditProfile evaluateCustomer({
    required CustomerLedgerSummary summary,
    required List<InvoiceRecord> customerInvoices,
    required double creditLimit,
    required bool autoRemindEnabled,
    DateTime? lastRemindedAt,
    DateTime? now,
  }) {
    final currentTime = now ?? DateTime.now();
    final balance = summary.balanceDue;

    if (balance <= 0.01) {
      return CustomerCreditProfile(
        summary: summary,
        creditLimit: creditLimit,
        oldestUnpaidDays: 0,
        unpaidInvoiceCount: 0,
        riskScore: 0,
        riskLevel: CreditRiskLevel.low,
        riskReasons: const ['Account settled — good standing'],
        recommendedTone: ReminderTone.gentle,
        autoRemindEnabled: autoRemindEnabled,
        lastRemindedAt: lastRemindedAt,
      );
    }

    final unpaidInvoices = customerInvoices
        .where((inv) => inv.balanceDue > 0.01)
        .toList();
    final manualDebits = summary.entries
        .where(
          (e) => e.type == LedgerEntryType.debit && e.invoiceNumber == null,
        )
        .toList();

    int oldestDays = 0;
    for (final inv in unpaidInvoices) {
      final age = currentTime.difference(inv.createdAt).inDays;
      if (age > oldestDays) oldestDays = age;
    }
    int overdueReturnDays = 0;
    for (final entry in manualDebits) {
      final age = currentTime.difference(entry.date).inDays;
      if (age > oldestDays) oldestDays = age;
      final rDate = entry.returnDate;
      if (rDate != null && currentTime.isAfter(rDate)) {
        final pastDays = currentTime.difference(rDate).inDays;
        if (pastDays > overdueReturnDays) overdueReturnDays = pastDays;
      }
    }

    int score = 0;
    final reasons = <String>[];

    // 1. Credit limit utilization (up to 45 pts)
    final ratio = creditLimit > 0 ? balance / creditLimit : 1.0;
    if (ratio >= 1.0) {
      score += 45;
      reasons.add(
        'Exceeded ${DmOrderParser.formatPkr(creditLimit)} credit limit',
      );
    } else if (ratio >= 0.75) {
      score += 32;
      reasons.add(
        '${(ratio * 100).round()}% of ${DmOrderParser.formatPkr(creditLimit)} limit used',
      );
    } else if (ratio >= 0.5) {
      score += 18;
      reasons.add(
        '${(ratio * 100).round()}% of credit limit used',
      );
    } else {
      score += 8;
    }

    // 2. Aging / overdue / passed return-date duration (up to 35 pts)
    final effectiveAgingDays = overdueReturnDays > 0
        ? (oldestDays > overdueReturnDays + 7
              ? oldestDays
              : overdueReturnDays + 7)
        : oldestDays;
    if (overdueReturnDays > 0) {
      reasons.add('Return date passed $overdueReturnDays day(s) ago');
    }
    if (effectiveAgingDays >= 14) {
      score += 35;
      if (oldestDays >= 14) reasons.add('Overdue by $oldestDays days');
    } else if (effectiveAgingDays >= 7) {
      score += 22;
      if (oldestDays >= 7) reasons.add('Pending for $oldestDays days');
    } else if (effectiveAgingDays >= 3) {
      score += 10;
      if (oldestDays >= 3) reasons.add('Open balance for $oldestDays days');
    }

    // 3. Unpaid invoice concentration (up to 20 pts)
    final unpaidCount = unpaidInvoices.length;
    if (unpaidCount >= 3) {
      score += 20;
      reasons.add('$unpaidCount unpaid invoices open');
    } else if (unpaidCount == 2) {
      score += 12;
      reasons.add('2 unsettled invoices');
    } else if (unpaidCount == 1) {
      score += 5;
    }

    score = score.clamp(0, 100);

    final CreditRiskLevel level;
    final ReminderTone tone;
    if (score >= 65) {
      level = CreditRiskLevel.high;
      tone = ReminderTone.urgent;
    } else if (score >= 35) {
      level = CreditRiskLevel.medium;
      tone = ReminderTone.firm;
    } else {
      level = CreditRiskLevel.low;
      tone = ReminderTone.gentle;
    }

    if (reasons.isEmpty) {
      reasons.add('Recent open balance within credit limit');
    }

    return CustomerCreditProfile(
      summary: summary,
      creditLimit: creditLimit,
      oldestUnpaidDays: oldestDays,
      unpaidInvoiceCount: unpaidCount,
      riskScore: score,
      riskLevel: level,
      riskReasons: List.unmodifiable(reasons),
      recommendedTone: tone,
      autoRemindEnabled: autoRemindEnabled,
      lastRemindedAt: lastRemindedAt,
    );
  }

  /// Returns true when [profile] qualifies for an automated reminder sweep.
  static bool isDueForAutoReminder(
    CustomerCreditProfile profile, {
    DateTime? now,
  }) {
    if (!profile.autoRemindEnabled || profile.balanceDue <= 0.01) {
      return false;
    }
    if (profile.riskLevel == CreditRiskLevel.low &&
        profile.oldestUnpaidDays < 3) {
      return false;
    }
    final last = profile.lastRemindedAt;
    if (last == null) return true;
    final currentTime = now ?? DateTime.now();
    return currentTime.difference(last).inHours >= 24;
  }

  /// Generates a ready-to-send WhatsApp reminder tailored to [tone].
  static String buildReminderMessage(
    CustomerCreditProfile profile, {
    ReminderTone? tone,
  }) {
    final chosenTone = tone ?? profile.recommendedTone;
    final due = DmOrderParser.formatPkr(profile.balanceDue);
    final billed = DmOrderParser.formatPkr(profile.summary.totalBilled);
    final paid = DmOrderParser.formatPkr(profile.summary.totalPaid);
    final ageNote = profile.oldestUnpaidDays > 0
        ? ' (oldest pending: ${profile.oldestUnpaidDays} days)'
        : '';
    final scopeNote = profile.unpaidInvoiceCount > 0
        ? ' across ${profile.unpaidInvoiceCount} invoice(s)'
        : '';

    return switch (chosenTone) {
      ReminderTone.gentle =>
        'Hello ${profile.customerName},\n'
            'A quick friendly reminder from *Karobaar*: your current account balance is *$due*$ageNote '
            '(out of $billed billed, $paid received).\n'
            'Whenever convenient, please share payment confirmation. Thank you!\n— Karobaar',
      ReminderTone.firm =>
        'Hello ${profile.customerName},\n'
            'Per your Karobaar ledger, *$due* remains unpaid$scopeNote$ageNote.\n'
            'Please arrange settlement at your earliest so we can keep your credit limit (${DmOrderParser.formatPkr(profile.creditLimit)}) active.\n'
            'Reply once transferred. Thank you!\n— Karobaar',
      ReminderTone.urgent =>
        'URGENT PAYMENT NOTICE — *Karobaar*\n'
            'Dear ${profile.customerName},\n'
            'Your credit balance of *$due* is overdue$ageNote and has reached ${profile.riskLevel.label} status.\n'
            'Further credit orders are temporarily paused until this balance is cleared. Please settle today or call us to schedule payment.\n— Karobaar',
    };
  }
}
