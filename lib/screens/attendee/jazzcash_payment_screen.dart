import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../config/app_colors.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/payment_step_indicator.dart';
import '../../widgets/teal_button.dart';

enum _PaymentStage { details, processing, success }

enum _PaymentMethod { mobileAccount, debitCard, wallet }

class JazzCashPaymentScreen extends StatefulWidget {
  const JazzCashPaymentScreen({
    required this.amount,
    required this.eventTitle,
    required this.ticketType,
    required this.quantity,
    required this.onPaymentSuccess,
    super.key,
  });

  final double amount;
  final String eventTitle;
  final String ticketType;
  final int quantity;
  final FutureOr<void> Function(String transactionId) onPaymentSuccess;

  @override
  State<JazzCashPaymentScreen> createState() => _JazzCashPaymentScreenState();
}

class _JazzCashPaymentScreenState extends State<JazzCashPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mobileController = TextEditingController();
  final _cnicController = TextEditingController();
  final _cardController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();
  final _cardholderController = TextEditingController();
  final _currency = NumberFormat.decimalPattern('en_PK');

  _PaymentStage _stage = _PaymentStage.details;
  _PaymentMethod _method = _PaymentMethod.mobileAccount;
  int _visibleProcessingSteps = 0;
  String? _transactionId;
  DateTime? _paidAt;

  final List<String> _processingSteps = const [
    'Connecting to JazzCash...',
    'Verifying account...',
    'Processing transaction...',
    'Confirming payment...',
  ];

  @override
  void dispose() {
    _mobileController.dispose();
    _cnicController.dispose();
    _cardController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _cardholderController.dispose();
    super.dispose();
  }

  String get _formattedAmount =>
      'PKR ${_currency.format(widget.amount.round())}';

  int get _indicatorStep {
    return switch (_stage) {
      _PaymentStage.details => 0,
      _PaymentStage.processing => 1,
      _PaymentStage.success => 2,
    };
  }

  Future<void> _startProcessing() async {
    if (_method != _PaymentMethod.wallet &&
        !_formKey.currentState!.validate()) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _stage = _PaymentStage.processing;
      _visibleProcessingSteps = 0;
    });

    for (var i = 0; i < _processingSteps.length; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      setState(() => _visibleProcessingSteps = i + 1);
    }

    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;

    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    setState(() {
      _transactionId = 'TXN${timestamp.substring(timestamp.length - 8)}';
      _paidAt = DateTime.now();
      _stage = _PaymentStage.success;
    });
  }

  Future<void> _finishPayment() async {
    final transactionId = _transactionId;
    if (transactionId == null) return;
    await widget.onPaymentSuccess(transactionId);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _stage != _PaymentStage.processing,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: _stage == _PaymentStage.processing
                ? null
                : () => Navigator.of(context).pop(),
          ),
          backgroundColor: _stage == _PaymentStage.processing
              ? Colors.white
              : AppColors.backgroundDark,
          foregroundColor: _stage == _PaymentStage.processing
              ? const Color(0xFF222222)
              : AppColors.textPrimary,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'JazzCash',
                style: TextStyle(
                  color: Color(0xFFEE3124),
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Secure Payment',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: _stage == _PaymentStage.processing
                      ? Colors.black54
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 360),
          child: switch (_stage) {
            _PaymentStage.details => _buildDetailsStage(context),
            _PaymentStage.processing => _buildProcessingStage(context),
            _PaymentStage.success => _buildSuccessStage(context),
          },
        ),
      ),
    );
  }

  Widget _buildDetailsStage(BuildContext context) {
    return _PaymentShell(
      key: const ValueKey('details'),
      currentStep: _indicatorStep,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.eventTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.quantity}x ${widget.ticketType}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _formattedAmount,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.primaryTealLight,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.06),
            const SizedBox(height: 18),
            _methodTabs(),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: switch (_method) {
                _PaymentMethod.mobileAccount => _mobileAccountFields(),
                _PaymentMethod.debitCard => _cardFields(),
                _PaymentMethod.wallet => _walletFields(context),
              },
            ),
            const SizedBox(height: 24),
            TealButton(
              text: 'Pay $_formattedAmount',
              onPressed: _startProcessing,
            ),
          ],
        ),
      ),
    );
  }

  Widget _methodTabs() {
    final methods = <(_PaymentMethod, String)>[
      (_PaymentMethod.mobileAccount, 'Mobile Account'),
      (_PaymentMethod.debitCard, 'Debit Card'),
      (_PaymentMethod.wallet, 'Wallet'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: methods.map((method) {
          final selected = _method == method.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              selected: selected,
              label: Text(method.$2),
              selectedColor: const Color(0xFFEE3124).withValues(alpha: 0.20),
              backgroundColor: AppColors.glassWhite,
              side: BorderSide(
                color: selected
                    ? const Color(0xFFEE3124)
                    : const Color(0x33FFFFFF),
              ),
              onSelected: (_) => setState(() => _method = method.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _mobileAccountFields() {
    return GlassCard(
      key: const ValueKey('mobile'),
      child: Column(
        children: [
          TextFormField(
            controller: _mobileController,
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) {
              final input = value?.trim() ?? '';
              if (!RegExp(r'^03[0-9]{9}$').hasMatch(input)) {
                return 'Enter a valid JazzCash number, e.g. 03XXXXXXXXX';
              }
              return null;
            },
            decoration: const InputDecoration(
              labelText: 'Mobile Number',
              hintText: '03XX-XXXXXXX',
              prefixIcon: Icon(Icons.phone_android_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _cnicController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            validator: (value) {
              if (!RegExp(r'^[0-9]{6}$').hasMatch(value ?? '')) {
                return 'Enter exactly 6 CNIC digits';
              }
              return null;
            },
            decoration: const InputDecoration(
              labelText: 'CNIC Last 6 Digits',
              hintText: 'Last 6 digits of CNIC',
              counterText: '',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.info_outline,
                color: Color(0xFFEE3124),
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'A confirmation will be sent to your JazzCash number',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardFields() {
    return GlassCard(
      key: const ValueKey('card'),
      child: Column(
        children: [
          TextFormField(
            controller: _cardController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(16),
              _CardNumberFormatter(),
            ],
            validator: (value) {
              final digits = (value ?? '').replaceAll(' ', '');
              if (!RegExp(r'^[0-9]{16}$').hasMatch(digits)) {
                return 'Enter a valid 16 digit card number';
              }
              return null;
            },
            decoration: const InputDecoration(
              labelText: 'Card Number',
              hintText: '4242 4242 4242 4242',
              prefixIcon: Icon(Icons.credit_card_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _expiryController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                    _ExpiryFormatter(),
                  ],
                  validator: (value) {
                    if (!RegExp(
                      r'^(0[1-9]|1[0-2])\/[0-9]{2}$',
                    ).hasMatch(value ?? '')) {
                      return 'Use MM/YY';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(labelText: 'Expiry'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _cvvController,
                  keyboardType: TextInputType.number,
                  maxLength: 3,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (value) {
                    if (!RegExp(r'^[0-9]{3}$').hasMatch(value ?? '')) {
                      return '3 digits';
                    }
                    return null;
                  },
                  decoration: const InputDecoration(
                    labelText: 'CVV',
                    counterText: '',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _cardholderController,
            validator: (value) {
              if ((value ?? '').trim().length < 3) {
                return 'Enter cardholder name';
              }
              return null;
            },
            decoration: const InputDecoration(
              labelText: 'Cardholder Name',
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
        ],
      ),
    );
  }

  Widget _walletFields(BuildContext context) {
    return GlassCard(
      key: const ValueKey('wallet'),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: Color(0xFFEE3124),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JazzCash Wallet Balance',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'PKR 10,000 (Demo)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.primaryTealLight,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProcessingStage(BuildContext context) {
    return Container(
      key: const ValueKey('processing'),
      color: Colors.white,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              PaymentStepIndicator(currentStep: _indicatorStep),
              const Spacer(),
              SizedBox(
                    width: 112,
                    height: 112,
                    child: CircularProgressIndicator(
                      strokeWidth: 7,
                      color: const Color(0xFFEE3124),
                      backgroundColor: const Color(
                        0xFFEE3124,
                      ).withValues(alpha: 0.12),
                    ),
                  )
                  .animate(onPlay: (controller) => controller.repeat())
                  .rotate(duration: 1200.ms),
              const SizedBox(height: 30),
              Text(
                'Processing Payment...',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFF222222),
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Please do not press back or close the app',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 34),
              ...List.generate(_visibleProcessingSteps, (index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _processingSteps[index],
                        style: const TextStyle(color: Color(0xFF222222)),
                      ),
                    ],
                  ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.12),
                );
              }),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessStage(BuildContext context) {
    final transactionId = _transactionId ?? '';
    final paidAt = _paidAt ?? DateTime.now();

    return _PaymentShell(
      key: const ValueKey('success'),
      currentStep: _indicatorStep,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
                width: 116,
                height: 116,
                margin: const EdgeInsets.symmetric(horizontal: 100),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.success,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.success.withValues(alpha: 0.35),
                      blurRadius: 28,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 64,
                ),
              )
              .animate()
              .scale(duration: 450.ms, curve: Curves.elasticOut)
              .fadeIn(),
          const SizedBox(height: 24),
          Text(
            'Payment Successful!',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            _formattedAmount,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.primaryTealLight,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            transactionId,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'monospace',
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          GlassCard(
            child: Column(
              children: [
                _ReceiptRow(label: 'Event', value: widget.eventTitle),
                _ReceiptRow(
                  label: 'Tickets',
                  value: '${widget.quantity}x ${widget.ticketType}',
                ),
                _ReceiptRow(label: 'Amount Paid', value: _formattedAmount),
                _ReceiptRow(label: 'Transaction ID', value: transactionId),
                _ReceiptRow(
                  label: 'Date & Time',
                  value: DateFormat('d MMM y, h:mm a').format(paidAt),
                ),
                _ReceiptRow(label: 'Payment Method', value: _methodLabel),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TealButton(text: 'View My Ticket', onPressed: _finishPayment),
        ],
      ),
    );
  }

  String get _methodLabel {
    return switch (_method) {
      _PaymentMethod.mobileAccount => 'JazzCash Mobile Account',
      _PaymentMethod.debitCard => 'JazzCash Debit Card',
      _PaymentMethod.wallet => 'JazzCash Wallet',
    };
  }
}

class _PaymentShell extends StatelessWidget {
  const _PaymentShell({
    required this.child,
    required this.currentStep,
    super.key,
  });

  final Widget child;
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    return Container(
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
          child: Column(
            children: [
              PaymentStepIndicator(currentStep: currentStep),
              const SizedBox(height: 22),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i != 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll('/', '');
    final text = digits.length > 2
        ? '${digits.substring(0, 2)}/${digits.substring(2)}'
        : digits;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
