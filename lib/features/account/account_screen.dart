import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/services.dart';
import '../../core/brand.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../services/cloud/cloud_auth.dart';

/// Optional sign-in: email/password or Google. Reached from Settings.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

enum _Mode { signIn, create }

class _AccountScreenState extends State<AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.signIn;
  bool _obscure = true;
  bool _busy = false;
  String? _error;
  String? _info;

  CloudAuth get _auth => appState.auth;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final result = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (result == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed in. Syncing your practice in the background.')),
      );
      context.pop();
    } else if (result != CloudAuth.cancelled) {
      setState(() => _error = result);
    }
  }

  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    _run(() => _mode == _Mode.signIn
        ? _auth.signInWithEmail(_email.text, _password.text)
        : _auth.createAccount(_email.text, _password.text, displayName: _name.text));
  }

  Future<void> _forgot() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() {
        _error = 'Enter your email above, then tap "Forgot password?" again.';
        _info = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await _auth.sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result == null) {
        _info = 'If an account exists for $email, a reset link is on its way.';
      } else {
        _error = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final creating = _mode == _Mode.create;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => context.pop()),
      ),
      body: PageBody(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          ContentWidth(
            maxWidth: 440,
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandIcon(size: 64)),
                  const SizedBox(height: 16),
                  Text('Back up & sync', style: context.text.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Text(
                    'Keep your practice history safe and in step across your devices.',
                    style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 22),
                  SegmentedButton<_Mode>(
                    segments: const [
                      ButtonSegment(value: _Mode.signIn, label: Text('Sign in')),
                      ButtonSegment(value: _Mode.create, label: Text('Create account')),
                    ],
                    selected: {_mode},
                    showSelectedIcon: false,
                    onSelectionChanged: _busy
                        ? null
                        : (v) => setState(() {
                            _mode = v.first;
                            _error = null;
                            _info = null;
                          }),
                  ),
                  const SizedBox(height: 18),
                  if (creating) ...[
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(labelText: 'Name (optional)'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => (v ?? '').trim().contains('@') ? null : 'Enter a valid email address',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    autofillHints: [creating ? AutofillHints.newPassword : AutofillHints.password],
                    onFieldSubmitted: (_) => _busy ? null : _submit(),
                    decoration: InputDecoration(
                      labelText: 'Password',
                      helperText: creating ? 'At least 6 characters' : null,
                      suffixIcon: IconButton(
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) {
                      final p = v ?? '';
                      if (p.isEmpty) return 'Enter your password';
                      if (creating && p.length < 6) return 'Use at least 6 characters';
                      return null;
                    },
                  ),
                  if (!creating)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: _busy ? null : _forgot, child: const Text('Forgot password?')),
                    )
                  else
                    const SizedBox(height: 12),
                  if (_error != null) ...[
                    InfoBanner(icon: Icons.error_outline_rounded, color: context.colors.error, text: _error!),
                    const SizedBox(height: 12),
                  ],
                  if (_info != null) ...[
                    InfoBanner(icon: Icons.mark_email_read_outlined, color: context.echo.success, text: _info!),
                    const SizedBox(height: 12),
                  ],
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                        : Text(creating ? 'Create account' : 'Sign in'),
                  ),
                  if (_auth.googleAvailable) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        const Expanded(child: Divider()),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('or', style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant)),
                        ),
                        const Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () => _run(_auth.signInWithGoogle),
                      icon: const _GoogleMark(),
                      label: const Text('Continue with Google'),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const InfoBanner(
                    icon: Icons.cloud_off_outlined,
                    text: 'Optional. Just Echo works fully offline. Signing in backs up your history, scores and '
                        'settings. Audio recordings stay on the device that made them.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A simple four-colour "G" for the Google button.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) => ShaderMask(
    shaderCallback: (r) => const SweepGradient(
      colors: [Color(0xFF4285F4), Color(0xFF34A853), Color(0xFFFBBC05), Color(0xFFEA4335), Color(0xFF4285F4)],
    ).createShader(r),
    child: const Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, height: 1)),
  );
}
