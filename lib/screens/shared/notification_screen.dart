import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/empty_state.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  Stream<List<NotificationModel>>? _notifStream;
  String? _cachedUserId;

  // Icon and color per notification type
  static IconData _iconFor(String type) {
    switch (type) {
      case 'event_removed':
        return Icons.event_busy_rounded;
      case 'vendor_removed':
        return Icons.storefront_outlined;
      case 'ticket_confirmed':
      case 'ticket_purchased':
        return Icons.confirmation_number_rounded;
      case 'booking_confirmed':
        return Icons.check_circle_outline_rounded;
      case 'booking_cancelled':
        return Icons.cancel_outlined;
      case 'sponsor_approved':
        return Icons.monetization_on_rounded;
      case 'sponsor_rejected':
        return Icons.money_off_rounded;
      default:
        return Icons.notifications_outlined;
    }
  }

  static Color _colorFor(String type) {
    switch (type) {
      case 'event_removed':
      case 'vendor_removed':
      case 'booking_cancelled':
      case 'sponsor_rejected':
        return AppColors.secondaryBrick;
      case 'ticket_confirmed':
      case 'ticket_purchased':
      case 'booking_confirmed':
      case 'sponsor_approved':
        return AppColors.primaryTealLight;
      default:
        return Colors.white54;
    }
  }

  void _ensureNotificationStream(String userId) {
    if (_cachedUserId == userId && _notifStream != null) return;
    _cachedUserId = userId;
    _notifStream = ref.read(firestoreServiceProvider).getUserNotifications(userId);
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        title: Text(
          'Notifications',
          style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 17),
        ),
        actions: [
          // Mark all read action
          userAsync.when(
            data: (user) {
              if (user == null) return const SizedBox.shrink();
              return TextButton(
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  final firestore = ref.read(firestoreServiceProvider);
                  final notifications = await firestore.getUserNotifications(user.id).first;
                  for (final n in notifications) {
                    if (!n.isRead) {
                      await firestore.markNotificationAsRead(user.id, n.id);
                    }
                  }
                },
                child: Text('Mark all read', style: GoogleFonts.inter(color: AppColors.primaryTealLight, fontSize: 12)),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.backgroundDark, Color(0xFF0D1424), AppColors.backgroundDark],
              ),
            ),
          ),
          userAsync.when(
            data: (user) {
              if (user == null) {
                return const Center(child: Text('Please sign in to view notifications.'));
              }

              _ensureNotificationStream(user.id);

              return StreamBuilder<List<NotificationModel>>(
                stream: _notifStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Could not load notifications.\n${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.redAccent),
                        ),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                  }

                  final notifications = snapshot.data!;
                  if (notifications.isEmpty) {
                    return const EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'No notifications yet',
                      subtitle: 'You are all caught up! Updates about your events, bookings, and sponsors will appear here.',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final n = notifications[index];
                      return _buildNotificationCard(context, ref, n);
                    },
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight)),
            error: (err, _) => Center(child: Text('Error: $err')),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context, WidgetRef ref, NotificationModel n) {
    final iconData = _iconFor(n.type);
    final color = _colorFor(n.type);
    final timeStr = _formatTime(n.createdAt);

    return Dismissible(
      key: Key(n.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade900.withOpacity(0.3),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
      ),
      onDismissed: (_) async {
        HapticFeedback.lightImpact();
        // Mark read on dismiss (soft-dismiss)
        await ref.read(firestoreServiceProvider).markNotificationAsRead(n.userId, n.id);
      },
      child: GestureDetector(
        onTap: () async {
          HapticFeedback.lightImpact();
          if (!n.isRead) {
            await ref.read(firestoreServiceProvider).markNotificationAsRead(n.userId, n.id);
          }
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: n.isRead ? AppColors.glassWhite : color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: n.isRead ? Colors.white10 : color.withOpacity(0.3),
                    width: n.isRead ? 0.5 : 1.0,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon badge
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(iconData, color: color, size: 18),
                    ),
                    const SizedBox(width: 14),
                    // Text content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  n.title,
                                  style: GoogleFonts.outfit(
                                    color: Colors.white,
                                    fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (!n.isRead)
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            n.body,
                            style: GoogleFonts.inter(
                              color: Colors.white60,
                              fontSize: 11,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            timeStr,
                            style: GoogleFonts.inter(color: Colors.white38, fontSize: 9),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('d MMM y').format(dt);
  }
}
