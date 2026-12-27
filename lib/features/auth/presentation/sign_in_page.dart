import 'package:driftlogapp/core/journal/journal_backend.dart';
import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Email and password sign-in, with the same account as on the web.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    final error = !email.contains('@')
        ? 'Enter your email address.'
        : _password.text.length < 8
        ? 'Your password has at least 8 characters.'
        : null;
    setState(() => _error = error);
    if (error != null) return;
    setState(() => _busy = true);
    try {
      await context.journal.signIn(email, _password.text, create: _creating);
      TextInput.finishAutofillContext();
    } on JournalProblem catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = context.sans(13, color: c.muted, weight: FontWeight.w500);
    return StatusBarStyle(
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 448,
                    minHeight: box.maxHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 24),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 48),
                          child: Column(
                            children: [
                              const LogoMark(size: 56),
                              const SizedBox(height: 20),
                              Semantics(
                                header: true,
                                child: Text(
                                  'Driftlog',
                                  style: context.serif(
                                    40,
                                    line: 48,
                                    weight: FontWeight.w500,
                                    spacing: -0.02,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'A quiet place to write things down.',
                                textAlign: TextAlign.center,
                                style: context.serif(
                                  17,
                                  line: 26,
                                  color: c.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AutofillGroup(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ExcludeSemantics(
                                child: Text('Email', style: label),
                              ),
                              const SizedBox(height: 6),
                              DriftField(
                                key: const Key('email'),
                                controller: _email,
                                label: 'Email',
                                hint: 'you@example.com',
                                keyboardType: TextInputType.emailAddress,
                                action: TextInputAction.next,
                                autofill: const [AutofillHints.email],
                              ),
                              const SizedBox(height: 16),
                              ExcludeSemantics(
                                child: Text('Password', style: label),
                              ),
                              const SizedBox(height: 6),
                              DriftField(
                                key: const Key('password'),
                                controller: _password,
                                label: 'Password',
                                obscure: true,
                                action: TextInputAction.done,
                                autofill: [
                                  _creating
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                onSubmitted: (_) => _submit(),
                              ),
                              if (_error != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      _error!,
                                      style: context.sans(14, color: c.danger),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 24),
                              PillButton.filled(
                                _busy
                                    ? 'One moment…'
                                    : _creating
                                    ? 'Create account'
                                    : 'Sign in',
                                onTap: _busy ? null : _submit,
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: TextAction(
                                  _creating
                                      ? 'Already have an account? Sign in'
                                      : 'First time here? Create your account',
                                  color: c.faint,
                                  onTap: () => setState(() {
                                    _creating = !_creating;
                                    _error = null;
                                  }),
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
        ),
      ),
    );
  }
}
