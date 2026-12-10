import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/karobar_models.dart';
import 'dm_order_parser.dart';
import 'karobar_store.dart';

/// Exception thrown when a Gemini API request fails or returns an error.
class GeminiServiceException implements Exception {
  const GeminiServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Connects the Karobaar AI Chatbot to the Google Gemini REST API while
/// grounding every prompt in live [KarobarStore] business metrics.
class GeminiBusinessService {
  GeminiBusinessService({http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  final http.Client _client;

  static const List<String> supportedModels = [
    'gemini-2.5-flash',
    'gemini-2.5-pro',
  ];

  /// Summarizes live Karobaar invoices, credit risk, price hikes, and stock
  /// levels so Gemini answers strictly with real business project context.
  static String buildBusinessContext(KarobarStore store) {
    final buffer = StringBuffer()
      ..writeln('=== KAROBAAR LIVE BUSINESS SNAPSHOT ===')
      ..writeln(
        'Summary: Total Sales=${DmOrderParser.formatPkr(store.totalSales)}, '
        'Collected=${DmOrderParser.formatPkr(store.totalCollected)}, '
        'Receivable (Udhaar)=${DmOrderParser.formatPkr(store.totalReceivable)}, '
        'Invoices=${store.invoices.length}, '
        'High-Risk Customers=${store.highRiskCustomerCount}, '
        'Price Hike Extra Cost=${DmOrderParser.formatPkr(store.totalHikeExtraCost)}',
      );

    buffer.writeln('\nRecent Customer Invoices:');
    for (final inv in store.invoices.take(8)) {
      buffer.writeln(
        '- ${inv.invoiceNumber} | ${inv.customerName} (${inv.channel.label}) | '
        'Total: ${DmOrderParser.formatPkr(inv.grandTotal)}, '
        'Paid: ${DmOrderParser.formatPkr(inv.paidAmount)}, '
        'Due: ${DmOrderParser.formatPkr(inv.balanceDue)} [${inv.status.label}]',
      );
    }

    buffer.writeln('\nCustomer Credit (Udhaar) Risk Profiles:');
    for (final profile in store.creditProfiles.take(8)) {
      buffer.writeln(
        '- ${profile.customerName}: Risk=${profile.riskLevel.label} (${profile.riskScore}/100), '
        'Due=${DmOrderParser.formatPkr(profile.balanceDue)}, '
        'Limit=${DmOrderParser.formatPkr(profile.creditLimit)}, '
        'OldestPending=${profile.oldestUnpaidDays}d, '
        'Reasons=${profile.riskReasons.join("; ")}',
      );
    }

    buffer.writeln('\nDetected Supplier Price Hikes:');
    if (store.supplierHikeAlerts.isEmpty) {
      buffer.writeln('- None detected yet.');
    } else {
      for (final hike in store.supplierHikeAlerts.take(8)) {
        buffer.writeln(
          '- ${hike.itemName} (${hike.supplierName}): '
          '${DmOrderParser.formatPkr(hike.previousUnitPrice)} -> '
          '${DmOrderParser.formatPkr(hike.newUnitPrice)}/${hike.unit} '
          '(+${hike.percentChange.toStringAsFixed(1)}%, '
          'Extra Impact: ${DmOrderParser.formatPkr(hike.extraCostImpact)})',
        );
      }
    }

    buffer.writeln('\nWholesale Stock & Reorder Status:');
    for (final s in store.reorderSuggestions.take(10)) {
      buffer.writeln(
        '- ${s.itemName} (${s.supplierName}): '
        'Stock=${DmOrderParser.formatQty(s.stockItem.currentStock)}/${DmOrderParser.formatQty(s.stockItem.targetStock)} ${s.unit}, '
        'Sold=${DmOrderParser.formatQty(s.recentSoldQty)}, '
        'Urgency=${s.urgency.label}, '
        'SuggestedReorder=${DmOrderParser.formatQty(s.suggestedQty)} ${s.unit}, '
        'LastCost=${DmOrderParser.formatPkr(s.lastUnitCost)}',
      );
    }

    return buffer.toString();
  }

  /// Sends a multi-turn business query to Gemini and returns the assistant reply.
  Future<String> sendMessage({
    required String apiKey,
    required String model,
    required List<ChatMessage> history,
    required String userMessage,
    required KarobarStore store,
  }) async {
    final trimmedKey = apiKey.trim();
    if (trimmedKey.isEmpty) {
      throw const GeminiServiceException(
        'Please set your Gemini API key first to chat with Karobaar AI.',
      );
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:generateContent',
    );

    final systemPrompt =
        'You are Karobaar AI, the built-in smart business assistant for the '
        'Karobaar (کاروبار) app. Help the shopkeeper/business owner with '
        'invoices, WhatsApp/DM orders, Udhaar credit risk recovery, supplier '
        'price-hike disputes, and wholesale reorder planning.\n'
        'Rules:\n'
        '1. Ground every business answer in the live Karobaar data snapshot below. '
        'Never invent fake customers, bills, or numbers.\n'
        '2. Reply in the same language as the user (English, Roman Urdu, or Urdu).\n'
        '3. Keep replies concise, structured with bullet points, and practical.\n\n'
        '${buildBusinessContext(store)}';

    final recentHistory = history
        .where((m) => !m.isError)
        .toList()
        .reversed
        .take(10)
        .toList()
        .reversed;

    final contents = <Map<String, dynamic>>[
      for (final msg in recentHistory)
        {
          'role': msg.role == ChatRole.user ? 'user' : 'model',
          'parts': [
            {'text': msg.text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': userMessage},
        ],
      },
    ];

    final payload = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt},
        ],
      },
      'contents': contents,
      'generationConfig': {'temperature': 0.4, 'maxOutputTokens': 1024},
    });

    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': trimmedKey,
            },
            body: payload,
          )
          .timeout(const Duration(seconds: 30));

      // Google Cloud Vertex Express keys ("AQ....") may target aiplatform.
      if (trimmedKey.startsWith('AQ.') &&
          (response.statusCode == 400 ||
              response.statusCode == 401 ||
              response.statusCode == 403 ||
              response.statusCode == 404)) {
        final vertexUri = Uri.https(
          'aiplatform.googleapis.com',
          '/v1/publishers/google/models/$model:generateContent',
          {'key': trimmedKey},
        );
        response = await _client
            .post(
              vertexUri,
              headers: const {'Content-Type': 'application/json'},
              body: payload,
            )
            .timeout(const Duration(seconds: 30));
      }
    } on TimeoutException {
      throw const GeminiServiceException(
        'Gemini request timed out. Please check your internet connection.',
      );
    } catch (e) {
      throw GeminiServiceException('Network error: $e');
    }

    Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw GeminiServiceException(
        'Unexpected response (${response.statusCode}) from Gemini API.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errObj = decoded['error'] as Map<String, dynamic>?;
      final errMsg =
          errObj?['message'] as String? ??
          'Gemini API error (${response.statusCode}).';
      throw GeminiServiceException(errMsg);
    }

    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw const GeminiServiceException(
        'Gemini returned no response candidates. Try rephrasing your question.',
      );
    }

    final first = candidates.first as Map<String, dynamic>;
    final content = first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw const GeminiServiceException(
        'Gemini returned an empty message.',
      );
    }

    final replyText = parts
        .map((p) => (p as Map<String, dynamic>)['text'] as String? ?? '')
        .join()
        .trim();

    if (replyText.isEmpty) {
      throw const GeminiServiceException(
        'Gemini returned an empty text response.',
      );
    }

    return replyText;
  }

  void dispose() {
    _client.close();
  }
}
