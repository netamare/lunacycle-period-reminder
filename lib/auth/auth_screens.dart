import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app.dart';
import '../routing/app_routes.dart';
import 'auth_repository.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 52),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 30),
                const _Brand(),
                const SizedBox(height: 24),
                const _MoonIllustration(),
                const SizedBox(height: 27),
                Text(
                  'A softer way to\nunderstand your cycle',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: lunaText,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    letterSpacing: -.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Make space for every phase. Find your rhythm with gentle, personal cycle care.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: lunaText.withValues(alpha: .72),
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 28),
                LunaButton(
                  label: 'Get started',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () => _push(context, AppRoutes.register),
                ),
                const SizedBox(height: 13),
                TextButton(
                  onPressed: () => _push(context, AppRoutes.login),
                  child: const Text('I already have an account'),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void _push(BuildContext context, String location) => context.push(location);

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 45,
        height: 45,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [lunaSecondary, lunaPrimary]),
        ),
        child: const Icon(
          Icons.nightlight_round,
          color: Colors.white,
          size: 26,
        ),
      ),
      const SizedBox(width: 11),
      const Text(
        'LunaCycle',
        style: TextStyle(
          color: lunaText,
          fontSize: 25,
          fontWeight: FontWeight.w700,
          letterSpacing: -.7,
        ),
      ),
    ],
  );
}

class _MoonIllustration extends StatelessWidget {
  const _MoonIllustration();
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 220,
    width: 270,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 196,
          height: 196,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE5EE), Color(0xFFE7D5F6)],
            ),
            boxShadow: [
              BoxShadow(
                color: lunaPrimary.withValues(alpha: .2),
                blurRadius: 35,
                offset: const Offset(0, 15),
              ),
            ],
          ),
        ),
        const Icon(Icons.nightlight_round, size: 104, color: Color(0xFFB28BCE)),
        const Positioned(
          top: 25,
          right: 36,
          child: Icon(Icons.auto_awesome, color: Color(0xFFD7A7C5), size: 27),
        ),
        const Positioned(
          bottom: 30,
          left: 26,
          child: Icon(Icons.auto_awesome, color: Color(0xFFB89BD6), size: 20),
        ),
        const Positioned(
          top: 46,
          left: 40,
          child: Icon(Icons.circle, color: Color(0xFFE6B7CD), size: 8),
        ),
        const Positioned(
          bottom: 38,
          right: 35,
          child: Icon(Icons.circle, color: Color(0xFFB89BD6), size: 7),
        ),
      ],
    ),
  );
}

class LunaButton extends StatelessWidget {
  const LunaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.outlined = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final bool outlined;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 54,
    child: outlined
        ? OutlinedButton(
            onPressed: loading ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: lunaText,
              side: const BorderSide(color: Color(0xFFEADFEF)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(17),
              ),
              backgroundColor: Colors.white,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: onPressed == null
                    ? [
                        lunaSecondary.withValues(alpha: .6),
                        lunaPrimary.withValues(alpha: .6),
                      ]
                    : [lunaSecondary, lunaPrimary],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(17),
              boxShadow: [
                BoxShadow(
                  color: lunaPrimary.withValues(alpha: .23),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: loading ? null : onPressed,
                borderRadius: BorderRadius.circular(17),
                child: Center(
                  child: loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            if (icon != null) ...[
                              const SizedBox(width: 9),
                              Icon(icon, size: 19, color: Colors.white),
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
  );
}

class LunaTextField extends StatelessWidget {
  const LunaTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.validator,
    this.obscureText = false,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?)? validator;
  final bool obscureText;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: 3, bottom: 7),
        child: Text(
          label,
          style: const TextStyle(
            color: lunaText,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      TextFormField(
        controller: controller,
        validator: validator,
        obscureText: obscureText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        autocorrect: false,
        decoration: InputDecoration(
          hintText: switch (label) {
            'Full name' => 'Your first and last name',
            'Email address' => 'you@example.com',
            'Password' => 'Enter your password',
            'Create password' => 'Choose a secure password',
            'Confirm password' => 'Enter your password again',
            _ => 'Enter ${label.toLowerCase()}',
          },
          prefixIcon: Icon(icon, size: 20, color: const Color(0xFF9A83A5)),
          suffixIcon: suffix,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFF0E7F1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFF0E7F1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: lunaPrimary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFCC6685)),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFCC6685)),
          ),
        ),
      ),
    ],
  );
}

String? _emailError(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email address';
  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
    return 'Enter a valid email address';
  }
  return null;
}

String? _passwordError(String? value) {
  final password = value ?? '';
  if (password.isEmpty) return 'Enter a password';
  if (password.length < 8) return 'Use at least 8 characters';
  return null;
}

String? _nameError(String? value) =>
    (value
                ?.trim()
                .split(RegExp(r'\s+'))
                .where((part) => part.isNotEmpty)
                .length ??
            0) <
        2
    ? 'Enter your first and last name'
    : null;

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _remember = true;
  bool _loading = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await _authenticate(
      (repository) => repository.signIn(_email.text, _password.text),
    );
  }

  Future<void> _authenticate(
    Future<AuthUser> Function(AuthRepository repository) operation,
  ) async {
    setState(() => _loading = true);
    try {
      await operation(ref.read(authRepositoryProvider));
      if (mounted) context.go(AppRoutes.dashboard);
    } on AuthFailure catch (error) {
      if (mounted) _feedback(error.message);
    } on Object catch (error) {
      if (mounted) _feedback('Sign-in failed. Please try again. $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _feedback(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: lunaText,
      ),
    );
  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Welcome back',
    subtitle: 'Your cycle care space is right here.',
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LunaTextField(
            controller: _email,
            label: 'Email address',
            icon: Icons.mail_outline_rounded,
            validator: _emailError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 15),
          LunaTextField(
            controller: _password,
            label: 'Password',
            icon: Icons.lock_outline_rounded,
            validator: _passwordError,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.done,
            suffix: IconButton(
              tooltip: _showPassword ? 'Hide password' : 'Show password',
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _remember = !_remember),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 34,
                        child: Checkbox(
                          value: _remember,
                          activeColor: lunaPrimary,
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          onChanged: (value) =>
                              setState(() => _remember = value ?? false),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          'Remember me',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: lunaText,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _push(context, AppRoutes.forgotPassword),
                child: const Text(
                  'Forgot password?',
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LunaButton(
            label: 'Log in',
            icon: Icons.arrow_forward_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: 22),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                Text(
                  'New to LunaCycle? ',
                  style: TextStyle(color: lunaText.withValues(alpha: .72)),
                ),
                TextButton(
                  onPressed: () => _push(context, AppRoutes.register),
                  child: const Text('Create an account'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPassword = false;
  bool _agree = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _password.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() => setState(() {});

  @override
  void dispose() {
    _password.removeListener(_onPasswordChanged);
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please agree to the Terms and Privacy Policy to continue.',
          ),
        ),
      );
      return;
    }
    await _authenticate(
      (repository) =>
          repository.register(_email.text, _password.text, _name.text),
    );
  }

  Future<void> _authenticate(
    Future<AuthUser> Function(AuthRepository repository) operation,
  ) async {
    setState(() => _loading = true);
    try {
      await operation(ref.read(authRepositoryProvider));
      if (mounted) {
        final user = ref.read(authRepositoryProvider).currentUser;
        if (user != null) {
          context.go(AppRoutes.dashboard);
        } else {
          _feedback(
            'Account created. Check your inbox and verify your email before logging in.',
          );
        }
      }
    } on AuthFailure catch (error) {
      if (mounted) _feedback(error.message);
    } on Object catch (error) {
      if (mounted) {
        _feedback('Account creation failed. Please try again. $error');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _feedback(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: lunaText,
      ),
    );

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Create your account',
    subtitle: 'A little more in tune, every day.',
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LunaTextField(
            controller: _name,
            label: 'Full name',
            icon: Icons.person_outline_rounded,
            validator: _nameError,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          LunaTextField(
            controller: _email,
            label: 'Email address',
            icon: Icons.mail_outline_rounded,
            validator: _emailError,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          LunaTextField(
            controller: _password,
            label: 'Create password',
            icon: Icons.lock_outline_rounded,
            validator: _passwordError,
            obscureText: !_showPassword,
            textInputAction: TextInputAction.next,
            suffix: IconButton(
              tooltip: _showPassword ? 'Hide password' : 'Show password',
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(
                _showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
          ),
          const SizedBox(height: 8),
          _PasswordStrength(password: _password.text),
          const SizedBox(height: 12),
          LunaTextField(
            controller: _confirm,
            label: 'Confirm password',
            icon: Icons.lock_reset_rounded,
            obscureText: true,
            textInputAction: TextInputAction.done,
            validator: (value) =>
                value != _password.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: _agree,
                activeColor: lunaPrimary,
                onChanged: (value) => setState(() => _agree = value ?? false),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    children: [
                      Text(
                        'I agree to the ',
                        style: TextStyle(
                          color: lunaText.withValues(alpha: .8),
                          fontSize: 12,
                        ),
                      ),
                      _PolicyLink(
                        label: 'Terms',
                        onTap: () => _policy('Terms of Service'),
                      ),
                      Text(
                        ' and ',
                        style: TextStyle(
                          color: lunaText.withValues(alpha: .8),
                          fontSize: 12,
                        ),
                      ),
                      _PolicyLink(
                        label: 'Privacy Policy',
                        onTap: () => _policy('Privacy Policy'),
                      ),
                      const Text(
                        '.',
                        style: TextStyle(color: lunaText, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LunaButton(
            label: 'Create account',
            icon: Icons.arrow_forward_rounded,
            loading: _loading,
            onPressed: _submit,
          ),
          const SizedBox(height: 20),
          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                Text(
                  'Already have an account? ',
                  style: TextStyle(color: lunaText.withValues(alpha: .72)),
                ),
                TextButton(
                  onPressed: () => _push(context, AppRoutes.login),
                  child: const Text('Log in'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  void _policy(String title) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: const Text(
        'This page will be available when LunaCycle account services are configured.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

class _PasswordStrength extends StatelessWidget {
  const _PasswordStrength({required this.password});
  final String password;

  @override
  Widget build(BuildContext context) {
    final checks = [
      password.length >= 8,
      RegExp(r'[A-Z]').hasMatch(password),
      RegExp(r'[0-9]').hasMatch(password),
      RegExp(r'[^A-Za-z0-9]').hasMatch(password),
    ];
    final score = checks.where((good) => good).length;
    final label = password.isEmpty
        ? 'Start here'
        : ['Getting started', 'Fair', 'Good', 'Strong', 'Very strong'][score];
    final color = score < 2
        ? const Color(0xFFD88A9F)
        : score < 4
        ? const Color(0xFFD7A65E)
        : const Color(0xFF7FA58A);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9FC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF2E8F3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.shield_moon_outlined,
                size: 16,
                color: Color(0xFF9A83A5),
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Password strength',
                  style: TextStyle(
                    color: lunaText,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: EdgeInsets.only(right: i == 3 ? 0 : 5),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i < score ? color : const Color(0xFFEDE6EE),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'Use 8+ characters with a number and symbol.',
            style: TextStyle(
              color: lunaText.withValues(alpha: .62),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
      if (mounted) {
        _feedback(
          'If an account exists for that email, a reset link is on its way.',
        );
      }
    } on AuthFailure catch (error) {
      if (mounted) _feedback(error.message);
    } on Object catch (error) {
      if (mounted) _feedback('Could not send a recovery email. $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _feedback(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: lunaText,
      ),
    );

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Reset your password',
    subtitle: 'We’ll help you find your way back.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: const Color(0xFFF4ECF8),
            borderRadius: BorderRadius.circular(17),
          ),
          child: const Row(
            children: [
              Icon(Icons.mark_email_unread_outlined, color: Color(0xFF9979AF)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Enter the email linked to your account. We’ll send a reset link if recovery is available.',
                  style: TextStyle(color: lunaText, height: 1.45, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Form(
          key: _form,
          child: LunaTextField(
            controller: _email,
            label: 'Email address',
            icon: Icons.mail_outline_rounded,
            validator: _emailError,
            keyboardType: TextInputType.emailAddress,
          ),
        ),
        const SizedBox(height: 20),
        LunaButton(
          label: 'Send recovery link',
          icon: Icons.arrow_forward_rounded,
          loading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton.icon(
            onPressed: () => context.go(AppRoutes.login),
            icon: const Icon(Icons.arrow_back_rounded, size: 17),
            label: const Text('Back to log in'),
          ),
        ),
      ],
    ),
  );
}

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _showPassword = false;
  bool _loading = false;
  bool _done = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).updatePassword(_password.text);
      if (mounted) setState(() => _done = true);
    } on AuthFailure catch (error) {
      if (mounted) _feedback(error.message);
    } on Object {
      if (mounted) {
        _feedback('Could not update your password. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continue() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on Object {
      // The password is already updated, so continue to the login page.
    }
    if (mounted) context.go(AppRoutes.login);
  }

  void _feedback(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: lunaText,
      ),
    );

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: _done ? 'Password updated' : 'Choose a new password',
    subtitle: _done
        ? 'You can now log in with your new password.'
        : 'Your reset link opened a secure session. Set a new password to continue.',
    child: _done
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4ECF8),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      color: Color(0xFF7FA58A),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Your password was changed successfully.',
                        style: TextStyle(color: lunaText, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              LunaButton(
                label: 'Continue to log in',
                icon: Icons.arrow_forward_rounded,
                onPressed: _continue,
              ),
            ],
          )
        : Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LunaTextField(
                  controller: _password,
                  label: 'New password',
                  icon: Icons.lock_outline_rounded,
                  validator: _passwordError,
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.next,
                  suffix: IconButton(
                    tooltip: _showPassword
                        ? 'Hide password'
                        : 'Show password',
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _PasswordStrength(password: _password.text),
                const SizedBox(height: 12),
                LunaTextField(
                  controller: _confirm,
                  label: 'Confirm password',
                  icon: Icons.lock_reset_rounded,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) => value != _password.text
                      ? 'Passwords do not match'
                      : null,
                ),
                const SizedBox(height: 18),
                LunaButton(
                  label: 'Update password',
                  icon: Icons.arrow_forward_rounded,
                  loading: _loading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
  );
}

class _PolicyLink extends StatelessWidget {
  const _PolicyLink({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Text(
      label,
      style: const TextStyle(
        color: Color(0xFF8866A3),
        decoration: TextDecoration.underline,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String title;
  final String subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        const Positioned(
          top: -96,
          right: -84,
          child: _SoftOrb(
            size: 250,
            colors: [Color(0x66F4BFD0), Color(0x00F4BFD0)],
          ),
        ),
        const Positioned(
          bottom: -112,
          left: -94,
          child: _SoftOrb(
            size: 270,
            colors: [Color(0x55C9A7EB), Color(0x00C9A7EB)],
          ),
        ),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 460,
                    minHeight: constraints.maxHeight > 26
                        ? constraints.maxHeight - 26
                        : constraints.maxHeight,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(Icons.arrow_back_rounded),
                            tooltip: 'Back',
                            color: lunaText,
                          ),
                          const Spacer(),
                          const _Brand(),
                          const Spacer(),
                          const SizedBox(width: 48),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: lunaText,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.4,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: lunaText.withValues(alpha: .68),
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .96),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0xFFF1E8F1)),
                          boxShadow: [
                            BoxShadow(
                              color: lunaText.withValues(alpha: .06),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: child,
                      ),
                      const SizedBox(height: 14),
                      const Center(
                        child: Text(
                          'A more mindful cycle, at your own pace.',
                          style: TextStyle(
                            color: Color(0xFF9B899F),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _SoftOrb extends StatelessWidget {
  const _SoftOrb({required this.size, required this.colors});
  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .72, end: 1),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.scale(scale: value, child: child),
    ),
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
    ),
  );
}
