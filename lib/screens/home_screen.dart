import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/karobar_models.dart';
import '../services/dm_automator_controller.dart';
import '../services/dm_order_parser.dart';
import '../services/invoice_pdf_service.dart';
import '../services/karobar_store.dart';
import '../theme/karobar_theme.dart';
import '../widgets/karobar_widgets.dart';
import 'ai_chat_screen.dart';
import 'invoice_receipt_dialog.dart';
import 'ledger_risk_tab.dart';
import 'reorder_tab.dart';
import 'splash_screen.dart';
import 'supplier_bill_tab.dart';

/// Main Karobaar workspace styled in the Premium Dark (Violet & Gold) theme.
class KarobarHomeScreen extends StatelessWidget {
  const KarobarHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final selectedTab = context.select<DmAutomatorController, int>(
      (ctrl) => ctrl.selectedTab,
    );

    return Scaffold(
      backgroundColor: KarobarColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: KarobarColors.bgSurface,
        foregroundColor: KarobarColors.textPrimary,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: KarobarColors.borderSubtle),
        ),
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: KarobarColors.accentSecondary.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/images/karobar_logo.jpg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Karobaar',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: KarobarColors.textPrimary,
                        ),
                      ),
                      SizedBox(width: 8),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          'کاروبار',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: KarobarColors.accentSecondaryLight,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Invoices, Price-Hike, Reorder & Credit Risk',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: KarobarColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Replay Splash Animation',
            onPressed: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => const KarobaarSplashScreen(
                    nextScreen: KarobarHomeScreen(),
                  ),
                ),
              );
            },
            icon: const Icon(
              Icons.replay_rounded,
              color: KarobarColors.textSecondary,
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KarobarColors.accentPrimary,
        foregroundColor: KarobarColors.textPrimary,
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const KarobarAiChatScreen(),
            ),
          );
        },
        icon: const Icon(
          Icons.auto_awesome_rounded,
          color: KarobarColors.accentSecondaryLight,
        ),
        label: const Text(
          'AI Chat',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: IndexedStack(
        index: selectedTab,
        children: const [
          RepaintBoundary(child: _AutomatorTab()),
          RepaintBoundary(child: _InvoicesTab()),
          RepaintBoundary(child: SupplierBillTab()),
          RepaintBoundary(child: ReorderTab()),
          RepaintBoundary(child: LedgerRiskTab()),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: KarobarColors.borderSubtle)),
        ),
        child: NavigationBar(
          selectedIndex: selectedTab,
          onDestinationSelected: (index) {
            context.read<DmAutomatorController>().setTab(index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.bolt_outlined),
              selectedIcon: Icon(Icons.bolt_rounded),
              label: 'Orders',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Invoices',
            ),
            NavigationDestination(
              icon: Icon(Icons.trending_up_outlined),
              selectedIcon: Icon(Icons.trending_up_rounded),
              label: 'Hikes',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_cart_checkout_outlined),
              selectedIcon: Icon(Icons.shopping_cart_checkout_rounded),
              label: 'Reorder',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Ledger',
            ),
          ],
        ),
      ),
    );
  }
}

class _AutomatorTab extends StatelessWidget {
  const _AutomatorTab();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 88),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Live metrics strip isolated via Selector
          Selector<
            KarobarStore,
            ({double sales, double collected, double receivable})
          >(
            selector: (_, store) => (
              sales: store.totalSales,
              collected: store.totalCollected,
              receivable: store.totalReceivable,
            ),
            builder: (context, metrics, _) {
              return Row(
                children: [
                  Expanded(
                    child: KarobarMetricTile(
                      label: 'Total Sales',
                      value: DmOrderParser.formatPkr(metrics.sales),
                      accent: KarobarColors.accentSecondaryLight,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: KarobarMetricTile(
                      label: 'Collected',
                      value: DmOrderParser.formatPkr(metrics.collected),
                      accent: KarobarColors.success,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: KarobarMetricTile(
                      label: 'Receivable',
                      value: DmOrderParser.formatPkr(metrics.receivable),
                      accent: KarobarColors.accentPrimary,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // 4-Column Quick-Action Module Cards (Inventory, Sales, Billing, Analytics)
          const _QuickModuleGrid(),
          const SizedBox(height: 16),

          // Incoming DM Parser Card
          Consumer<DmAutomatorController>(
            builder: (context, ctrl, _) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: KarobarColors.accentPrimary.withValues(
                                alpha: 0.16,
                              ),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: KarobarColors.accentPrimary.withValues(
                                  alpha: 0.35,
                                ),
                              ),
                            ),
                            child: const Icon(
                              Icons.chat_rounded,
                              color: KarobarColors.accentSecondaryLight,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Instant Invoice from WhatsApp / DM',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: KarobarColors.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Paste an order message (English or Urdu) to auto-parse items & ledger',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: KarobarColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Quick Demo Messages (tap to test):',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: KarobarColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: DmOrderParser.sampleTemplates.map((tpl) {
                          return ActionChip(
                            avatar: const Icon(
                              Icons.auto_fix_high_rounded,
                              size: 16,
                              color: KarobarColors.accentSecondaryLight,
                            ),
                            backgroundColor: KarobarColors.bgCanvas,
                            side: const BorderSide(
                              color: KarobarColors.borderSubtle,
                            ),
                            label: Text(
                              tpl.title,
                              style: const TextStyle(
                                fontSize: 12,
                                color: KarobarColors.textPrimary,
                              ),
                            ),
                            onPressed: () {
                              ctrl.applyTemplate(tpl);
                              showKarobarSnack(
                                context,
                                '${ctrl.draftItems.length} item(s) scanned! Review details and generate invoice.',
                              );
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                        controller: ctrl.dmInputController,
                        minLines: 4,
                        maxLines: 8,
                        style: const TextStyle(color: KarobarColors.textPrimary),
                        decoration: const InputDecoration(
                          hintText:
                              'Example:\nName: Ali Traders\n0300-1234567\n5 kg Sugar @ 155\n2 kg Rice @ 380\nDelivery: 200',
                        ),
                      ),
                      const SizedBox(height: 12),

                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => _scanOrder(context, ctrl),
                        icon: const Icon(
                          Icons.document_scanner_rounded,
                          color: KarobarColors.accentSecondaryLight,
                        ),
                        label: const Text(
                          'Scan Order',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 14),

          Selector<KarobarStore, int>(
            selector: (_, store) => store.unpostedLedgerCount,
            builder: (context, pendingCount, _) {
              if (pendingCount == 0) return const SizedBox.shrink();
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: KarobarColors.accentSecondary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: KarobarColors.accentSecondary.withValues(
                      alpha: 0.45,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.sync_problem_rounded,
                      size: 18,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$pendingCount invoice(s) not yet posted to Ledger',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: KarobarColors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final synced = context
                            .read<KarobarStore>()
                            .syncAllPendingToLedger();
                        showKarobarSnack(
                          context,
                          '$synced invoice(s) posted to Ledger!',
                        );
                      },
                      child: const Text('Update Ledger'),
                    ),
                  ],
                ),
              );
            },
          ),

          Consumer<DmAutomatorController>(
            builder: (context, ctrl, _) {
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: SizeTransition(
                      sizeFactor: animation,
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                  );
                },
                child: ctrl.hasDraft
                    ? _DraftEditorCard(key: const ValueKey('draft'), ctrl: ctrl)
                    : _ManualStartHint(
                        key: const ValueKey('hint'),
                        onAddManual: () => _showAddItemDialog(context, ctrl),
                      ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _scanOrder(BuildContext context, DmAutomatorController ctrl) {
    if (ctrl.dmInputController.text.trim().isEmpty) {
      showKarobarSnack(
        context,
        'Please enter or paste a WhatsApp / DM order message first.',
      );
      return;
    }
    final count = ctrl.parseCurrentInput();
    if (count == 0) {
      showKarobarSnack(
        context,
        'No items were auto-detected. You can add items manually below.',
      );
    } else {
      showKarobarSnack(
        context,
        '$count item(s) scanned! Review details and generate invoice.',
      );
    }
  }
}

/// 4-Column Quick-Action Module Grid (Inventory, Sales, Billing, Analytics).
class _QuickModuleGrid extends StatelessWidget {
  const _QuickModuleGrid();

  @override
  Widget build(BuildContext context) {
    final dmCtrl = context.read<DmAutomatorController>();

    return Row(
      children: [
        Expanded(
          child: _ModuleCardTile(
            label: 'Inventory',
            icon: Icons.inventory_2_rounded,
            iconColor: KarobarColors.accentSecondary,
            onTap: () => dmCtrl.setTab(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ModuleCardTile(
            label: 'Sales',
            icon: Icons.point_of_sale_rounded,
            iconColor: KarobarColors.accentPrimary,
            onTap: () => dmCtrl.setTab(1),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ModuleCardTile(
            label: 'Billing',
            icon: Icons.receipt_rounded,
            iconColor: KarobarColors.accentSecondaryLight,
            onTap: () => _showAddItemDialog(context, dmCtrl),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ModuleCardTile(
            label: 'Analytics',
            icon: Icons.analytics_rounded,
            iconColor: KarobarColors.accentPrimaryHover,
            onTap: () => _showAnalyticsSheet(context),
          ),
        ),
      ],
    );
  }

  Future<void> _showAnalyticsSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        return Consumer<KarobarStore>(
          builder: (context, store, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: KarobarColors.borderSubtle,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Business Analytics Snapshot',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: KarobarColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: KarobarMetricTile(
                          label: 'Invoices',
                          value: '${store.invoices.length}',
                          accent: KarobarColors.accentSecondaryLight,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: KarobarMetricTile(
                          label: 'Hike Cost',
                          value: DmOrderParser.formatPkr(
                            store.totalHikeExtraCost,
                          ),
                          accent: KarobarColors.warning,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: KarobarMetricTile(
                          label: 'High Risk',
                          value: '${store.highRiskCustomerCount}',
                          accent: KarobarColors.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      context.read<DmAutomatorController>().setTab(4);
                    },
                    icon: const Icon(
                      Icons.shield_outlined,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    label: const Text('Open Credit Risk & Ledger'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _ModuleCardTile extends StatelessWidget {
  const _ModuleCardTile({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KarobarColors.bgSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: KarobarColors.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: KarobarColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManualStartHint extends StatelessWidget {
  const _ManualStartHint({super.key, required this.onAddManual});

  final VoidCallback onAddManual;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KarobarColors.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KarobarColors.borderSubtle),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.tips_and_updates_outlined,
            color: KarobarColors.accentSecondary,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Tap any quick demo above or paste a customer WhatsApp/DM order to scan.',
              style: TextStyle(
                fontSize: 13,
                color: KarobarColors.textSecondary,
              ),
            ),
          ),
          TextButton(onPressed: onAddManual, child: const Text('Manual Item')),
        ],
      ),
    );
  }
}

class _DraftEditorCard extends StatelessWidget {
  const _DraftEditorCard({super.key, required this.ctrl});

  final DmAutomatorController ctrl;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(
          color: KarobarColors.accentSecondary,
          width: 1.4,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Invoice Draft Preview',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: KarobarColors.textPrimary,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showAddItemDialog(context, ctrl),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add Item'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: ctrl.customerNameController,
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Customer Name',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: ctrl.customerPhoneController,
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (ctrl.draftItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No items added yet. Tap "Add Item" above.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: KarobarColors.textSecondary),
                  ),
                )
              else
                ...List.generate(ctrl.draftItems.length, (index) {
                  final item = ctrl.draftItems[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: KarobarColors.bgCanvas,
                      borderRadius: BorderRadius.circular(12),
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
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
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
                            fontWeight: FontWeight.bold,
                            color: KarobarColors.accentSecondaryLight,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove item',
                          onPressed: () => ctrl.removeItemAt(index),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: KarobarColors.danger,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ctrl.deliveryController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      onChanged: (_) => ctrl.refreshTotals(),
                      decoration: const InputDecoration(
                        labelText: 'Delivery',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: ctrl.discountController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      onChanged: (_) => ctrl.refreshTotals(),
                      decoration: const InputDecoration(
                        labelText: 'Discount',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: ctrl.paidController,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: KarobarColors.textPrimary),
                      onChanged: (_) => ctrl.refreshTotals(),
                      decoration: const InputDecoration(
                        labelText: 'Paid / Adv',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Mark Fully Paid'),
                    onPressed: ctrl.markFullyPaid,
                  ),
                  ActionChip(
                    label: const Text('Full Credit (Ledger)'),
                    onPressed: ctrl.markFullCredit,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: KarobarColors.accentPrimary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: KarobarColors.accentPrimary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Bill',
                          style: TextStyle(
                            fontSize: 12,
                            color: KarobarColors.textSecondary,
                          ),
                        ),
                        Text(
                          DmOrderParser.formatPkr(ctrl.draftGrandTotal),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: KarobarColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Balance Due (Ledger)',
                          style: TextStyle(
                            fontSize: 12,
                            color: KarobarColors.accentSecondaryLight,
                          ),
                        ),
                        Text(
                          DmOrderParser.formatPkr(ctrl.draftBalanceDue),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: ctrl.draftBalanceDue > 0
                                ? KarobarColors.danger
                                : KarobarColors.success,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () => _generateInvoice(context, ctrl),
                      icon: const Icon(
                        Icons.receipt_long_rounded,
                        size: 18,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Generate Invoice',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: KarobarColors.accentSecondary,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      onPressed: () => _updateLedger(context, ctrl),
                      icon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Update Ledger',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: KarobarColors.accentSecondaryLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: KarobarColors.bgCanvas,
                  side: const BorderSide(color: KarobarColors.accentPrimary),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => _generatePdfInvoice(context, ctrl),
                icon: const Icon(
                  Icons.picture_as_pdf_rounded,
                  size: 19,
                  color: KarobarColors.accentSecondaryLight,
                ),
                label: const Text(
                  'Generate PDF Invoice',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: KarobarColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _generateInvoice(
    BuildContext context,
    DmAutomatorController ctrl,
  ) async {
    if (ctrl.draftItems.isEmpty) {
      showKarobarSnack(context, 'Add at least one item to generate an invoice.');
      return;
    }

    final store = context.read<KarobarStore>();
    final invoice = store.createInvoiceFromParsedOrder(
      ctrl.buildParsedOrder(),
      updateLedger: false,
    );
    ctrl.resetDraft();

    showKarobarSnack(
      context,
      'Invoice ${invoice.invoiceNumber} generated! Tap Update Ledger to post it.',
    );

    if (!context.mounted) return;
    await showInvoiceReceiptDialog(context, invoice: invoice);
  }

  void _updateLedger(BuildContext context, DmAutomatorController ctrl) {
    final store = context.read<KarobarStore>();
    if (ctrl.draftItems.isEmpty) {
      final synced = store.syncAllPendingToLedger();
      if (synced > 0) {
        showKarobarSnack(
          context,
          '$synced pending invoice(s) posted to Ledger!',
        );
      } else {
        showKarobarSnack(context, 'Add at least one item to update Ledger.');
      }
      return;
    }

    final invoice = store.createInvoiceFromParsedOrder(
      ctrl.buildParsedOrder(),
      updateLedger: true,
    );
    ctrl.resetDraft();

    showKarobarSnack(
      context,
      'Ledger updated for ${invoice.customerName} (${invoice.invoiceNumber})!',
    );
  }

  Future<void> _generatePdfInvoice(
    BuildContext context,
    DmAutomatorController ctrl,
  ) async {
    if (ctrl.draftItems.isEmpty) {
      showKarobarSnack(context, 'Add at least one item to generate a PDF.');
      return;
    }

    final store = context.read<KarobarStore>();
    final invoice = store.createInvoiceFromParsedOrder(
      ctrl.buildParsedOrder(),
      updateLedger: false,
    );
    ctrl.resetDraft();

    showKarobarSnack(
      context,
      'PDF ready for ${invoice.invoiceNumber}!',
    );
    await InvoicePdfService.previewOrPrintInvoice(invoice);
  }
}

class _InvoicesTab extends StatelessWidget {
  const _InvoicesTab();

  @override
  Widget build(BuildContext context) {
    return Consumer2<KarobarStore, DmAutomatorController>(
      builder: (context, store, ctrl, _) {
        final filter = ctrl.invoiceFilter;
        final query = ctrl.invoiceQuery.trim().toLowerCase();
        final filtered = store.invoices.where((inv) {
          final matchesFilter = filter == null || inv.status == filter;
          final matchesQuery =
              query.isEmpty ||
              inv.customerName.toLowerCase().contains(query) ||
              inv.invoiceNumber.toLowerCase().contains(query);
          return matchesFilter && matchesQuery;
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    onChanged: ctrl.setInvoiceQuery,
                    style: const TextStyle(color: KarobarColors.textPrimary),
                    decoration: const InputDecoration(
                      hintText: 'Search customer or invoice #...',
                      prefixIcon: Icon(Icons.search_rounded),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: filter == null,
                          onSelected: (_) => ctrl.setInvoiceFilter(null),
                        ),
                        const SizedBox(width: 8),
                        ...InvoiceStatus.values.map(
                          (status) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              label: Text(status.label),
                              selected: filter == status,
                              onSelected: (_) => ctrl.setInvoiceFilter(status),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(
                      child: Text(
                        'No invoices found.',
                        style: TextStyle(color: KarobarColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final inv = filtered[index];
                        final statusColor = switch (inv.status) {
                          InvoiceStatus.paid => KarobarColors.success,
                          InvoiceStatus.partial => KarobarColors.accentSecondary,
                          InvoiceStatus.unpaid => KarobarColors.danger,
                        };
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              KarobarColors.cardRadius,
                            ),
                            onTap: () =>
                                showInvoiceReceiptDialog(context, invoice: inv),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                14,
                                14,
                                10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: KarobarColors.accentPrimary
                                              .withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.receipt_rounded,
                                          color: KarobarColors
                                              .accentSecondaryLight,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            RtlAwareText(
                                              inv.customerName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color:
                                                    KarobarColors.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${inv.invoiceNumber} • ${inv.channel.label} • ${inv.items.length} ${inv.items.length == 1 ? 'item' : 'items'}${inv.ledgerUpdated ? '' : ' • Ledger Pending'}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: inv.ledgerUpdated
                                                    ? KarobarColors
                                                          .textSecondary
                                                    : KarobarColors
                                                          .accentSecondaryLight,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            DmOrderParser.formatPkr(
                                              inv.grandTotal,
                                            ),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: KarobarColors
                                                  .accentSecondaryLight,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(
                                                alpha: 0.16,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              inv.balanceDue > 0
                                                  ? '${inv.status.label} (${DmOrderParser.formatPkr(inv.balanceDue)})'
                                                  : inv.status.label,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                color: statusColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 18),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          inv.ledgerUpdated
                                              ? 'Synced to Ledger'
                                              : 'Ledger Pending',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: inv.ledgerUpdated
                                                ? KarobarColors.success
                                                : KarobarColors
                                                      .accentSecondaryLight,
                                          ),
                                        ),
                                      ),
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          foregroundColor: KarobarColors
                                              .accentSecondaryLight,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () => showEditInvoiceDialog(
                                          context,
                                          invoice: inv,
                                        ),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Edit'),
                                      ),
                                      const SizedBox(width: 6),
                                      TextButton.icon(
                                        style: TextButton.styleFrom(
                                          foregroundColor: KarobarColors.danger,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        onPressed: () =>
                                            confirmAndDeleteInvoice(
                                              context,
                                              invoice: inv,
                                            ),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: 'Edit invoice',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 18,
                                      color: KarobarColors.textSecondary,
                                    ),
                                    onPressed: () => _showEditInvoiceDialog(
                                      context,
                                      store,
                                      inv,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete invoice',
                                    visualDensity: VisualDensity.compact,
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      size: 18,
                                      color: KarobarColors.danger,
                                    ),
                                    onPressed: () => _confirmDeleteInvoice(
                                      context,
                                      store,
                                      inv,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

Future<void> _showEditInvoiceDialog(
  BuildContext context,
  KarobarStore store,
  InvoiceRecord inv,
) async {
  final nameCtrl = TextEditingController(text: inv.customerName);
  final phoneCtrl = TextEditingController(text: inv.customerPhone);
  final discountCtrl = TextEditingController(
    text: DmOrderParser.formatQty(inv.discount),
  );
  final deliveryCtrl = TextEditingController(
    text: DmOrderParser.formatQty(inv.deliveryFee),
  );
  final paidCtrl = TextEditingController(
    text: DmOrderParser.formatQty(inv.paidAmount),
  );

  final updated = await showDialog<InvoiceRecord>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Edit ${inv.invoiceNumber}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Customer Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: deliveryCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Delivery'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: discountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Discount'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: paidCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Paid Amount (Rs)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = nameCtrl.text.trim();
            if (name.isEmpty) return;
            final delivery = double.tryParse(deliveryCtrl.text.trim()) ?? 0;
            final discount = double.tryParse(discountCtrl.text.trim()) ?? 0;
            final paid = double.tryParse(paidCtrl.text.trim()) ?? 0;
            Navigator.of(ctx).pop(
              inv.copyWith(
                customerName: name,
                customerPhone: phoneCtrl.text.trim(),
                deliveryFee: delivery < 0 ? 0 : delivery,
                discount: discount < 0 ? 0 : discount,
                paidAmount: paid < 0 ? 0 : paid,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );

  nameCtrl.dispose();
  phoneCtrl.dispose();
  discountCtrl.dispose();
  deliveryCtrl.dispose();
  paidCtrl.dispose();

  if (updated != null) {
    store.updateInvoice(updated);
    if (context.mounted) {
      showKarobarSnack(context, '${inv.invoiceNumber} updated.');
    }
  }
}

Future<void> _confirmDeleteInvoice(
  BuildContext context,
  KarobarStore store,
  InvoiceRecord inv,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete ${inv.invoiceNumber}?'),
      content: Text(
        'This will remove ${inv.invoiceNumber} (${inv.customerName}) and its ledger entries.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: KarobarColors.danger),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    store.deleteInvoice(inv.invoiceNumber);
    if (context.mounted) {
      showKarobarSnack(context, '${inv.invoiceNumber} deleted.');
    }
  }
}

Future<void> _showAddItemDialog(
  BuildContext context,
  DmAutomatorController ctrl,
) async {
  final created = await showAddOrderItemDialog(context);
  if (created != null) {
    ctrl.addItem(created);
  }
}
