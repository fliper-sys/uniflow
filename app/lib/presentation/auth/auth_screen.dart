import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/language.dart';
import '../../theme/app_theme.dart';
import '../../theme/anim.dart';
import '../../theme/art.dart';
import '../../theme/svg_icon.dart';
import 'auth_repository.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.backendReady});

  final bool backendReady;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _isRegistering = false;
  bool _consented = false;
  bool _obscurePassword = true;
  bool _isBusy = false;
  String? _notice;
  bool _noticeIsError = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!widget.backendReady || !_formKey.currentState!.validate()) return;
    if (_isRegistering && !_consented) {
      setState(() {
        _notice = 'Confirm account creation to continue.';
        _noticeIsError = true;
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _notice = null;
    });

    try {
      final repository = AuthRepository(Supabase.instance.client);
      if (_isRegistering) {
        final response = await repository.register(
          displayName: _name.text,
          email: _email.text,
          password: _password.text,
          phone: _phone.text,
        );
        if (!mounted) return;
        if (response.session == null) {
          setState(() {
            _isRegistering = false;
            _password.clear();
            _confirmPassword.clear();
            _notice =
                'Account created. Check your email to confirm your address, then sign in.';
            _noticeIsError = false;
          });
        }
      } else {
        await repository.signIn(email: _email.text, password: _password.text);
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _notice = _friendlyAuthError(error.message);
        _noticeIsError = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _notice =
            'We could not reach the account service. Check your connection and try again.';
        _noticeIsError = true;
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!widget.backendReady) return;
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _notice = 'Enter your email address first, then request a reset link.';
        _noticeIsError = true;
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _notice = null;
    });
    try {
      await AuthRepository(Supabase.instance.client).sendPasswordReset(email);
      if (mounted) {
        setState(() {
          _notice =
              'If an account uses that address, a password reset link is on its way.';
          _noticeIsError = false;
        });
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(() {
          _notice = _friendlyAuthError(error.message);
          _noticeIsError = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _notice =
              'We could not send a reset link. Check your connection and try again.';
          _noticeIsError = true;
        });
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  String _friendlyAuthError(String message) {
    final normalized = message.toLowerCase();
    if (normalized.contains('invalid login credentials')) {
      return 'That email and password do not match. Try again or reset your password.';
    }
    if (normalized.contains('already registered') ||
        normalized.contains('already exists')) {
      return 'An account already uses this email. Sign in instead.';
    }
    if (normalized.contains('password')) {
      return 'Use a stronger password and try again.';
    }
    if (normalized.contains('rate limit')) {
      return 'Too many attempts. Wait a little before trying again.';
    }
    return 'We could not complete that request. Check your details and try again.';
  }

  @override
  Widget build(BuildContext context) =>
      Theme(data: AppTheme.dark, child: Builder(builder: _page));

  Widget _page(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: AppColors.night,
          image: DecorationImage(
            image: const AssetImage('assets/brand/wallpaper.jpg'),
            fit: BoxFit.cover,
            // Dimmed so the form stays easy to read.
            colorFilter: ColorFilter.mode(
              Colors.black.withValues(alpha: .25),
              BlendMode.darken,
            ),
          ),
        ),
        child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 30),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 460),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.night.withValues(alpha: .93),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _AuthWordmark(),
                      const Spacer(),
                      SizedBox(
                        height: 36,
                        child: TextButton(
                          onPressed: () => LanguageController.set(
                            LanguageController.language.value == 'ha'
                                ? 'en'
                                : 'ha',
                          ),
                          child: Text(
                            LanguageController.language.value == 'ha'
                                ? 'English'
                                : 'Hausa',
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isWide ? 24 : 12),
                  // Plays a few times, then rests. Left out on the long sign-up form.
                  if (!_isRegistering)
                    const Center(
                      child: Motion(Anim.welcome, height: 170, times: 3),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    _isRegistering ? context.tr('Make UniFlow yours.') : context.tr('Welcome back.'),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isRegistering
                        ? context.tr('Create an account to start building your campus space.')
                        : context.tr('Sign in to pick up where campus life left off.'),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 23),
                  if (!widget.backendReady) ...[
                    const _SetupNotice(),
                    const SizedBox(height: 18),
                  ],
                  if (_notice != null) ...[
                    _MessageBanner(message: context.tr(_notice!), isError: _noticeIsError),
                    const SizedBox(height: 16),
                  ],
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isRegistering) ...[
                          _field(
                            controller: _name,
                            label: context.tr('Full name'),
                            icon: const SvgIcon(SvgIcon.user, size: 20),
                            textCapitalization: TextCapitalization.words,
                            validator: (value) =>
                                (value == null || value.trim().length < 2)
                                ? context.tr('Enter your name.')
                                : null,
                          ),
                          const SizedBox(height: 14),
                          _field(
                            controller: _phone,
                            label: context.tr('Phone number (optional)'),
                            icon: const Icon(Icons.phone_outlined, size: 20),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 14),
                        ],
                        _field(
                          controller: _email,
                          label: context.tr('Email address'),
                          icon: const SvgIcon('at', size: 20),
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            return RegExp(
                                  r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                                ).hasMatch(email)
                                ? null
                                : context.tr('Enter a valid email address.');
                          },
                        ),
                        const SizedBox(height: 14),
                        _field(
                          controller: _password,
                          label: context.tr('Password'),
                          icon: const SvgIcon('lock', size: 20),
                          obscureText: _obscurePassword,
                          suffix: IconButton(
                            tooltip: _obscurePassword
                                ? context.tr('Show password')
                                : context.tr('Hide password'),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: SvgIcon(
                              _obscurePassword ? 'unlock' : 'lock',
                              size: 20,
                            ),
                          ),
                          validator: (value) => (value ?? '').length < 8
                              ? context.tr('Use at least 8 characters.')
                              : null,
                        ),
                        if (!_isRegistering) ...[
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _isBusy ? null : _resetPassword,
                              child: Text(context.tr('Forgot password?')),
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: 14),
                          _field(
                            controller: _confirmPassword,
                            label: context.tr('Confirm password'),
                            icon: const SvgIcon('lock', size: 20),
                            obscureText: _obscurePassword,
                            validator: (value) => value != _password.text
                                ? context.tr('Passwords do not match.')
                                : null,
                          ),
                          const SizedBox(height: 13),
                          CheckboxListTile.adaptive(
                            value: _consented,
                            onChanged: _isBusy
                                ? null
                                : (value) => setState(
                                    () => _consented = value ?? false,
                                  ),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              context.tr('I agree to create this account and receive an email to verify my address.'),
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 52,
                          child: FilledButton(
                            onPressed: _isBusy || !widget.backendReady
                                ? null
                                : _submit,
                            child: _isBusy
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    _isRegistering
                                        ? context.tr('Create account')
                                        : context.tr('Sign in'),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: TextButton(
                            onPressed: _isBusy
                                ? null
                                : () => setState(() {
                                    _isRegistering = !_isRegistering;
                                    _notice = null;
                                  }),
                            child: Text(
                              _isRegistering
                                  ? context.tr('Already have an account? Sign in')
                                  : context.tr('New to UniFlow? Create an account'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required Widget icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      obscureText: obscureText,
      autocorrect: false,
      enabled: !_isBusy,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Center(widthFactor: 1, heightFactor: 1, child: icon),
        prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        suffixIcon: suffix,
      ),
    );
  }
}

class _SetupNotice extends StatelessWidget {
  const _SetupNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5DF),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFFEAD9A9)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.link_off_rounded, size: 20, color: Color(0xFF755914)),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'Connect a Supabase project with SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY before creating or signing in to an account.',
              style: TextStyle(
                color: Color(0xFF493A1B),
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError
        ? const Color(0xFF9C3D38)
        : Theme.of(context).colorScheme.onSurface;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isError ? const Color(0xFFFFEEEC) : Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: TextStyle(color: color, fontSize: 13, height: 1.4),
      ),
    );
  }
}

class _AuthWordmark extends StatelessWidget {
  const _AuthWordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandLogo(),
        const SizedBox(width: 10),
        Text(
          'uniflow',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.8,
          ),
        ),
      ],
    );
  }
}
