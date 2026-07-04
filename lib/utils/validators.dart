class Validators {
  const Validators._();

  static String? validateEmail(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'Email is required';
    }
    if (!input.contains('@')) {
      return 'Email must include @ (e.g. name@gmail.com)';
    }

    final parts = input.split('@');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return 'Enter a valid email address';
    }

    final domain = parts[1];
    if (!domain.contains('.') ||
        domain.startsWith('.') ||
        domain.endsWith('.') ||
        domain.split('.').any((segment) => segment.isEmpty)) {
      return 'Enter a valid email domain (e.g. gmail.com)';
    }

    if (RegExp(r'(\.[a-zA-Z]+)\1$').hasMatch(domain)) {
      return 'Invalid domain (e.g. double .com.com)';
    }

    final emailRegex = RegExp(
      r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
    );
    if (!emailRegex.hasMatch(input)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final input = value ?? '';

    if (input.isEmpty) {
      return 'Password is required';
    }
    if (input.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!RegExp(r'[A-Z]').hasMatch(input)) {
      return 'Password must include an uppercase letter';
    }
    if (!RegExp(r'\d').hasMatch(input)) {
      return 'Password must include a number';
    }
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=/\\[\]~`]').hasMatch(input)) {
      return 'Password must include a special character';
    }
    return null;
  }

  static String? validatePhone(String? value) {
    final input = value?.trim().replaceAll(RegExp(r'[\s-]'), '') ?? '';
    final phoneRegex = RegExp(r'^(?:\+92|0092|92|0)3[0-9]{9}$');

    if (input.isEmpty) {
      return 'Phone number is required';
    }
    if (!phoneRegex.hasMatch(input)) {
      return 'Enter a valid Pakistani phone number';
    }
    return null;
  }

  static String? validateName(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'Name is required';
    }
    if (input.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (RegExp(r'\d').hasMatch(input)) {
      return 'Name cannot include numbers';
    }
    return null;
  }

  static String? validatePrice(String? value) {
    final input = value?.trim() ?? '';
    final amount = double.tryParse(input);

    if (input.isEmpty) {
      return 'Price is required';
    }
    if (amount == null || amount <= 0) {
      return 'Enter a positive price';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldName) {
    if ((value ?? '').trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? validateEventCapacity(String? value) {
    final input = value?.trim() ?? '';
    final capacity = int.tryParse(input);

    if (input.isEmpty) {
      return 'Capacity is required';
    }
    if (capacity == null || capacity <= 0) {
      return 'Enter a positive whole number';
    }
    return null;
  }

  static String? validateUrl(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return null;
    }

    final uri = Uri.tryParse(input);
    final hasValidScheme = uri?.scheme == 'http' || uri?.scheme == 'https';
    if (uri == null || !hasValidScheme || uri.host.isEmpty) {
      return 'Enter a valid URL';
    }
    return null;
  }
}
