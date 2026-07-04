import 'package:flutter/material.dart';

import '../config/app_colors.dart';

class PaymentStepIndicator extends StatelessWidget {
  const PaymentStepIndicator({required this.currentStep, super.key});

  final int currentStep;

  static const List<String> _steps = ['Details', 'Processing', 'Confirmed'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_steps.length, (index) {
        final isCompleted = index < currentStep;
        final isCurrent = index == currentStep;
        final color = isCompleted
            ? AppColors.success
            : isCurrent
            ? AppColors.primaryTealLight
            : AppColors.textSecondary.withValues(alpha: 0.45);

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: isCurrent ? 0.22 : 0.14),
                        border: Border.all(color: color, width: 1.5),
                      ),
                      child: Icon(
                        isCompleted ? Icons.check_rounded : Icons.circle,
                        color: color,
                        size: isCompleted ? 18 : 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      child: Text(
                        _steps[index],
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: color,
                          fontWeight: isCurrent
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (index != _steps.length - 1)
                Container(
                  width: 22,
                  height: 1.5,
                  margin: const EdgeInsets.only(bottom: 22),
                  color: isCompleted
                      ? AppColors.success
                      : AppColors.textSecondary.withValues(alpha: 0.28),
                ),
            ],
          ),
        );
      }),
    );
  }
}
