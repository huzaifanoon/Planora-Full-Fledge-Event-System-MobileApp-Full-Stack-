import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../config/app_colors.dart';
import '../../main.dart';
import '../../models/event_model.dart';
import '../../models/ticket_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/analytics_service.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/teal_button.dart';
import 'jazzcash_payment_screen.dart';

class TicketPurchaseScreen extends ConsumerStatefulWidget {
  const TicketPurchaseScreen({required this.event, super.key});

  final EventModel event;

  @override
  ConsumerState<TicketPurchaseScreen> createState() =>
      _TicketPurchaseScreenState();
}

class _TicketPurchaseScreenState extends ConsumerState<TicketPurchaseScreen> {
  final NumberFormat _currency = NumberFormat.decimalPattern('en_PK');
  TicketType _ticketType = TicketType.general;
  int _quantity = 1;
  bool _isCreatingTicket = false;

  double get _unitPrice {
    return _ticketType == TicketType.vip
        ? widget.event.vipPrice
        : widget.event.ticketPrice;
  }

  double get _totalAmount => _unitPrice * _quantity;

  String get _formattedTotal => 'PKR ${_currency.format(_totalAmount.round())}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Buy Tickets'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundDark, AppColors.backgroundCard],
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.event.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.event.venue}, ${widget.event.city}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      decoration: TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _TicketTypeSelector(
                    selectedType: _ticketType,
                    generalPrice: widget.event.ticketPrice,
                    vipPrice: widget.event.vipPrice,
                    onChanged: (type) => setState(() => _ticketType = type),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        'Quantity',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      IconButton.filledTonal(
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '$_quantity',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton.filledTonal(
                        onPressed: _quantity < 10
                            ? () => setState(() => _quantity++)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const Divider(height: 34),
                  Row(
                    children: [
                      Text(
                        'Total',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      Text(
                        _formattedTotal,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: AppColors.primaryTealLight,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  TealButton(
                    text: 'Pay with JazzCash',
                    isLoading: _isCreatingTicket,
                    onPressed: _openJazzCashPayment,
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.06),
          ),
        ),
      ),
    );
  }

  Future<void> _openJazzCashPayment() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JazzCashPaymentScreen(
          amount: _totalAmount,
          eventTitle: widget.event.title,
          ticketType: _ticketType.name.toUpperCase(),
          quantity: _quantity,
          onPaymentSuccess: _handlePaymentSuccess,
        ),
      ),
    );
  }

  Future<void> _handlePaymentSuccess(String transactionId) async {
    if (_isCreatingTicket) return;
    setState(() => _isCreatingTicket = true);

    try {
      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser == null) {
        throw Exception('Please log in to create your ticket.');
      }

      final user = await ref
          .read(firestoreServiceProvider)
          .getUser(authUser.uid)
          .first;
      final ticket = TicketModel(
        id: const Uuid().v4(),
        eventId: widget.event.id,
        eventTitle: widget.event.title,
        eventDate: widget.event.date,
        userId: authUser.uid,
        userName: user?.name ?? authUser.displayName ?? 'Planora Guest',
        type: _ticketType,
        quantity: _quantity,
        totalAmount: _totalAmount,
        purchaseDate: DateTime.now(),
        qrData:
            'PLANORA|${widget.event.id}|${authUser.uid}|$transactionId|$_quantity|${_ticketType.name}',
        status: TicketStatus.active,
        transactionId: transactionId,
      );

      await ref.read(firestoreServiceProvider).purchaseTicket(ticket);
      await AnalyticsService.logTicketPurchased(
        widget.event.id,
        _totalAmount,
        _quantity,
      );

      if (!mounted) return;
      rootScaffoldMessengerKey.currentState?.clearMaterialBanners();
      context.go('/attendee/home?tab=1');
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            'Ticket confirmed! Your ticket for ${widget.event.title} is ready.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Payment succeeded, but ticket creation failed. Please contact support.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCreatingTicket = false);
    }
  }

}

class _TicketTypeSelector extends StatelessWidget {
  const _TicketTypeSelector({
    required this.selectedType,
    required this.generalPrice,
    required this.vipPrice,
    required this.onChanged,
  });

  final TicketType selectedType;
  final double generalPrice;
  final double vipPrice;
  final ValueChanged<TicketType> onChanged;

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.decimalPattern('en_PK');
    return Row(
      children: [
        Expanded(
          child: _TicketTypeCard(
            label: 'General',
            price: 'PKR ${currency.format(generalPrice.round())}',
            selected: selectedType == TicketType.general,
            onTap: () => onChanged(TicketType.general),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _TicketTypeCard(
            label: 'VIP',
            price: 'PKR ${currency.format(vipPrice.round())}',
            selected: selectedType == TicketType.vip,
            onTap: () => onChanged(TicketType.vip),
          ),
        ),
      ],
    );
  }
}

class _TicketTypeCard extends StatelessWidget {
  const _TicketTypeCard({
    required this.label,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryTeal.withValues(alpha: 0.18)
              : AppColors.glassWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primaryTealLight
                : const Color(0x33FFFFFF),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              price,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
