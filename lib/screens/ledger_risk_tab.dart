import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/karobar_models.dart';
import '../services/credit_risk_controller.dart';
import '../services/credit_risk_engine.dart';
import '../services/dm_automator_controller.dart';
import '../services/dm_order_parser.dart';
import '../services/karobar_store.dart';
import '../theme/karobar_theme.dart';
import '../widgets/karobar_widgets.dart';

/// Customer Credit (Udhaar) Risk & Auto-Reminder Engine tab
/// styled in the Premium Dark (Violet & Gold) theme.
class LedgerRiskTab extends StatelessWidget {
  const LedgerRiskTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<KarobarStore, CreditRiskController>(
      builder: (context, store, riskCtrl, _) {
        final profiles = store.creditProfiles;
        final dueQueue = store.dueAutoReminders;
        final query = riskCtrl.searchQuery.trim().toLowerCase();

        final filtered = profiles.where((p) {
          final matchesFilter = switch (riskCtrl.filter) {
            CreditRiskFilter.all => true,
            CreditRiskFilter.high => p.riskLevel == CreditRiskLevel.high,
            CreditRiskFilter.medium => p.riskLevel == CreditRiskLevel.medium,
            CreditRiskFilter.settled => p.balanceDue <= 0.01,
          };
          final matchesQuery =
              query.isEmpty || p.customerName.toLowerCase().contains(query);
          return matchesFilter && matchesQuery;
        }).toList();

        return ListView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
          children: [
            Row(
              children: [
                Expanded(
                  child: KarobarMetricTile(
                    label: 'Receivable',
                    value: DmOrderParser.formatPkr(store.totalReceivable),
                    accent: KarobarColors.accentSecondaryLight,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KarobarMetricTile(
                    label: 'High Risk',
                    value: '${store.highRiskCustomerCount}',
                    accent: store.highRiskCustomerCount > 0
                        ? KarobarColors.danger
                        : KarobarColors.success,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KarobarMetricTile(
                    label: 'Auto-Queue',
                    value: '${dueQueue.length}',
                    accent: dueQueue.isNotEmpty
                        ? KarobarColors.accentPrimary
                        : KarobarColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Auto-Reminder Engine Banner Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    KarobarColors.accentPrimary.withValues(alpha: 0.25),
                    KarobarColors.bgSurface,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: KarobarColors.accentPrimary.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: KarobarColors.accentSecondary.withValues(
                            alpha: 0.16,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: KarobarColors.accentSecondaryLight,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Auto-Reminder Engine',
                              style: TextStyle(
                                color: KarobarColors.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              dueQueue.isNotEmpty
                                  ? '${dueQueue.length} overdue account(s) ready for tailored WhatsApp reminders'
                                  : 'All eligible overdue accounts reminded today (${store.reminderLogs.length} logged)',
                              style: const TextStyle(
                                color: KarobarColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                    onPressed: () => _runAutoReminderSweep(context, store),
                    icon: const Icon(
                      Icons.bolt_rounded,
                      size: 19,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    label: Text(
                      dueQueue.isNotEmpty
                          ? 'Run Auto-Reminders (${dueQueue.length})'
                          : 'View Reminder Log',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              onChanged: riskCtrl.setSearchQuery,
              style: const TextStyle(color: KarobarColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Search customer credit profile...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: CreditRiskFilter.values.map((f) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(f.label),
                      selected: riskCtrl.filter == f,
                      onSelected: (_) => riskCtrl.setFilter(f),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: KarobarColors.bgSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: KarobarColors.borderSubtle),
                ),
                child: const Text(
                  'No matching customer accounts in this risk tier.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: KarobarColors.textSecondary),
                ),
              )
            else
              ...filtered.map(
                (profile) => _CreditProfileCard(
                  profile: profile,
                  onTap: () => _openCreditProfileSheet(context, profile),
                  onToggleAutoRemind: (val) =>
                      store.toggleAutoRemind(profile.customerName, val),
                  onSendReminder: () => _sendAndCopyReminder(
                    context,
                    store,
                    profile.customerName,
                    profile.recommendedTone,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _runAutoReminderSweep(
    BuildContext context,
    KarobarStore store,
  ) async {
    final batch = store.triggerAutoReminderSweep();
    final logsToShow = batch.isNotEmpty ? batch : store.reminderLogs;

    if (!context.mounted) return;
    if (logsToShow.isEmpty) {
      showKarobarSnack(
        context,
        'No overdue accounts require reminders right now.',
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: KarobarColors.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: KarobarColors.borderSubtle),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Lottie.asset(
                    'assets/animations/invoice_success.json',
                    width: 34,
                    height: 34,
                    repeat: false,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      batch.isNotEmpty
                          ? 'Auto-Reminders Ready (${batch.length})'
                          : 'Reminder Dispatch Log',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: KarobarColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: KarobarColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: logsToShow.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final log = logsToShow[index];
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: KarobarColors.bgCanvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: KarobarColors.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                RtlAwareText(
                                  log.customerName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: KarobarColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  log.tone.label,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: KarobarColors.accentSecondaryLight,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              log.message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: KarobarColors.textSecondary,
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: log.message),
                                  );
                                  if (!ctx.mounted) return;
                                  showKarobarSnack(
                                    ctx,
                                    'Copied reminder for ${log.customerName}',
                                  );
                                },
                                icon: const Icon(Icons.copy_rounded, size: 15),
                                label: const Text('Copy'),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  final combined = logsToShow
                      .map((l) => '[${l.customerName}]\n${l.message}')
                      .join('\n\n──────────────────\n\n');
                  await Clipboard.setData(ClipboardData(text: combined));
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  showKarobarSnack(
                    context,
                    'Copied ${logsToShow.length} WhatsApp reminder(s)!',
                  );
                },
                icon: const Icon(
                  Icons.copy_all_rounded,
                  color: KarobarColors.accentSecondaryLight,
                ),
                label: const Text('Copy All for WhatsApp'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendAndCopyReminder(
    BuildContext context,
    KarobarStore store,
    String customerName,
    ReminderTone tone,
  ) async {
    final msg = store.sendCustomerReminder(customerName, tone: tone);
    await Clipboard.setData(ClipboardData(text: msg));
    if (!context.mounted) return;
    showKarobarSnack(
      context,
      '${tone.label} reminder copied & logged for $customerName!',
    );
  }

  Future<void> _openCreditProfileSheet(
    BuildContext context,
    CustomerCreditProfile initial,
  ) {
    ReminderTone selectedTone = initial.recommendedTone;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Consumer<KarobarStore>(
              builder: (context, store, _) {
                final profile = store.creditProfiles.firstWhere(
                  (p) => p.customerName == initial.customerName,
                  orElse: () => initial,
                );
                final previewMsg = CreditRiskEngine.buildReminderMessage(
                  profile,
                  tone: selectedTone,
                );

                return DraggableScrollableSheet(
                  expand: false,
                  initialChildSize: 0.78,
                  maxChildSize: 0.94,
                  minChildSize: 0.5,
                  builder: (context, scrollController) {
                    return ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 22),
                      children: [
                        Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            decoration: BoxDecoration(
                              color: KarobarColors.borderSubtle,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  RtlAwareText(
                                    profile.customerName,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: KarobarColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'Limit: ${DmOrderParser.formatPkr(profile.creditLimit)} • Due: ${DmOrderParser.formatPkr(profile.balanceDue)}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: KarobarColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  _promptEditCreditLimit(context, store, profile),
                              child: const Text('Edit Limit'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: KarobarColors.bgCanvas,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: KarobarColors.borderSubtle,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Risk Assessment: ${profile.riskLevel.label} (${profile.riskScore}/100)',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: KarobarColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              ...profile.riskReasons.map(
                                (reason) => Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.circle,
                                        size: 6,
                                        color: KarobarColors.accentSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          reason,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: KarobarColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (profile.balanceDue > 0.01) ...[
                          const Text(
                            'Auto-Reminder Tone',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              color: KarobarColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: ReminderTone.values.map((tone) {
                              return ChoiceChip(
                                label: Text(tone.label),
                                selected: selectedTone == tone,
                                onSelected: (_) {
                                  setSheetState(() => selectedTone = tone);
                                },
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: KarobarColors.accentPrimary.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: KarobarColors.accentPrimary.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: Text(
                              previewMsg,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: KarobarColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],

                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _promptRecordCustomerPayment(
                                  context,
                                  store,
                                  profile.summary,
                                ),
                                icon: const Icon(
                                  Icons.add_card_rounded,
                                  color: KarobarColors.accentSecondaryLight,
                                ),
                                label: const Text('Record Payment'),
                              ),
                            ),
                            if (profile.balanceDue > 0.01) ...[
                              const SizedBox(width: 8),
                              OutlinedButton.icon(
                                onPressed: () => _sendAndCopyReminder(
                                  context,
                                  store,
                                  profile.customerName,
                                  selectedTone,
                                ),
                                icon: const Icon(
                                  Icons.send_rounded,
                                  size: 17,
                                  color: KarobarColors.accentSecondary,
                                ),
                                label: const Text('Copy Reminder'),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Ledger Transactions',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: KarobarColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...profile.summary.entries.map((entry) {
                          final isCredit = entry.type == LedgerEntryType.credit;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: KarobarColors.bgCanvas,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: KarobarColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isCredit
                                      ? Icons.arrow_downward_rounded
                                      : Icons.arrow_upward_rounded,
                                  color: isCredit
                                      ? KarobarColors.success
                                      : KarobarColors.danger,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entry.note,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13.5,
                                          color: KarobarColors.textPrimary,
                                        ),
                                      ),
                                      if (entry.invoiceNumber != null)
                                        Text(
                                          entry.invoiceNumber!,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: KarobarColors.textSecondary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${entry.type.label} ${DmOrderParser.formatPkr(entry.amount)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                    color: isCredit
                                        ? KarobarColors.success
                                        : KarobarColors.danger,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _promptEditCreditLimit(
    BuildContext context,
    KarobarStore store,
    CustomerCreditProfile profile,
  ) async {
    final limitCtrl = TextEditingController(
      text: profile.creditLimit.round().toString(),
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Credit Limit: ${profile.customerName}'),
        content: TextField(
          controller: limitCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Credit Limit (Rs)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (saved == true) {
      final newLimit = double.tryParse(limitCtrl.text.trim()) ?? 0;
      if (newLimit > 0) {
        store.setCustomerCreditLimit(profile.customerName, newLimit);
      }
    }
    limitCtrl.dispose();
  }

  Future<void> _promptRecordCustomerPayment(
    BuildContext context,
    KarobarStore store,
    CustomerLedgerSummary summary,
  ) async {
    final ctrl = context.read<DmAutomatorController>();
    final amountCtrl = TextEditingController(
      text: summary.balanceDue > 0 ? ctrl.cleanNum(summary.balanceDue) : '',
    );
    final noteCtrl = TextEditingController(text: 'Ledger payment');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Payment: ${summary.customerName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Amount (Rs)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Details / Reference',
              ),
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
      final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
      if (amount > 0) {
        store.recordPayment(
          customerName: summary.customerName,
          customerPhone: summary.customerPhone,
          amount: amount,
          note: noteCtrl.text.trim().isEmpty
              ? 'Ledger payment'
              : noteCtrl.text.trim(),
        );
        if (context.mounted) {
          showKarobarSnack(context, 'Payment recorded in ledger.');
        }
      }
    }

    amountCtrl.dispose();
    noteCtrl.dispose();
  }
}

class _CreditProfileCard extends StatelessWidget {
  const _CreditProfileCard({
    required this.profile,
    required this.onTap,
    required this.onToggleAutoRemind,
    required this.onSendReminder,
  });

  final CustomerCreditProfile profile;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleAutoRemind;
  final VoidCallback onSendReminder;

  @override
  Widget build(BuildContext context) {
    final riskColor = switch (profile.riskLevel) {
      CreditRiskLevel.high => KarobarColors.danger,
      CreditRiskLevel.medium => KarobarColors.accentSecondaryLight,
      CreditRiskLevel.low => KarobarColors.success,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(KarobarColors.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: riskColor.withValues(alpha: 0.16),
                    foregroundColor: riskColor,
                    child: Text(
                      '${profile.riskScore}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RtlAwareText(
                          profile.customerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: KarobarColors.textPrimary,
                          ),
                        ),
                        Text(
                          profile.riskReasons.first,
                          style: const TextStyle(
                            fontSize: 12,
                            color: KarobarColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: riskColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      profile.balanceDue > 0.01
                          ? '${profile.riskLevel.label} • ${DmOrderParser.formatPkr(profile.balanceDue)}'
                          : 'Settled',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: riskColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: profile.utilizationRatio.clamp(0.0, 1.0),
                  backgroundColor: KarobarColors.borderSubtle,
                  valueColor: AlwaysStoppedAnimation<Color>(riskColor),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Limit: ${DmOrderParser.formatPkr(profile.creditLimit)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: KarobarColors.textSecondary,
                    ),
                  ),
                  Text(
                    profile.oldestUnpaidDays > 0
                        ? '${profile.oldestUnpaidDays}d pending • ${profile.unpaidInvoiceCount} inv'
                        : 'Paid: ${DmOrderParser.formatPkr(profile.summary.totalPaid)}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: KarobarColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (profile.balanceDue > 0.01) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: profile.autoRemindEnabled,
                          onChanged: onToggleAutoRemind,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                        const Text(
                          'Auto-Remind',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: KarobarColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: onSendReminder,
                      icon: const Icon(
                        Icons.send_rounded,
                        size: 15,
                        color: KarobarColors.accentSecondary,
                      ),
                      label: Text(profile.recommendedTone.label),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
