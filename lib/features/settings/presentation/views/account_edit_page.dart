import '../widgets/account_editor_validation.dart';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/studio_motion.dart';
import '../../../auth/domain/entities/auth_account.dart';
import '../../data/repos/account_repo.dart';
import '../manager/account_action_cubit.dart';

import '../widgets/account_editor_content.dart';
import '../widgets/account_editor_feedback.dart';

/// The dedicated full-screen page for changing the signed-in user's name.
class EditNamePage extends AccountEditPage {
  const EditNamePage({
    super.key,
    required super.account,
    required super.createActions,
  }) : super(action: AccountAction.name);
}

/// The dedicated full-screen page for changing the signed-in user's email.
class ChangeEmailPage extends AccountEditPage {
  const ChangeEmailPage({
    super.key,
    required super.account,
    required super.createActions,
  }) : super(action: AccountAction.email);
}

/// The dedicated full-screen page for changing the signed-in user's password.
class ChangePasswordPage extends AccountEditPage {
  const ChangePasswordPage({
    super.key,
    required super.account,
    required super.createActions,
  }) : super(action: AccountAction.password);
}

/// Shared implementation for the three account editors.
///
/// The public action-specific subclasses keep each flow independently
/// addressable while this stateful implementation keeps validation, loading,
/// feedback, and submission behavior consistent.
class AccountEditPage extends StatefulWidget {
  const AccountEditPage({
    super.key,
    required this.action,
    required this.account,
    required this.createActions,
  }) : assert(action != AccountAction.delete);

  final AccountAction action;
  final AuthAccount account;
  final AccountActionCubit Function() createActions;

  @override
  State<AccountEditPage> createState() => _AccountEditPageState();
}

class _AccountEditPageState extends State<AccountEditPage> {
  final _form = GlobalKey<FormState>();
  late final _value = TextEditingController(
    text: widget.action == AccountAction.name
        ? widget.account.displayName ?? ''
        : '',
  );
  final _current = TextEditingController();
  final _confirm = TextEditingController();

  AccountActionCubit? _actions;
  AccountActionState get _state =>
      _actions?.state ?? const AccountActionState();
  bool get _busy => _state.busy;
  bool get _saved => _state.saved;
  String? get _error => _state.error == null ? null : _errorText(_state.error!);

  @override
  void initState() {
    super.initState();
    _value.addListener(_clearFeedbackOnEdit);
    _current.addListener(_clearFeedbackOnEdit);
    _confirm.addListener(_clearFeedbackOnEdit);
  }

  bool get _ar => Directionality.of(context) == TextDirection.rtl;
  bool get _password => widget.action == AccountAction.password;
  bool get _email => widget.action == AccountAction.email;

  String text(String en, String ar) => _ar ? ar : en;

  String get _title => switch (widget.action) {
    AccountAction.name => text('Edit name', 'تعديل الاسم'),
    AccountAction.email => text('Change email', 'تغيير البريد الإلكتروني'),
    _ => text('Change password', 'تغيير كلمة المرور'),
  };

  String get _description => switch (widget.action) {
    AccountAction.name => text(
      'Choose the name shown across your ROEYA workspace.',
      'اختر الاسم الذي يظهر في مساحة عملك داخل رؤية.',
    ),
    AccountAction.email => text(
      'We’ll send a verification link to your new email address.',
      'سنرسل رابط تحقق إلى بريدك الإلكتروني الجديد.',
    ),
    _ => text(
      'Confirm your current password, then choose a new one.',
      'أكد كلمة المرور الحالية، ثم اختر كلمة مرور جديدة.',
    ),
  };

  IconData get _icon => switch (widget.action) {
    AccountAction.name => Icons.person_outline_rounded,
    AccountAction.email => Icons.alternate_email_rounded,
    _ => Icons.lock_outline_rounded,
  };

  String get _successTitle => switch (widget.action) {
    AccountAction.name => text('Name updated', 'تم تحديث الاسم'),
    AccountAction.email => text('Check your inbox', 'تحقق من بريدك'),
    _ => text('Password changed', 'تم تغيير كلمة المرور'),
  };

  String get _successBody => switch (widget.action) {
    AccountAction.name => text(
      'Your display name is now up to date.',
      'تم تحديث الاسم الظاهر في ملفك الشخصي.',
    ),
    AccountAction.email => text(
      'Open the verification link in your new inbox to finish changing your email.',
      'افتح رابط التحقق في بريدك الجديد لإكمال تغيير البريد الإلكتروني.',
    ),
    _ => text(
      'Your new password is ready to use the next time you sign in.',
      'كلمة المرور الجديدة جاهزة للاستخدام عند تسجيل الدخول مرة أخرى.',
    ),
  };

  @override
  void dispose() {
    _value.removeListener(_clearFeedbackOnEdit);
    _current.removeListener(_clearFeedbackOnEdit);
    _confirm.removeListener(_clearFeedbackOnEdit);
    _value.dispose();
    _current.dispose();
    _confirm.dispose();
    _actions?.close();
    super.dispose();
  }

  void _clearFeedbackOnEdit() {
    if (!mounted || _busy || _error == null) return;
    setState(() => _actions?.clearError());
  }

  Future<void> _save() async {
    if (_busy || _saved) return;
    if (!_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final actions = _actions ??= widget.createActions();
    final update = actions.update(
      widget.account.uid,
      widget.action,
      _value.text,
      _current.text,
    );
    setState(() {});
    await update;
    if (mounted) setState(() {});
  }

  String _errorText(String code) {
    return switch (code) {
      'wrong-password' || 'invalid-credential' || 'invalid-login-credentials' =>
        text('Check your current password.', 'تحقق من كلمة المرور الحالية.'),
      'weak-password' => text(
        'Choose a stronger password.',
        'اختر كلمة مرور أقوى.',
      ),
      'invalid-email' => text(
        'Enter a valid email address.',
        'أدخل بريدًا إلكترونيًا صالحًا.',
      ),
      'email-already-in-use' => text(
        'This email is already in use.',
        'هذا البريد مستخدم بالفعل.',
      ),
      'too-many-requests' => text(
        'Please wait before trying again.',
        'انتظر قليلًا ثم حاول مجددًا.',
      ),
      'network-request-failed' => text(
        'Check your connection and retry.',
        'تحقق من اتصالك ثم حاول مجددًا.',
      ),
      'requires-recent-login' => text(
        'Sign in again to confirm your identity.',
        'سجّل الدخول مجددًا لتأكيد هويتك.',
      ),
      _ => text(
        'Could not save your changes. Please retry.',
        'تعذر حفظ التغييرات. حاول مجددًا.',
      ),
    };
  }

  void _close() {
    if (!_busy && mounted) Navigator.of(context).pop();
  }

  AccountEditorValidation get _validation => AccountEditorValidation(
    action: widget.action,
    currentPassword: _current.text,
    newValue: _value.text,
    text: text,
  );

  @override
  Widget build(BuildContext context) {
    final colors = StudioColors.of(context);
    final enabled = !_busy;

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: _busy ? null : _close),
          automaticallyImplyLeading: false,
          title: Text(_title),
          backgroundColor: colors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              StudioSpace.gutter,
              StudioSpace.s,
              StudioSpace.gutter,
              StudioSpace.xxl,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: AnimatedSwitcher(
                  duration: StudioMotion.duration(context, StudioMotion.quick),
                  switchInCurve: StudioMotion.ease,
                  switchOutCurve: StudioMotion.ease,
                  child: _saved
                      ? AccountEditorSuccess(
                          key: const ValueKey('account-success'),
                          title: _successTitle,
                          body: _successBody,
                          doneLabel: text('Done', 'تم'),
                          onDone: _close,
                        )
                      : AccountEditorContent(
                          key: const ValueKey('account-editor'),
                          form: _form,
                          icon: _icon,
                          title: _title,
                          description: _description,
                          accountEmail: _email ? widget.account.email : null,
                          current: _current,
                          value: _value,
                          confirm: _confirm,
                          password: _password,
                          email: _email,
                          enabled: enabled,
                          error: _error,
                          saveLabel: text('Save Changes', 'حفظ التغييرات'),
                          visibilityLabel: text(
                            'Show or hide password',
                            'إظهار أو إخفاء كلمة المرور',
                          ),
                          currentValidator: _password || _email
                              ? _validation.validateCurrent
                              : null,
                          valueValidator: (value) =>
                              _validation.validateValue(value),
                          confirmationValidator: _password
                              ? (value) =>
                                    _validation.validateConfirmation(value)
                              : null,
                          onSave: _save,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
