import 'package:flutter/material.dart';
import '../widgets/portfolio_media.dart';
import 'studio_controller.dart';
import 'studio_routes.dart';
import 'studio_widgets.dart';

class StudioAuthScreen extends StatefulWidget {
  const StudioAuthScreen({
    super.key,
    required this.controller,
    required this.path,
    required this.onRoute,
    this.recoveryToken = '',
  });
  final StudioController controller;
  final String path;
  final ValueChanged<String> onRoute;
  final String recoveryToken;
  @override
  State<StudioAuthScreen> createState() => StudioAuthScreenState();
}

class StudioAuthScreenState extends State<StudioAuthScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool reveal = false;
  bool done = false;
  String? message;
  bool get reset => widget.path.endsWith('/reset');
  bool get forgot => widget.path.endsWith('/forgot');

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (forgot) {
        await widget.controller.api.request(
          'auth/forgot',
          method: 'POST',
          data: {'email': email.text.trim()},
        );
        if (mounted) {
          setState(
            () => message =
                'If the address is registered, a reset link will arrive by email.',
          );
        }
      } else if (reset) {
        await widget.controller.api.request(
          'auth/reset',
          method: 'POST',
          data: {'token': widget.recoveryToken, 'password': password.text},
        );
        if (mounted) {
          setState(() {
            done = true;
            message = 'Password updated. You can sign in now.';
          });
        }
      } else {
        await widget.controller.login(email.text.trim(), password.text);
        if (mounted) widget.onRoute(StudioPage.dashboard.path);
      }
    } catch (error) {
      if (mounted) setState(() => message = error.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invalidReset = reset && widget.recoveryToken.isEmpty;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, bounds) => SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (bounds.maxHeight - 40).clamp(0, double.infinity),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: StudioPanel(
                  padding: 30,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const StudioMark(),
                      const SizedBox(height: 24),
                      Text(
                        reset
                            ? 'Choose a new password'
                            : forgot
                            ? 'Reset your password'
                            : 'Admin sign in',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 20),
                      if (invalidReset)
                        const Text(
                          'Open the reset link from your email or request a new link.',
                        ),
                      if (!done && !invalidReset)
                        AutofillGroup(
                          child: Form(
                            key: form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!reset)
                                  TextFormField(
                                    controller: email,
                                    autofocus: true,
                                    autofillHints: const [
                                      AutofillHints.username,
                                      AutofillHints.email,
                                    ],
                                    keyboardType: TextInputType.emailAddress,
                                    decoration: const InputDecoration(
                                      labelText: 'Email',
                                      prefixIcon: Icon(Icons.mail_outline),
                                    ),
                                    validator: (value) =>
                                        value != null && value.contains('@')
                                        ? null
                                        : 'Enter your email address.',
                                  ),
                                if (!reset && !forgot)
                                  const SizedBox(height: 14),
                                if (!forgot)
                                  TextFormField(
                                    controller: password,
                                    obscureText: !reveal,
                                    autofillHints: [
                                      reset
                                          ? AutofillHints.newPassword
                                          : AutofillHints.password,
                                    ],
                                    decoration: InputDecoration(
                                      labelText: reset
                                          ? 'New password'
                                          : 'Password',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: reveal
                                            ? 'Hide password'
                                            : 'Show password',
                                        onPressed: () =>
                                            setState(() => reveal = !reveal),
                                        icon: Icon(
                                          reveal
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: (value) =>
                                        (value ?? '').length < (reset ? 12 : 1)
                                        ? (reset
                                              ? 'Use at least 12 characters.'
                                              : 'Enter your password.')
                                        : null,
                                    onFieldSubmitted: (_) => submit(),
                                  ),
                                const SizedBox(height: 18),
                                FilledButton(
                                  onPressed: busy ? null : submit,
                                  child: Text(
                                    busy
                                        ? 'Please wait…'
                                        : reset
                                        ? 'Set new password'
                                        : forgot
                                        ? 'Send reset link'
                                        : 'Sign in',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (message != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(message!),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          TextButton(
                            onPressed: () => widget.onRoute(
                              reset || forgot
                                  ? '/admin/login'
                                  : '/admin/forgot',
                            ),
                            child: Text(
                              reset || forgot
                                  ? 'Back to sign in'
                                  : 'Forgot password?',
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              if (reset) {
                                widget.onRoute('/admin/forgot');
                              } else {
                                openPortfolioLink(context, '/');
                              }
                            },
                            child: Text(
                              reset ? 'Request new link' : 'Public portfolio',
                            ),
                          ),
                        ],
                      ),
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
}
