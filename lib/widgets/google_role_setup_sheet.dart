import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_colors.dart';
import '../models/user_model.dart';
import '../widgets/teal_button.dart';

/// Bottom sheet to pick role and city after Google sign-up.
Future<({UserRole role, String city})?> showGoogleRoleSetupSheet(
  BuildContext context, {
  String initialCity = 'Karachi',
}) {
  return showModalBottomSheet<({UserRole role, String city})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return _GoogleRoleSetupSheet(initialCity: initialCity);
    },
  );
}

class _GoogleRoleSetupSheet extends StatefulWidget {
  const _GoogleRoleSetupSheet({required this.initialCity});

  final String initialCity;

  @override
  State<_GoogleRoleSetupSheet> createState() => _GoogleRoleSetupSheetState();
}

class _GoogleRoleSetupSheetState extends State<_GoogleRoleSetupSheet> {
  UserRole _selectedRole = UserRole.attendee;
  late String _selectedCity;

  static const _cities = [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Peshawar',
    'Multan',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _selectedCity = widget.initialCity;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        decoration: const BoxDecoration(
          color: AppColors.backgroundCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Complete your profile',
              style: GoogleFonts.outfit(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose how you will use Planora',
              style: GoogleFonts.inter(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Text('Your role', style: GoogleFonts.inter(color: Colors.white54, fontSize: 12)),
            const SizedBox(height: 10),
            Row(
              children: [
                _RoleChip(
                  label: 'Attendee',
                  icon: Icons.confirmation_number_outlined,
                  role: UserRole.attendee,
                  selected: _selectedRole == UserRole.attendee,
                  onTap: () => setState(() => _selectedRole = UserRole.attendee),
                ),
                const SizedBox(width: 8),
                _RoleChip(
                  label: 'Organizer',
                  icon: Icons.dashboard_customize_outlined,
                  role: UserRole.organizer,
                  selected: _selectedRole == UserRole.organizer,
                  onTap: () => setState(() => _selectedRole = UserRole.organizer),
                ),
                const SizedBox(width: 8),
                _RoleChip(
                  label: 'Vendor',
                  icon: Icons.storefront_outlined,
                  role: UserRole.vendor,
                  selected: _selectedRole == UserRole.vendor,
                  onTap: () => setState(() => _selectedRole = UserRole.vendor),
                ),
              ],
            ),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              initialValue: _selectedCity,
              decoration: const InputDecoration(
                labelText: 'City',
                prefixIcon: Icon(Icons.location_city_outlined),
              ),
              dropdownColor: AppColors.backgroundCard,
              items: _cities
                  .map((city) => DropdownMenuItem(value: city, child: Text(city)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedCity = value);
              },
            ),
            const SizedBox(height: 22),
            TealButton(
              text: 'Continue',
              onPressed: () => Navigator.pop(context, (role: _selectedRole, city: _selectedCity)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.icon,
    required this.role,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final UserRole role;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryTeal.withValues(alpha: 0.18)
                : AppColors.glassWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primaryTealLight : const Color(0x33FFFFFF),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primaryTealLight, size: 22),
              const SizedBox(height: 6),
              FittedBox(
                child: Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
