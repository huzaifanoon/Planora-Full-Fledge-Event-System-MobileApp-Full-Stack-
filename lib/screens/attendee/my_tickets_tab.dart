import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../config/app_colors.dart';
import '../../models/ticket_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';

class MyTicketsTab extends ConsumerWidget {
  const MyTicketsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final firestore = ref.watch(firestoreServiceProvider);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              'My Tickets',
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: userAsync.when(
              data: (user) {
                if (user == null) {
                  return const Center(child: Text('Please log in.'));
                }
                return StreamBuilder<List<TicketModel>>(
                  stream: firestore.getUserTickets(user.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight));
                    }
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
                    }

                    final tickets = snapshot.data ?? [];
                    if (tickets.isEmpty) {
                      return const EmptyState(
                        icon: Icons.local_activity_outlined,
                        title: 'No Tickets Yet',
                        subtitle: 'When you purchase tickets, they will appear here.',
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 100),
                      itemCount: tickets.length,
                      itemBuilder: (context, index) {
                        return _buildTicketCard(tickets[index]);
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryTealLight)),
              error: (e, st) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCard(TicketModel ticket) {
    final dateFormat = DateFormat('MMM dd, yyyy • h:mm a');
    final isUsed = ticket.status == TicketStatus.used;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.eventTitle,
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        dateFormat.format(ticket.purchaseDate),
                        style: GoogleFonts.inter(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Amount: PKR ${ticket.totalAmount.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          color: AppColors.primaryTealLight,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isUsed ? AppColors.secondaryBrick.withValues(alpha: 0.2) : AppColors.primaryTeal.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isUsed ? AppColors.secondaryBrick.withValues(alpha: 0.5) : AppColors.primaryTeal.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          isUsed ? 'USED' : 'ACTIVE',
                          style: GoogleFonts.inter(
                            color: isUsed ? AppColors.secondaryBrickLight : AppColors.primaryTealLight,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // QR Code
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: QrImageView(
                    data: ticket.id,
                    version: QrVersions.auto,
                    size: 80.0,
                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Colors.black),
                    dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: Colors.black),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
