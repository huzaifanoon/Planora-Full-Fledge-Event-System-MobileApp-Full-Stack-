import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../models/chat_message_model.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/analytics_service.dart';
import '../../providers/events_provider.dart';
import '../../providers/organizer_chat_provider.dart';

class OrganizerChatScreen extends ConsumerStatefulWidget {
  const OrganizerChatScreen({super.key});

  @override
  ConsumerState<OrganizerChatScreen> createState() => _OrganizerChatScreenState();
}

class _OrganizerChatScreenState extends ConsumerState<OrganizerChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  static const String _greetingText =
      "Hi! I'm PlanoraAI🎯 I'm your dedicated event business assistant. I can help you with:\n"
      "• Event budgeting and cost estimation\n"
      "• Marketing strategies for your events\n"
      "• Vendor negotiation tips\n"
      "• Sponsorship pitch writing\n"
      "• Ticket pricing strategies\n"
      "• Event promotion on social media\n"
      "• Managing attendee experience\n"
      "What are you working on today?";

  static const List<String> _suggestions = [
    'Estimate budget for 500-person wedding',
    'Write a sponsorship pitch',
    'How to price my tickets?',
    'Marketing plan for a concert',
    'Vendor negotiation tips',
    'How to get more ticket sales?',
  ];

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) _scrollToBottom();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AnalyticsService.logScreenView('organizer_ai_chat');
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 150), () {
        if (!_scrollController.hasClients) return;
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutQuart,
        );
      });
    }
  }

  Map<String, dynamic> _buildContext(WidgetRef ref) {
    final user = ref.read(currentUserProvider).value;
    if (user == null) return const {'platform': 'Planora Pakistan'};

    final events = ref.read(organizerEventsProvider(user.id)).value ?? [];
    final activeEventsCount = events
        .where((e) => e.status == EventStatus.active && !e.isRemoved)
        .length;

    final totalRevenue = events.fold<double>(
      0,
      (sum, e) =>
          sum + (e.ticketsSold * e.ticketPrice) + (e.vipSold * e.vipPrice),
    );

    final contextData = <String, dynamic>{
      'organizerName': user.name,
      'city': user.city.isNotEmpty ? user.city : 'Pakistan',
      'activeEventsCount': activeEventsCount,
      'platform': 'Planora Pakistan',
    };

    if (totalRevenue > 0) {
      contextData['totalRevenue'] = totalRevenue;
    }

    return contextData;
  }

  Future<void> _handleSend(WidgetRef ref, String text) async {
    if (text.trim().isEmpty) return;

    _messageController.clear();
    _focusNode.unfocus();

    await ref.read(organizerChatProvider.notifier).sendMessage(
          text,
          context: _buildContext(ref),
        );
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(organizerChatProvider);

    ref.listen(organizerChatProvider, (previous, next) {
      if ((previous?.messages.length ?? 0) == 0 && next.messages.length == 1) {
        AnalyticsService.logOrganizerAIChat();
      }
      if (previous?.messages.length != next.messages.length ||
          previous?.isLoading != next.isLoading) {
        _scrollToBottom();
      }
    });

    final greetingMessage = ChatMessageModel(
      id: 'organizer_greeting',
      text: _greetingText,
      isUser: false,
      timestamp: DateTime.now(),
    );

    final displayMessages = [greetingMessage, ...chatState.messages];
    final showSuggestions = chatState.messages.length < 2;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.backgroundDark,
              Color(0xFF0C192E),
              AppColors.backgroundDark,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: Stack(
                  children: [
                    ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount:
                          displayMessages.length + (chatState.isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == displayMessages.length) {
                          return _buildLoadingBubble()
                              .animate()
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                duration: 250.ms,
                                curve: Curves.easeOut,
                              )
                              .fade(duration: 250.ms);
                        }

                        return _buildChatBubble(displayMessages[index])
                            .animate()
                            .slideY(
                              begin: 0.08,
                              end: 0,
                              duration: 300.ms,
                              curve: Curves.easeOutQuad,
                            )
                            .fade(duration: 300.ms);
                      },
                    ),
                    if (showSuggestions)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                AppColors.backgroundDark.withValues(alpha: 0.95),
                              ],
                            ),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: _suggestions.map((suggestion) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: chatState.isLoading
                                        ? null
                                        : () => _handleSend(ref, suggestion),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                          sigmaX: 8,
                                          sigmaY: 8,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.glassWhite,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: AppColors.primaryTeal
                                                  .withValues(alpha: 0.2),
                                            ),
                                          ),
                                          child: Text(
                                            suggestion,
                                            style: GoogleFonts.inter(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: AppColors.primaryTealLight,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ).animate().fade(duration: 400.ms).slideY(begin: 0.2, end: 0),
                        ),
                      ),
                  ],
                ),
              ),
              _buildInputArea(ref, chatState),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryTeal,
            Color(0xFF0D4F4F),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: AppColors.glassWhite, width: 1),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.15),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryTealLight.withValues(alpha: 0.4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: const Icon(
              Icons.psychology_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PlanoraAI',
                  style: GoogleFonts.outfit(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Your Event Business Assistant',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Powered by Planora',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.auto_awesome,
            color: AppColors.primaryTealLight,
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(ChatMessageModel message) {
    final isUser = message.isUser;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              margin: const EdgeInsets.only(right: 8, top: 4),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.backgroundCard,
                border: Border.all(
                  color: AppColors.primaryTeal.withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.event_seat_rounded,
                color: AppColors.primaryTealLight,
                size: 16,
              ),
            ),
          ],
          Flexible(
            child: isUser
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTeal,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(4),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryTeal.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Text(
                      message.text,
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),
                  )
                : ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(4),
                      bottomRight: Radius.circular(16),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                            bottomLeft: Radius.circular(4),
                            bottomRight: Radius.circular(16),
                          ),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Text(
                          message.text,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildLoadingBubble() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(right: 8, top: 4),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.backgroundCard,
              border: Border.all(
                color: AppColors.primaryTeal.withValues(alpha: 0.4),
              ),
            ),
            child: const Icon(
              Icons.event_seat_rounded,
              color: AppColors.primaryTealLight,
              size: 16,
            ),
          ),
          ClipRRect(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
              bottomRight: Radius.circular(16),
            ),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: AppColors.glassWhite,
                  border: Border.all(color: Colors.white10),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(4),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white70,
                          shape: BoxShape.circle,
                        ),
                      )
                          .animate(onPlay: (c) => c.repeat())
                          .fade(duration: 600.ms, delay: (index * 200).ms)
                          .scale(
                            begin: const Offset(0.6, 0.6),
                            end: const Offset(1.1, 1.1),
                          ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(WidgetRef ref, OrganizerChatState chatState) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark.withValues(alpha: 0.85),
        border: const Border(top: BorderSide(color: AppColors.glassWhite)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.glassWhite,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: TextField(
                    controller: _messageController,
                    focusNode: _focusNode,
                    onSubmitted: chatState.isLoading
                        ? null
                        : (val) => _handleSend(ref, val),
                    style: GoogleFonts.inter(color: Colors.white, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Ask about budgeting, marketing, sponsors...',
                      hintStyle: GoogleFonts.inter(
                        color: AppColors.textSecondary.withValues(alpha: 0.7),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _messageController,
            builder: (context, value, child) {
              final canSend =
                  value.text.trim().isNotEmpty && !chatState.isLoading;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: canSend
                        ? [
                            AppColors.primaryTealLight,
                            AppColors.primaryTeal,
                          ]
                        : [Colors.grey.shade800, Colors.grey.shade900],
                  ),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: canSend
                      ? () => _handleSend(ref, _messageController.text)
                      : null,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
