import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/app_colors.dart';
import '../../models/chat_message_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/events_provider.dart';

class AIChatScreen extends ConsumerStatefulWidget {
  const AIChatScreen({super.key});

  @override
  ConsumerState<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends ConsumerState<AIChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Scroll to bottom when keyboard focus changes
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        _scrollToBottom();
      }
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
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutQuart,
        );
      });
    }
  }

  Future<void> _handleSend(WidgetRef ref, String text) async {
    if (text.trim().isEmpty) return;

    _messageController.clear();
    _focusNode.unfocus();

    // Fetch user context parameters
    final user = ref.read(currentUserProvider).value;
    final city = user?.city ?? '';
    final role = user?.role.name ?? 'attendee';

    // Fetch local events list to get accurate event count
    final eventsAsync = ref.read(eventsProvider((city: city.isNotEmpty ? city : null, category: null)));
    final eventsCount = eventsAsync.value?.length ?? 0;

    final contextData = {
      'role': role,
      'city': city,
      'eventsCount': eventsCount,
    };

    // Send the message via Riverpod chatNotifier
    await ref.read(chatProvider.notifier).sendMessage(text, context: contextData);
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    
    // Automatically scroll to bottom when a new message or loading state changes
    ref.listen(chatProvider, (previous, next) {
      if (previous?.messages.length != next.messages.length || 
          previous?.isLoading != next.isLoading) {
        _scrollToBottom();
      }
    });

    final greetingMessage = ChatMessageModel(
      id: 'greeting',
      text: "Hi! I'm Planora AI👋 I can help you plan events, find vendors, estimate budgets, and more. What are you working on?",
      isUser: false,
      timestamp: DateTime.now(),
    );

    final displayMessages = [greetingMessage, ...chatState.messages];
    final showSuggestions = chatState.messages.length < 2;

    final suggestions = [
      "Find vendors in my city",
      "Estimate budget for a wedding",
      "How do I create an event?",
      "Best event halls in Rawalpindi"
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.backgroundDark,
              Color(0xFF0C192E), // Custom beautiful deep-teal/navy tone
              AppColors.backgroundDark,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Premium Custom AppBar
              _buildAppBar(context),

              // Chat Messages List Area
              Expanded(
                child: Stack(
                  children: [
                    ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount: displayMessages.length + (chatState.isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == displayMessages.length) {
                          // Render typing loading bubble
                          return _buildLoadingBubble()
                              .animate()
                              .slideY(begin: 0.1, end: 0.0, duration: 250.ms, curve: Curves.easeOut)
                              .fade(duration: 250.ms);
                        }

                        final message = displayMessages[index];
                        return _buildChatBubble(message)
                            .animate()
                            .slideY(begin: 0.08, end: 0.0, duration: 300.ms, curve: Curves.easeOutQuad)
                            .fade(duration: 300.ms);
                      },
                    ),

                    // Quick Suggestion Chips floating right above input field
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
                                AppColors.backgroundDark.withOpacity(0.95),
                              ],
                            ),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: suggestions.map((suggestion) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: GestureDetector(
                                    onTap: chatState.isLoading 
                                        ? null 
                                        : () => _handleSend(ref, suggestion),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: AppColors.glassWhite,
                                            borderRadius: BorderRadius.circular(20),
                                            border: Border.all(
                                              color: AppColors.primaryTeal.withOpacity(0.2),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            suggestion,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.tealAccent.shade200,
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

              // Bottom Glass Input Row
              _buildInputArea(ref, chatState),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark.withOpacity(0.4),
        border: const Border(
          bottom: BorderSide(color: AppColors.glassWhite, width: 1),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios, color: AppColors.textPrimary, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 4),
          // AI Robot Avatar inside nice circle with glowing teal border
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryTeal.withOpacity(0.4),
                  AppColors.secondaryBrick.withOpacity(0.3),
                ],
              ),
              border: Border.all(color: AppColors.primaryTealLight.withOpacity(0.5), width: 1.5),
            ),
            child: const Icon(
              Icons.smart_toy,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Colors.white, AppColors.primaryTealLight],
                  ).createShader(bounds),
                  child: Text(
                    "PlanoraAI",
                    style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  "Powered by Planora",
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(ChatMessageModel message) {
    final isUser = message.isUser;
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            // Avatar for AI
            Container(
              margin: const EdgeInsets.only(right: 8, top: 4),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.backgroundCard,
                border: Border.all(color: AppColors.primaryTeal.withOpacity(0.4), width: 1),
              ),
              child: const Icon(
                Icons.smart_toy,
                color: Colors.tealAccent,
                size: 16,
              ),
            ),
          ],
          Flexible(
            child: isUser
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                          color: AppColors.primaryTeal.withOpacity(0.2),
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
                        fontWeight: FontWeight.w400,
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
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppColors.glassWhite,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                            bottomLeft: Radius.circular(4),
                            bottomRight: Radius.circular(16),
                          ),
                          border: Border.all(
                            color: AppColors.glassWhite.withOpacity(0.08),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          message.text,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8), // Right margin for symmetry
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingBubble() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(right: 8, top: 4),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.backgroundCard,
              border: Border.all(color: AppColors.primaryTeal.withOpacity(0.4), width: 1),
            ),
            child: const Icon(
              Icons.smart_toy,
              color: Colors.tealAccent,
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
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(4),
                    bottomRight: Radius.circular(16),
                  ),
                  border: Border.all(
                    color: AppColors.glassWhite.withOpacity(0.08),
                    width: 1,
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
                      ).animate(
                        onPlay: (controller) => controller.repeat(),
                      ).fade(
                        duration: 600.ms,
                        delay: (index * 200).ms,
                      ).scale(
                        begin: const Offset(0.6, 0.6),
                        end: const Offset(1.1, 1.1),
                        curve: Curves.easeInOut,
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

  Widget _buildInputArea(WidgetRef ref, ChatState chatState) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.backgroundDark.withOpacity(0.85),
        border: const Border(
          top: BorderSide(color: AppColors.glassWhite, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Glassmorphic Input Field
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.glassWhite,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: AppColors.glassWhite.withOpacity(0.08),
                      width: 1,
                    ),
                  ),
                  child: ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _messageController,
                    builder: (context, value, child) {
                      return TextField(
                        controller: _messageController,
                        focusNode: _focusNode,
                        onSubmitted: chatState.isLoading ? null : (val) => _handleSend(ref, val),
                        style: GoogleFonts.inter(color: Colors.white, fontSize: 15),
                        decoration: InputDecoration(
                          hintText: "Type a message...",
                          hintStyle: GoogleFonts.inter(color: AppColors.textSecondary.withOpacity(0.7)),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Circular Send Button (Teal Gradient)
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _messageController,
            builder: (context, value, child) {
              final isTextEmpty = value.text.trim().isEmpty;
              final canSend = !isTextEmpty && !chatState.isLoading;

              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: canSend
                        ? [AppColors.primaryTealLight, AppColors.primaryTeal]
                        : [Colors.grey.shade800, Colors.grey.shade900],
                  ),
                ),
                child: IconButton(
                  icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  onPressed: canSend ? () => _handleSend(ref, _messageController.text) : null,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
