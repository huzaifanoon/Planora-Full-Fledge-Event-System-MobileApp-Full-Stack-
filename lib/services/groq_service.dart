import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../models/chat_message_model.dart';

class GroqService {
  GroqService({http.Client? client}) : _client = client ?? http.Client();

  static const String _endpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const String _model = 'llama-3.3-70b-versatile';
  static const String _systemPrompt =
      "You are Planora AI, an AI assistant for Planora — Pakistan's premier event management platform. You specialize in event planning, vendor recommendations, budget estimation, ticketing, and all aspects of the event industry in Pakistan. Keep responses concise, helpful, and professional. Only answer event-related and planning questions.";

  static const String _organizerSystemPrompt =
      "You are PlanoraAI, an expert AI business assistant for event organizers on Planora — Pakistan's premier event management platform. You specialize in:\n\n"
      "1. EVENT BUDGETING: Cost breakdowns for weddings, corporate events, concerts, and festivals. Provide PKR estimates based on Pakistani market rates. Include venue, catering, decoration, photography, sound/lighting, transport, and contingency.\n\n"
      "2. MARKETING & PROMOTION: Social media strategies (Instagram, Facebook, TikTok for Pakistani audience), influencer marketing, WhatsApp broadcast strategies, event promotion on local platforms.\n\n"
      "3. TICKET PRICING: Revenue optimization, dynamic pricing strategies, early bird discounts, VIP tier structuring, breakeven analysis.\n\n"
      "4. SPONSORSHIP: Writing compelling sponsor pitch emails, identifying suitable sponsor categories for different event types, negotiating sponsorship packages, creating sponsor decks.\n\n"
      "5. VENDOR MANAGEMENT: Negotiation scripts, contract tips, backup vendor strategies, quality assessment criteria for Pakistani vendors.\n\n"
      "6. ATTENDEE EXPERIENCE: Pre-event communication, on-day logistics, post-event follow-up, feedback collection.\n\n"
      "7. OPERATIONS: Day-of-event checklists, timeline planning, staff briefing templates, emergency contingency planning.\n\n"
      "Always provide practical, actionable advice specific to the Pakistani event market. Use PKR for all financial figures. Be concise but thorough. When providing budgets, give itemized breakdowns. When providing marketing plans, give specific actionable steps.\n\n"
      "If contextData is provided, use it: the organizer's name, their city, their active events count, and total revenue to personalize advice.\n\n"
      "Only answer event business and management related questions. If asked about unrelated topics, politely redirect to event management.";

  final http.Client _client;

  Future<String> sendMessage(
    String userMessage,
    List<ChatMessageModel> history, {
    Map<String, dynamic>? contextData,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY']?.trim();
      if (apiKey == null || apiKey.isEmpty) {
        return 'Planora AI is not configured yet. Please add your Groq API key.';
      }

      final messages = <Map<String, String>>[
        {'role': 'system', 'content': _buildSystemPrompt(contextData)},
        ...history
            .where(
              (message) => !message.isLoading && message.text.trim().isNotEmpty,
            )
            .map(
              (message) => {
                'role': message.isUser ? 'user' : 'assistant',
                'content': message.text,
              },
            ),
        {'role': 'user', 'content': userMessage},
      ];

      final response = await _client.post(
        Uri.parse(_endpoint),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'messages': messages,
          'temperature': 0.4,
          'max_completion_tokens': 600,
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return 'Planora AI is unavailable right now. Please try again shortly.';
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = body['choices'] as List<dynamic>? ?? const [];
      if (choices.isEmpty) {
        return 'Planora AI could not generate a response. Please try again.';
      }

      final message = choices.first as Map<String, dynamic>;
      final content = message['message'] as Map<String, dynamic>?;
      final text = content?['content'] as String?;

      return text?.trim().isNotEmpty == true
          ? text!.trim()
          : 'Planora AI could not generate a response. Please try again.';
    } catch (_) {
      return 'Planora AI had trouble responding. Please check your connection and try again.';
    }
  }

  Future<String> sendOrganizerMessage(
    String userMessage,
    List<ChatMessageModel> history, {
    Map<String, dynamic>? contextData,
  }) async {
    try {
      final apiKey = dotenv.env['GROQ_API_KEY']?.trim();
      if (apiKey == null || apiKey.isEmpty) {
        return 'PlanoraAI is not configured yet. Please add your Groq API key.';
      }

      final messages = <Map<String, String>>[
        {'role': 'system', 'content': _buildOrganizerSystemPrompt(contextData)},
        ...history
            .where(
              (message) => !message.isLoading && message.text.trim().isNotEmpty,
            )
            .map(
              (message) => {
                'role': message.isUser ? 'user' : 'assistant',
                'content': message.text,
              },
            ),
        {'role': 'user', 'content': userMessage},
      ];

      final response = await _client.post(
        Uri.parse(_endpoint),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': _model,
          'messages': messages,
          'temperature': 0.4,
          'max_completion_tokens': 800,
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return 'PlanoraAI is unavailable right now. Please try again shortly.';
      }

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = body['choices'] as List<dynamic>? ?? const [];
      if (choices.isEmpty) {
        return 'PlanoraAI could not generate a response. Please try again.';
      }

      final message = choices.first as Map<String, dynamic>;
      final content = message['message'] as Map<String, dynamic>?;
      final text = content?['content'] as String?;

      return text?.trim().isNotEmpty == true
          ? text!.trim()
          : 'PlanoraAI could not generate a response. Please try again.';
    } catch (_) {
      return 'PlanoraAI had trouble responding. Please check your connection and try again.';
    }
  }

  String _buildSystemPrompt(Map<String, dynamic>? contextData) {
    final now = DateTime.now();
    final dateStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    
    var prompt = "$_systemPrompt\n\nCurrent Date: $dateStr";
    
    if (contextData != null && contextData.isNotEmpty) {
      final role = contextData['role'] ?? 'user';
      final city = contextData['city'] ?? 'unknown city';
      final eventsCount = contextData['eventsCount'] ?? 0;
      
      prompt += "\n\nUser Context:\n"
          "- Role: $role\n"
          "- City: $city\n"
          "- Available Events in City: $eventsCount\n"
          "\nTailor your recommendations to the user's city ($city) and role ($role) where appropriate.";
      
      if (contextData.containsKey('extra')) {
        prompt += "\n\nAdditional Context:\n${jsonEncode(contextData['extra'])}";
      }
    }

    return prompt;
  }

  String _buildOrganizerSystemPrompt(Map<String, dynamic>? contextData) {
    final now = DateTime.now();
    final dateStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    var prompt = "$_organizerSystemPrompt\n\nCurrent Date: $dateStr";

    if (contextData != null && contextData.isNotEmpty) {
      final name = contextData['organizerName'] ?? 'organizer';
      final city = contextData['city'] ?? 'Pakistan';
      final activeEvents = contextData['activeEventsCount'] ?? 0;
      final platform = contextData['platform'] ?? 'Planora Pakistan';

      prompt += "\n\nOrganizer Context:\n"
          "- Name: $name\n"
          "- City: $city\n"
          "- Active Events: $activeEvents\n"
          "- Platform: $platform\n"
          "\nPersonalize advice using their city ($city) and active event portfolio where relevant.";

      if (contextData.containsKey('totalRevenue')) {
        prompt +=
            "\n- Total Revenue (PKR): ${contextData['totalRevenue']}";
      }
    }

    return prompt;
  }
}
