import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/karobar_models.dart';
import '../services/ai_chat_controller.dart';
import '../services/gemini_business_service.dart';
import '../services/karobar_store.dart';
import '../theme/karobar_theme.dart';
import '../widgets/karobar_widgets.dart';

/// Gemini-powered AI business chatbot grounded in live Karobaar data.
class KarobarAiChatScreen extends StatefulWidget {
  const KarobarAiChatScreen({super.key});

  @override
  State<KarobarAiChatScreen> createState() => _KarobarAiChatScreenState();
}

class _KarobarAiChatScreenState extends State<KarobarAiChatScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendPrompt([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty) return;

    final chatCtrl = context.read<AiChatController>();
    final store = context.read<KarobarStore>();

    if (!chatCtrl.hasApiKey) {
      final configured = await _showApiKeyDialog();
      if (!configured || !mounted) return;
    }

    if (preset == null) {
      _inputController.clear();
    }

    await chatCtrl.sendMessage(text, store);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<bool> _showApiKeyDialog() async {
    final chatCtrl = context.read<AiChatController>();
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => _GeminiApiKeyDialog(chatCtrl: chatCtrl),
    );
    return result == true || chatCtrl.hasApiKey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KarobarColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: KarobarColors.bgSurface,
        foregroundColor: KarobarColors.textPrimary,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: KarobarColors.borderSubtle),
        ),
        title: Consumer<AiChatController>(
          builder: (context, ctrl, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Karobaar AI Copilot',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  ctrl.hasApiKey
                      ? 'Gemini (${ctrl.selectedModel}) • Live Context'
                      : 'Tap key icon to connect Gemini API',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: ctrl.hasApiKey
                        ? KarobarColors.success
                        : KarobarColors.accentSecondaryLight,
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Gemini API Key',
            onPressed: _showApiKeyDialog,
            icon: const Icon(
              Icons.key_rounded,
              color: KarobarColors.accentSecondaryLight,
            ),
          ),
          IconButton(
            tooltip: 'Clear Chat',
            onPressed: () => context.read<AiChatController>().clearChat(),
            icon: const Icon(
              Icons.delete_sweep_outlined,
              color: KarobarColors.textSecondary,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // API Key CTA Banner or Live Business Snapshot Strip
          Consumer2<AiChatController, KarobarStore>(
            builder: (context, ctrl, store, _) {
              if (!ctrl.hasApiKey) {
                return Material(
                  color: KarobarColors.accentSecondary.withValues(alpha: 0.14),
                  child: InkWell(
                    onTap: _showApiKeyDialog,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.vpn_key_outlined,
                            size: 18,
                            color: KarobarColors.accentSecondaryLight,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Connect your Gemini API key to chat with live business data',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: KarobarColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: KarobarColors.accentPrimary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Set Key',
                              style: TextStyle(
                                fontSize: 11.5,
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

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: const BoxDecoration(
                  color: KarobarColors.bgSurface,
                  border: Border(
                    bottom: BorderSide(color: KarobarColors.borderSubtle),
                  ),
                ),
                child: Text(
                  'Live Data Synced: ${store.invoices.length} invoices • '
                  '${store.highRiskCustomerCount} high-risk • '
                  '${store.supplierHikeAlerts.length} price hikes • '
                  '${store.itemsNeedingReorder.length} low SKUs',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: KarobarColors.textSecondary,
                  ),
                ),
              );
            },
          ),

          // Chat message list
          Expanded(
            child: Consumer<AiChatController>(
              builder: (context, ctrl, _) {
                final count = ctrl.messages.length + (ctrl.isSending ? 1 : 0);
                return ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  itemCount: count,
                  itemBuilder: (context, index) {
                    if (ctrl.isSending && index == ctrl.messages.length) {
                      return const _TypingIndicatorBubble();
                    }
                    final msg = ctrl.messages[index];
                    return _ChatBubble(message: msg);
                  },
                );
              },
            ),
          ),

          // Quick Business Prompt Chips
          Container(
            decoration: const BoxDecoration(
              color: KarobarColors.bgSurface,
              border: Border(
                top: BorderSide(color: KarobarColors.borderSubtle),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: AiChatController.quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final prompt = AiChatController.quickPrompts[index];
                  return ActionChip(
                    backgroundColor: KarobarColors.bgCanvas,
                    side: const BorderSide(color: KarobarColors.borderSubtle),
                    avatar: const Icon(
                      Icons.auto_awesome_rounded,
                      size: 14,
                      color: KarobarColors.accentSecondaryLight,
                    ),
                    label: Text(
                      prompt,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: KarobarColors.textPrimary,
                      ),
                    ),
                    onPressed: () => _sendPrompt(prompt),
                  );
                },
              ),
            ),
          ),

          // Bottom message composer
          Container(
            color: KarobarColors.bgSurface,
            padding: EdgeInsets.fromLTRB(
              12,
              10,
              12,
              12 + MediaQuery.of(context).padding.bottom,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendPrompt(),
                    style: const TextStyle(color: KarobarColors.textPrimary),
                    decoration: const InputDecoration(
                      hintText: 'Ask about sales, Udhaar, hikes, or reorder...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Consumer<AiChatController>(
                  builder: (context, ctrl, _) {
                    return FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.all(13),
                        shape: const CircleBorder(),
                      ),
                      onPressed: ctrl.isSending ? null : () => _sendPrompt(),
                      child: const Icon(
                        Icons.send_rounded,
                        size: 20,
                        color: KarobarColors.accentSecondaryLight,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == ChatRole.user;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: isUser
              ? KarobarColors.accentPrimary
              : KarobarColors.bgSurface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: Border.all(
            color: message.isError
                ? KarobarColors.danger
                : (isUser
                      ? KarobarColors.accentPrimaryHover
                      : KarobarColors.borderSubtle),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        message.isError
                            ? Icons.error_outline_rounded
                            : Icons.auto_awesome_rounded,
                        size: 14,
                        color: message.isError
                            ? KarobarColors.danger
                            : KarobarColors.accentSecondaryLight,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        message.isError ? 'Connection Notice' : 'Karobaar AI',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: message.isError
                              ? KarobarColors.danger
                              : KarobarColors.accentSecondaryLight,
                        ),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: message.text),
                      );
                      if (!context.mounted) return;
                      showKarobarSnack(context, 'AI reply copied!');
                    },
                    child: const Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: KarobarColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            RtlAwareText(
              message.text,
              style: const TextStyle(
                fontSize: 13.5,
                color: KarobarColors.textPrimary,
                height: 1.42,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatelessWidget {
  const _TypingIndicatorBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: KarobarColors.bgSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: KarobarColors.borderSubtle),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: KarobarColors.accentSecondaryLight,
              ),
            ),
            SizedBox(width: 10),
            Text(
              'Karobaar AI is thinking...',
              style: TextStyle(
                fontSize: 12.5,
                color: KarobarColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GeminiApiKeyDialog extends StatefulWidget {
  const _GeminiApiKeyDialog({required this.chatCtrl});

  final AiChatController chatCtrl;

  @override
  State<_GeminiApiKeyDialog> createState() => _GeminiApiKeyDialogState();
}

class _GeminiApiKeyDialogState extends State<_GeminiApiKeyDialog> {
  late final TextEditingController _keyCtrl;
  late String _selectedModel;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _keyCtrl = TextEditingController(text: widget.chatCtrl.apiKey);
    _selectedModel = widget.chatCtrl.selectedModel;
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(
            Icons.key_rounded,
            color: KarobarColors.accentSecondaryLight,
          ),
          SizedBox(width: 8),
          Expanded(child: Text('Gemini API Settings')),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Enter your Google AI Studio Gemini API key (aistudio.google.com). Stored only on your device.',
              style: TextStyle(
                fontSize: 12.5,
                color: KarobarColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keyCtrl,
              obscureText: _obscure,
              style: const TextStyle(color: KarobarColors.textPrimary),
              decoration: InputDecoration(
                labelText: 'Gemini API Key',
                hintText: 'AIza...',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: KarobarColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Model',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: KarobarColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: GeminiBusinessService.supportedModels.map((m) {
                return ChoiceChip(
                  label: Text(m),
                  selected: _selectedModel == m,
                  onSelected: (_) => setState(() => _selectedModel = m),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.chatCtrl.hasApiKey)
          TextButton(
            onPressed: () async {
              await widget.chatCtrl.setApiKey('');
              if (!context.mounted) return;
              Navigator.of(context).pop(false);
            },
            child: const Text('Clear Key'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final entered = _keyCtrl.text.trim();
            if (entered.isEmpty) return;
            await widget.chatCtrl.setApiKey(entered);
            await widget.chatCtrl.setModel(_selectedModel);
            if (!context.mounted) return;
            Navigator.of(context).pop(true);
          },
          child: const Text('Save Key'),
        ),
      ],
    );
  }
}
