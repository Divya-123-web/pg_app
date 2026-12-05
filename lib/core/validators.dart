/// Reusable form validators. Each returns an error message,
/// or null when the value is valid (Flutter's TextFormField convention).
class Validators {
  static String? required(String? value, [String fieldName = 'This field']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    final regex = RegExp(r'^[\w\.\-+]+@([\w\-]+\.)+[A-Za-z]{2,}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  /// Exactly 10 digits.
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    if (!RegExp(r'^[0-9]{10}$').hasMatch(value.trim())) {
      return 'Phone number must be exactly 10 digits';
    }
    return null;
  }

  /// At least 6 characters, with a letter and a number.
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Use letters and numbers in your password';
    }
    return null;
  }

  static String? confirmPassword(String? value, String original) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != original) {
      return 'Passwords do not match';
    }
    return null;
  }

  /// A positive whole number (used for rent amounts).
  static String? amount(String? value, [String fieldName = 'Amount']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    final number = int.tryParse(value.trim());
    if (number == null || number <= 0) {
      return 'Enter a valid $fieldName';
    }
    return null;
  }

  /// Checks that max rent is not less than min rent.
  static String? rentMax(String? value, String minValue) {
    final basic = amount(value, 'Maximum rent');
    if (basic != null) return basic;
    final min = int.tryParse(minValue.trim()) ?? 0;
    final max = int.parse(value!.trim());
    if (max < min) {
      return 'Maximum rent must be more than minimum rent';
    }
    return null;
  }
}