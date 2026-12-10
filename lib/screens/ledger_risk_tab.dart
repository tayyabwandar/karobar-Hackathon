import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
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
              query.isEmpty ||
              p.customerName.toLowerCase().contains(query) ||
              p.summary.shopOrCompanyName.toLowerCase().contains(query) ||
              p.summary.customerPhone.toLowerCase().contains(query);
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
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => _openManualLedgerDialog(context),
              icon: const Icon(
                Icons.person_add_alt_1_rounded,
                color: KarobarColors.accentSecondaryLight,
              ),
              label: const Text(
                'Add Manual Lending / Udhaar Entry',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              onChanged: riskCtrl.setSearchQuery,
              style: const TextStyle(color: KarobarColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'Search name, shop, or phone...',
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

            if (profiles.isEmpty)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: KarobarColors.bgSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: KarobarColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 38,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No Ledger Entries Yet',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: KarobarColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Add a customer lending / Udhaar record manually or sync an invoice to the ledger.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: KarobarColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => _openManualLedgerDialog(context),
                      icon: const Icon(
                        Icons.add_rounded,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                      label: const Text('Add Manual Entry'),
                    ),
                  ],
                ),
              )
            else if (filtered.isEmpty)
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
                                  if (profile
                                          .summary
                                          .shopOrCompanyName
                                          .isNotEmpty ||
                                      profile.summary.customerPhone.isNotEmpty)
                                    Text(
                                      [
                                        if (profile
                                            .summary
                                            .shopOrCompanyName
                                            .isNotEmpty)
                                          profile.summary.shopOrCompanyName,
                                        if (profile
                                            .summary
                                            .customerPhone
                                            .isNotEmpty)
                                          profile.summary.customerPhone,
                                      ].join(' • '),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: KarobarColors.accentSecondaryLight,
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
                                      Text(
                                        [
                                          if (entry.invoiceNumber != null)
                                            entry.invoiceNumber!,
                                          'Date: ${_formatLedgerDate(entry.date)}',
                                          if (entry.returnDate != null)
                                            'Return: ${_formatLedgerDate(entry.returnDate!)}',
                                        ].join(' • '),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: KarobarColors.textSecondary,
                                        ),
                                      ),
                                      if (entry.proofImagePath != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: InkWell(
                                            onTap: () => _showProofPreviewDialog(
                                              context,
                                              entry.proofImagePath!,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  child: Image.file(
                                                    File(entry.proofImagePath!),
                                                    width: 28,
                                                    height: 28,
                                                    fit: BoxFit.cover,
                                                    errorBuilder:
                                                        (_, _, _) => const Icon(
                                                          Icons.image_outlined,
                                                          size: 18,
                                                          color: KarobarColors
                                                              .accentSecondaryLight,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                const Text(
                                                  'View Proof',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: KarobarColors
                                                        .accentSecondaryLight,
                                                  ),
                                                ),
                                              ],
                                            ),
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
    final newLimit = await showNumberInputDialog(
      context,
      title: 'Credit Limit: ${profile.customerName}',
      labelText: 'Credit Limit (Rs)',
      initialValue: profile.creditLimit.round().toString(),
    );
    if (newLimit != null && newLimit > 0) {
      store.setCustomerCreditLimit(profile.customerName, newLimit);
    }
  }

  Future<void> _promptRecordCustomerPayment(
    BuildContext context,
    KarobarStore store,
    CustomerLedgerSummary summary,
  ) async {
    final ctrl = context.read<DmAutomatorController>();
    final result = await showRecordPaymentDialog(
      context,
      title: 'Payment: ${summary.customerName}',
      initialAmount: summary.balanceDue > 0
          ? ctrl.cleanNum(summary.balanceDue)
          : '',
      defaultNote: 'Ledger payment',
      noteLabel: 'Details / Reference',
    );
    if (result != null) {
      store.recordPayment(
        customerName: summary.customerName,
        customerPhone: summary.customerPhone,
        amount: result.amount,
        note: result.note,
      );
      if (context.mounted) {
        showKarobarSnack(context, 'Payment recorded in ledger.');
      }
    }
  }

  Future<void> _openManualLedgerDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (_) => const _ManualLedgerEntryDialog(),
    );
  }

  Future<void> _showProofPreviewDialog(BuildContext context, String imagePath) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Uploaded Proof'),
        content: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'Proof image file is no longer available on device.',
                style: TextStyle(color: KarobarColors.textSecondary),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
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
                        if (profile.summary.shopOrCompanyName.isNotEmpty ||
                            profile.summary.customerPhone.isNotEmpty)
                          Text(
                            [
                              if (profile.summary.shopOrCompanyName.isNotEmpty)
                                profile.summary.shopOrCompanyName,
                              if (profile.summary.customerPhone.isNotEmpty)
                                profile.summary.customerPhone,
                            ].join(' • '),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: KarobarColors.accentSecondaryLight,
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
                    profile.summary.nextReturnDate != null
                        ? 'Return: ${_formatLedgerDate(profile.summary.nextReturnDate!)}'
                        : (profile.oldestUnpaidDays > 0
                              ? '${profile.oldestUnpaidDays}d pending'
                              : 'Paid: ${DmOrderParser.formatPkr(profile.summary.totalPaid)}'),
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

String _formatLedgerDate(DateTime dt) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
}

class _ManualLedgerEntryDialog extends StatefulWidget {
  const _ManualLedgerEntryDialog();

  @override
  State<_ManualLedgerEntryDialog> createState() =>
      _ManualLedgerEntryDialogState();
}

class _ManualLedgerEntryDialogState extends State<_ManualLedgerEntryDialog> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _shopCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();
  DateTime _lendingDate = DateTime.now();
  DateTime? _returnDate;
  String? _proofImagePath;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _shopCtrl.dispose();
    _phoneCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLendingDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lendingDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _lendingDate = picked;
      if (_returnDate != null && _returnDate!.isBefore(picked)) {
        _returnDate = null;
      }
    });
  }

  Future<void> _pickReturnDate() async {
    final initial = _returnDate ?? _lendingDate.add(const Duration(days: 7));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(_lendingDate) ? _lendingDate : initial,
      firstDate: _lendingDate,
      lastDate: DateTime(2100),
    );
    if (!mounted || picked == null) return;
    setState(() => _returnDate = picked);
  }

  Future<void> _pickProofImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 80,
      );
      if (!mounted || picked == null) return;
      setState(() => _proofImagePath = picked.path);
    } catch (_) {
      if (!mounted) return;
      showKarobarSnack(context, 'Could not pick proof image.');
    }
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final amount = double.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (name.isEmpty) {
      setState(() => _errorText = 'Please enter customer name.');
      return;
    }
    if (amount <= 0) {
      setState(() => _errorText = 'Please enter a valid amount.');
      return;
    }

    context.read<KarobarStore>().addManualLedgerEntry(
      customerName: name,
      shopOrCompanyName: _shopCtrl.text.trim(),
      customerPhone: _phoneCtrl.text.trim(),
      amount: amount,
      lendingDate: _lendingDate,
      returnDate: _returnDate,
      proofImagePath: _proofImagePath,
    );

    Navigator.of(context).pop();
    showKarobarSnack(context, 'Added ledger entry for $name');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Manual Ledger Entry'),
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
                  labelText: 'Name',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _shopCtrl,
                style: const TextStyle(color: KarobarColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Shop or Company Name',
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
              TextField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(color: KarobarColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Amount (Rs)',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                      ),
                      onPressed: _pickLendingDate,
                      icon: const Icon(
                        Icons.calendar_today_rounded,
                        size: 15,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                      label: Text(
                        'Lent: ${_formatLedgerDate(_lendingDate)}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                      ),
                      onPressed: _pickReturnDate,
                      icon: const Icon(
                        Icons.event_available_rounded,
                        size: 15,
                        color: KarobarColors.accentSecondary,
                      ),
                      label: Text(
                        _returnDate != null
                            ? 'Return: ${_formatLedgerDate(_returnDate!)}'
                            : 'Return Date',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
              if (_returnDate != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => setState(() => _returnDate = null),
                    child: const Text(
                      'Clear Return Date',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              const Text(
                'Proof Image (Optional)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: KarobarColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              if (_proofImagePath != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: KarobarColors.bgCanvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: KarobarColors.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_proofImagePath!),
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.image_outlined,
                            color: KarobarColors.accentSecondaryLight,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Proof image attached',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: KarobarColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove image',
                        onPressed: () => setState(() => _proofImagePath = null),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: KarobarColors.danger,
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickProofImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 17),
                      label: const Text('Gallery'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickProofImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 17),
                      label: const Text('Camera'),
                    ),
                  ),
                ],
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
        FilledButton(onPressed: _save, child: const Text('Add Entry')),
      ],
    );
  }
}
