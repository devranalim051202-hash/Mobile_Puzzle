import 'package:material_ui/material_ui.dart';

import '../services/auth.dart';
import '../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.auth});

  final AuthService auth;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await widget.auth.register(_email.text.trim(), _password.text);
      } else {
        await widget.auth.signIn(_email.text.trim(), _password.text);
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: WarmBackdrop(
      child: SafeArea(
        child: Form(
          key: _formKey,
          child: MenuBody(
            children: [
              Text(
                'Yapboz',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displayMedium
                    ?.copyWith(color: amber, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 32),
              TextFormField(
                controller: _email,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'E-posta'),
                validator: (value) =>
                    value == null || !value.trim().contains('@')
                    ? 'Geçerli bir e-posta gir.'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                enabled: !_busy,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Şifre'),
                validator: (value) => (value?.length ?? 0) < 6
                    ? 'Şifre en az 6 karakter olmalı.'
                    : null,
              ),
              if (_register) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmation,
                  enabled: !_busy,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Şifre (tekrar)',
                  ),
                  validator: (value) =>
                      value != _password.text ? 'Şifreler aynı değil.' : null,
                ),
              ],
              const SizedBox(height: 24),
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: Colors.red)),
                const SizedBox(height: 12),
              ],
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_register ? 'Kayıt ol' : 'Giriş yap'),
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () {
                        _formKey.currentState!.reset();
                        setState(() {
                          _register = !_register;
                          _confirmation.clear();
                          _error = null;
                        });
                      },
                child: Text(
                  _register
                      ? 'Zaten hesabın var mı? Giriş yap'
                      : 'Hesabın yok mu? Kayıt ol',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
