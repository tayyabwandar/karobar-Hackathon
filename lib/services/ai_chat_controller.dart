import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/karobar_models.dart';
import 'gemini_business_service.dart';
import 'karobar_store.dart';

/// Reactive controller managing Gemini API key configuration, conversation
/// history, and live business-aware chat requests.
class AiChatController extends ChangeNotifier {
  AiChatController({
    GeminiBusinessService? service,
    this.persistSettings = true,
  }) : _service = service ?? GeminiBusinessService() {
    _messages.add(
      ChatMessage(
        id: 'AI-WELCOME',
        role: ChatRole.assistant,
        timestamp: DateTime.now(),
        text:
            'Hello! I am **Karobaar AI**, connected to your live sales, Udhaar credit risk, supplier price hikes, and wholesale stock.\n'
            'Add your Gemini API key above and ask anything about your business!',
      ),
    );
    if (persistSettings) {
      _loadSettings();
    }
  }

  static const _prefsKeyApiKey = 'karobar_gemini_api_key';
  static const _prefsKeyModel = 'karobar_gemini_model';
  static const _envApiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const List<String> quickPrompts = [
    'Who are my highest-risk Udhaar customers and what should I do?',
    'Summarize my sales, collections, and pending receivables today.',
    'Which items are critical to reorder and how should I negotiate?',
    'Draft a polite recovery message for Bilal Kiryana Mart.',
  ];

  final GeminiBusinessService _service;
  final bool persistSettings;
  final List<ChatMessage> _messages = [];
  String _apiKey = _envApiKey;
  String _selectedModel = GeminiBusinessService.supportedModels.first;
  bool _isSending = false;
  int _nextMsgId = 1;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  String get apiKey => _apiKey;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;
  String get selectedModel => _selectedModel;
  bool get isSending => _isSending;

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedKey = prefs.getString(_prefsKeyApiKey)?.trim() ?? '';
      final savedModel = prefs.getString(_prefsKeyModel)?.trim() ?? '';
      bool changed = false;

      if (savedKey.isNotEmpty) {
        _apiKey = savedKey;
        changed = true;
      }
      if (savedModel.isNotEmpty &&
          GeminiBusinessService.supportedModels.contains(savedModel)) {
        _selectedModel = savedModel;
        changed = true;
      }
      if (changed) notifyListeners();
    } catch (_) {
      // Ignore storage read errors in restricted test environments.
    }
  }

  Future<void> setApiKey(String key) async {
    _apiKey = key.trim();
    notifyListeners();
    if (!persistSettings) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_apiKey.isEmpty) {
        await prefs.remove(_prefsKeyApiKey);
      } else {
        await prefs.setString(_prefsKeyApiKey, _apiKey);
      }
    } catch (_) {}
  }

  Future<void> setModel(String model) async {
    if (!GeminiBusinessService.supportedModels.contains(model) ||
        _selectedModel == model) {
      return;
    }
    _selectedModel = model;
    notifyListeners();
    if (!persistSettings) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKeyModel, _selectedModel);
    } catch (_) {}
  }

  void clearChat() {
    _messages.removeRange(1, _messages.length);
    notifyListeners();
  }

  /// Sends [prompt] to Gemini using live [store] context.
  Future<void> sendMessage(String prompt, KarobarStore store) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || _isSending) return;

    final userMsg = ChatMessage(
      id: 'MSG-${_nextMsgId++}',
      role: ChatRole.user,
      text: trimmed,
      timestamp: DateTime.now(),
    );
    final historyBeforeSend = List<ChatMessage>.from(_messages);
    _messages.add(userMsg);
    _isSending = true;
    notifyListeners();

    try {
      final reply = await _service.sendMessage(
        apiKey: _apiKey,
        model: _selectedModel,
        history: historyBeforeSend,
        userMessage: trimmed,
        store: store,
      );
      _messages.add(
        ChatMessage(
          id: 'MSG-${_nextMsgId++}',
          role: ChatRole.assistant,
          text: reply,
          timestamp: DateTime.now(),
        ),
      );
    } on GeminiServiceException catch (e) {
      _messages.add(
        ChatMessage(
          id: 'MSG-${_nextMsgId++}',
          role: ChatRole.assistant,
          text: e.message,
          timestamp: DateTime.now(),
          isError: true,
        ),
      );
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
