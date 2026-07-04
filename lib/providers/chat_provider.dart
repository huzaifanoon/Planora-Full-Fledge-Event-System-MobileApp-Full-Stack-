import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:uuid/uuid.dart';

import '../models/chat_message_model.dart';
import '../services/analytics_service.dart';
import '../services/groq_service.dart';
import '../services/storage_service.dart';
import 'auth_provider.dart';

final groqServiceProvider = Provider<GroqService>((ref) => GroqService());

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);

final chatProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  final notifier = ChatNotifier(
    groqService: ref.watch(groqServiceProvider),
  );

  // Clear chat automatically when the user logs out
  ref.listen(authStateProvider, (previous, next) {
    if (next.value == null) {
      notifier.clearChat();
    }
  });

  return notifier;
});

class ChatState {
  const ChatState({this.messages = const [], this.isLoading = false});

  final List<ChatMessageModel> messages;
  final bool isLoading;

  ChatState copyWith({List<ChatMessageModel>? messages, bool? isLoading}) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  ChatNotifier({required GroqService groqService})
      : _groqService = groqService,
        super(const ChatState());

  final GroqService _groqService;
  final Uuid _uuid = const Uuid();

  Future<void> sendMessage(String text, {Map<String, dynamic>? context}) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty || state.isLoading) return;

    final history = state.messages;
    final userMessage = ChatMessageModel(
      id: _uuid.v4(),
      text: trimmedText,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isLoading: true,
    );

    final response = await _groqService.sendMessage(
      trimmedText,
      history,
      contextData: context,
    );

    final assistantMessage = ChatMessageModel(
      id: _uuid.v4(),
      text: response,
      isUser: false,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, assistantMessage],
      isLoading: false,
    );

    // Only log analytics on first message
    if (history.isEmpty) {
      await AnalyticsService.logAIChat();
    }
  }

  void clearChat() {
    state = const ChatState();
  }
}
