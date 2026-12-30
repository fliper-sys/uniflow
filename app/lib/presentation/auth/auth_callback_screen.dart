import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../theme/app_theme.dart';

class AuthCallbackScreen extends StatefulWidget {
  const AuthCallbackScreen({super.key, this.flow});

  final String? flow;

  @override
  State<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends State<AuthCallbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _isBusy = false;
  bool _isComplete = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isBusy = true;
      _error = null;
    });

    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _password.text),
      );
      if (mounted) setState(() => _isComplete = true);
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'We could not update your password. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _continueToApp() {
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final configured = AppConfig.supabaseInitialized;
    final session = configured
        ? Supabase.instance.client.auth.currentSession
        : null;
    final isRecovery = widget.flow == 'recovery';
    final callbackError = _callbackError();
    final showPasswordForm =
        configured && session != null && isRecovery && !_isComplete;
    final title = !configured
        ? 'Account service unavailable'
        : showPasswordForm
        ? 'Choose a new password'
        : _isComplete
        ? 'Password updated'
        : session != null
        ? 'You’re all set'
        : 'This link could not be completed';
    final message = !configured
        ? 'UniFlow could not connect to Supabase. Return to the app and try again later.'
        : showPasswordForm
        ? 'Choose a new password for your UniFlow account.'
        : _isComplete
        ? 'Your password has been updated. Continue to UniFlow.'
        : session != null
        ? 'Your sign-in or email confirmation is complete.'
        : callbackError ??
              'The link may have expired or already been used. Request a new one and try again.';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        showPasswordForm
                            ? Icons.lock_reset_rounded
                            : session != null
                            ? Icons.verified_user_outlined
                            : Icons.link_off_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 40,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 10),
                      Text(message, textAlign: TextAlign.center),
                      if (showPasswordForm) ...[
                        const SizedBox(height: 24),
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _password,
                                obscureText: true,
                                enabled: !_isBusy,
                                decoration: const InputDecoration(
                                  labelText: 'New password',
                                  prefixIcon: Icon(Icons.lock_outline_rounded),
                                ),
                                validator: (value) => (value ?? '').length < 8
                                    ? 'Use at least 8 characters.'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _confirmPassword,
                                obscureText: true,
                                enabled: !_isBusy,
                                decoration: const InputDecoration(
                                  labelText: 'Confirm new password',
                                  prefixIcon: Icon(Icons.lock_outline_rounded),
                                ),
                                validator: (value) => value != _password.text
                                    ? 'Passwords do not match.'
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _isBusy ? null : _updatePassword,
                          child: _isBusy
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Update password'),
                        ),
                      ] else ...[
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _continueToApp,
                          child: const Text('Continue to UniFlow'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _callbackError() {
    final query = Uri.base.queryParameters;
    final fragment = Uri.splitQueryString(Uri.base.fragment);
    final description =
        query['error_description'] ?? fragment['error_description'];
    if (description != null && description.trim().isNotEmpty) {
      return description;
    }
    if (query.containsKey('error') || fragment.containsKey('error')) {
      return 'Supabase could not verify this link. Request a new one and try again.';
    }
    return null;
  }
}
