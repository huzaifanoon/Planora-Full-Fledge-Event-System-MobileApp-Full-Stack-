import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/analytics_service.dart';
import '../../services/auth_service.dart';
import '../../utils/validators.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/google_role_setup_sheet.dart';
import '../../widgets/teal_button.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final List<String> _cities = const [
    'Karachi',
    'Lahore',
    'Islamabad',
    'Rawalpindi',
    'Peshawar',
    'Multan',
    'Other',
  ];

  UserRole _selectedRole = UserRole.attendee;
  String _selectedCity = 'Karachi';
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _registerWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final result = await ref
          .read(authServiceProvider)
          .signInWithGoogle(deferProfileCreation: true);

      if (!mounted) return;

      if (!result.isNewUser) {
        final user = await ref
            .read(firestoreServiceProvider)
            .getUser(result.credential.user!.uid)
            .first;
        if (!mounted) return;
        _showMessage('You already have an account. Redirecting to your dashboard.');
        context.go(_homeRouteForRole(user?.role ?? UserRole.attendee));
        return;
      }

      final setup = await showGoogleRoleSetupSheet(
        context,
        initialCity: _selectedCity,
      );

      if (!mounted) return;

      if (setup == null) {
        await ref.read(authServiceProvider).signOut();
        _showMessage('Google sign-up cancelled.');
        return;
      }

      await ref.read(authServiceProvider).completeGoogleProfile(
            role: setup.role,
            city: setup.city,
            phone: _phoneController.text.trim(),
          );

      await AnalyticsService.logSignUp(setup.role.name);

      if (!mounted) return;
      context.go(_homeRouteForRole(setup.role));
    } on AuthServiceException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Google sign-up failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await ref
          .read(authServiceProvider)
          .signUpWithEmail(
            _emailController.text,
            _passwordController.text,
            _nameController.text,
            _phoneController.text,
            _selectedRole,
            _selectedCity,
          );
      await AnalyticsService.logSignUp(_selectedRole.name);
      await ref.read(authServiceProvider).signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Account created! Please check your email to verify before logging in.',
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 6),
        ),
      );
      context.go('/login');
    } on AuthServiceException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Could not create your account. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.backgroundDark, AppColors.backgroundCard],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: GlassCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Create Account',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _nameController,
                      validator: Validators.validateName,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _emailController,
                      validator: Validators.validateEmail,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phoneController,
                      validator: Validators.validatePhone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone',
                        hintText: '03xx or +92 format',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCity,
                      decoration: const InputDecoration(
                        labelText: 'City',
                        prefixIcon: Icon(Icons.location_city_outlined),
                      ),
                      items: _cities
                          .map(
                            (city) => DropdownMenuItem(
                              value: city,
                              child: Text(city),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedCity = value);
                        }
                      },
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Choose your role',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _RoleCard(
                          label: 'Attendee',
                          icon: Icons.confirmation_number_outlined,
                          role: UserRole.attendee,
                          selectedRole: _selectedRole,
                          onTap: _selectRole,
                        ),
                        const SizedBox(width: 10),
                        _RoleCard(
                          label: 'Organizer',
                          icon: Icons.dashboard_customize_outlined,
                          role: UserRole.organizer,
                          selectedRole: _selectedRole,
                          onTap: _selectRole,
                        ),
                        const SizedBox(width: 10),
                        _RoleCard(
                          label: 'Vendor',
                          icon: Icons.storefront_outlined,
                          role: UserRole.vendor,
                          selectedRole: _selectedRole,
                          onTap: _selectRole,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      validator: Validators.validatePassword,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirmPassword,
                      validator: (value) {
                        if ((value ?? '').isEmpty) {
                          return 'Confirm password is required';
                        }
                        if (value != _passwordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureConfirmPassword =
                                !_obscureConfirmPassword,
                          ),
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    TealButton(
                      text: 'Register',
                      onPressed: _register,
                      isLoading: _isLoading,
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'OR',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: _isLoading ? null : _registerWithGoogle,
                      icon: const Text(
                        'G',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: AppColors.primaryTealLight,
                        ),
                      ),
                      label: const Text('Sign up with Google'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Already have an account?',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: () => context.go('/login'),
                          child: const Text('Login'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.06),
          ),
        ),
      ),
    );
  }

  void _selectRole(UserRole role) {
    setState(() => _selectedRole = role);
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.label,
    required this.icon,
    required this.role,
    required this.selectedRole,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final UserRole role;
  final UserRole selectedRole;
  final ValueChanged<UserRole> onTap;

  @override
  Widget build(BuildContext context) {
    final selected = role == selectedRole;

    return Expanded(
      child: InkWell(
        onTap: () => onTap(role),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryTeal.withValues(alpha: 0.16)
                : AppColors.glassWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColors.primaryTealLight
                  : const Color(0x33FFFFFF),
              width: selected ? 1.6 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primaryTealLight.withValues(alpha: 0.25),
                      blurRadius: 18,
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primaryTealLight),
              const SizedBox(height: 8),
              FittedBox(child: Text(label)),
            ],
          ),
        ),
      ),
    );
  }
}

String _homeRouteForRole(UserRole role) {
  return switch (role) {
    UserRole.attendee => '/attendee/home',
    UserRole.organizer => '/organizer/home',
    UserRole.vendor => '/vendor/dashboard',
    UserRole.admin => '/admin/dashboard',
  };
}
