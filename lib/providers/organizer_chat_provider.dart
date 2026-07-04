import 'package:flutter_riverpod/legacy.dart';
import 'package:uuid/uuid.dart';

import '../models/chat_message_model.dart';
import '../services/groq_service.dart';
import 'auth_provider.dart';
import 'chat_provider.dart';

final organizerChatProvider =
    StateNotifierProvider<OrganizerChatNotifier, OrganizerChatState>((ref) {
  final notifier = OrganizerChatNotifier(
    groqService: ref.watch(groqServiceProvider),
  );

  ref.listen(authStateProvider, (previous, next) {
    if (next.value == null) {
      notifier.clearChat();
    }
  });

  return notifier;
});

class OrganizerChatState {
  const OrganizerChatState({this.messages = const [], this.isLoading = false});

  final List<ChatMessageModel> messages;
  final bool isLoading;

  OrganizerChatState copyWith({
    List<ChatMessageModel>? messages,
    bool? isLoading,
  }) {
    return OrganizerChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class OrganizerChatNotifier extends StateNotifier<OrganizerChatState> {
  OrganizerChatNotifier({required GroqService groqService})
      : _groqService = groqService,
        super(const OrganizerChatState());

  final GroqService _groqService;
  final Uuid _uuid = const Uuid();

  Future<void> sendMessage(
    String text, {
    Map<String, dynamic>? context,
  }) async {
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

    final response = await _groqService.sendOrganizerMessage(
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
  }

  void clearChat() {
    state = const OrganizerChatState();
  }
}
