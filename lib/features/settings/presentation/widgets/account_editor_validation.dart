import '../../data/repos/account_repo.dart';

class AccountEditorValidation {
  const AccountEditorValidation({
    required this.action,
    required this.currentPassword,
    required this.newValue,
    required this.text,
  });

  final AccountAction action;
  final String currentPassword, newValue;
  final String Function(String english, String arabic) text;

  String? _required(
    String? value, {
    required String english,
    required String arabic,
  }) => value == null || value.trim().isEmpty ? text(english, arabic) : null;

  String? validateValue(String? value) {
    final required = _required(
      value,
      english: 'This field is required.',
      arabic: 'هذا الحقل مطلوب.',
    );
    if (required != null) return required;

    final trimmed = value!.trim();
    if (action == AccountAction.email &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(trimmed)) {
      return text(
        'Enter a valid email address.',
        'أدخل بريدًا إلكترونيًا صالحًا.',
      );
    }
    if (action == AccountAction.password && value.length < 6) {
      return text('Use at least 6 characters.', 'استخدم ٦ أحرف على الأقل.');
    }
    if (action == AccountAction.password && value == currentPassword) {
      return text('Choose a different password.', 'اختر كلمة مرور مختلفة.');
    }
    return null;
  }

  String? validateCurrent(String? value) => _required(
    value,
    english: 'Enter your current password.',
    arabic: 'أدخل كلمة المرور الحالية.',
  );

  String? validateConfirmation(String? value) => value != newValue
      ? text('Passwords do not match.', 'كلمتا المرور غير متطابقتين.')
      : null;
}
