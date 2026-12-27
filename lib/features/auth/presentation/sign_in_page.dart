import 'package:driftlogapp/core/journal/journal_store.dart';
import 'package:driftlogapp/core/theme/drift_text.dart';
import 'package:driftlogapp/core/widgets/controls.dart';
import 'package:driftlogapp/core/widgets/drift_icon.dart';
import 'package:driftlogapp/core/widgets/page_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Email and password sign-in. Nothing is checked or sent yet: any email and
/// a password of eight characters opens the sample journal.
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _creating = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final error = !_email.text.contains('@')
        ? 'Enter your email address.'
        : _password.text.length < 8
        ? 'Your password has at least 8 characters.'
        : null;
    setState(() => _error = error);
    if (error == null) context.journal.signedIn = true;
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
                                _creating ? 'Create account' : 'Sign in',
                                onTap: _submit,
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
