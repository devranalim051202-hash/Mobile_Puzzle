import 'package:flutter/services.dart';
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
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _setMode(bool register) {
    if (_busy || _register == register) return;
    _formKey.currentState?.reset();
    setState(() {
      _register = register;
      _confirmation.clear();
      _error = null;
    });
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

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String label,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    final radius = BorderRadius.circular(16);
    const errorColor = Color(0xFFFF8A80);
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      floatingLabelStyle: const TextStyle(color: amber),
      errorStyle: const TextStyle(
        color: errorColor,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(icon, color: amber, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xB3160E09),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Color(0x3BFFFFFF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: amber, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: errorColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: errorColor, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: Color(0x24FFFFFF)),
      ),
    );
  }

  Widget _modeTab({required String label, required bool selected, required VoidCallback onTap}) {
    return Expanded(
      child: Material(
        color: selected ? amber : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _busy ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? const Color(0xFF3A2200) : Colors.white70,
                fontSize: 15,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: const Color(0xFF2A1C12),
      body: WarmBackdrop(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0x33FFB74D),
                              border: Border.all(
                                color: const Color(0x99FFB74D),
                                width: 1.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x40000000),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.extension_rounded,
                              size: 34,
                              color: amber,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Yapboz',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.displayMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  shadows: const [
                                    Shadow(
                                      blurRadius: 16,
                                      color: Colors.black87,
                                    ),
                                  ],
                                ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _register
                                ? 'Hesabını oluştur, yapbozlarını güvenle sakla.'
                                : 'Kaldığın yerden devam etmek için giriş yap.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: const Color(0xD9FFF3E0)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xD61F150E),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: const Color(0x52FFB74D)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x66000000),
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xCC140D08),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0x33FFB74D),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _modeTab(
                                    label: 'Giriş',
                                    selected: !_register,
                                    onTap: () => _setMode(false),
                                  ),
                                  _modeTab(
                                    label: 'Kayıt',
                                    selected: _register,
                                    onTap: () => _setMode(true),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _email,
                              enabled: !_busy,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              style: const TextStyle(color: Colors.white),
                              decoration: _fieldDecoration(
                                context,
                                label: 'E-posta',
                                icon: Icons.mail_outline_rounded,
                              ),
                              validator: (value) =>
                                  value == null || !value.trim().contains('@')
                                  ? 'Geçerli bir e-posta gir.'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _password,
                              enabled: !_busy,
                              obscureText: _obscurePassword,
                              textInputAction: _register
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              onFieldSubmitted: _register
                                  ? null
                                  : (_) => _submit(),
                              style: const TextStyle(color: Colors.white),
                              decoration: _fieldDecoration(
                                context,
                                label: 'Şifre',
                                icon: Icons.lock_outline_rounded,
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Şifreyi göster'
                                      : 'Şifreyi gizle',
                                  color: Colors.white70,
                                  onPressed: _busy
                                      ? null
                                      : () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                ),
                              ),
                              validator: (value) => (value?.length ?? 0) < 6
                                  ? 'Şifre en az 6 karakter olmalı.'
                                  : null,
                            ),
                            if (_register) ...[
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _confirmation,
                                enabled: !_busy,
                                obscureText: _obscureConfirmation,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                style: const TextStyle(color: Colors.white),
                                decoration: _fieldDecoration(
                                  context,
                                  label: 'Şifre (tekrar)',
                                  icon: Icons.lock_reset_rounded,
                                  suffixIcon: IconButton(
                                    tooltip: _obscureConfirmation
                                        ? 'Şifreyi göster'
                                        : 'Şifreyi gizle',
                                    color: Colors.white70,
                                    onPressed: _busy
                                        ? null
                                        : () => setState(
                                            () => _obscureConfirmation =
                                                !_obscureConfirmation,
                                          ),
                                    icon: Icon(
                                      _obscureConfirmation
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                validator: (value) => value != _password.text
                                    ? 'Şifreler aynı değil.'
                                    : null,
                              ),
                            ],
                            const SizedBox(height: 20),
                            if (_error != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x38D32F2F),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xB3FF6E6E),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      color: Color(0xFFFF8A80),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _error!,
                                        style: const TextStyle(
                                          color: Color(0xFFFFCDD2),
                                          fontWeight: FontWeight.w600,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: amber,
                                foregroundColor: const Color(0xFF3A2200),
                                disabledBackgroundColor: const Color(
                                  0x80FFB74D,
                                ),
                                disabledForegroundColor: const Color(
                                  0xFF3A2200,
                                ),
                                minimumSize: const Size(double.infinity, 54),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onPressed: _busy ? null : _submit,
                              child: _busy
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Color(0xFF3A2200),
                                      ),
                                    )
                                  : Text(_register ? 'Kayıt ol' : 'Giriş yap'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFFFD180),
                              ),
                              onPressed: _busy
                                  ? null
                                  : () => _setMode(!_register),
                              child: Text(
                                _register
                                    ? 'Zaten hesabın var mı? Giriş yap'
                                    : 'Hesabın yok mu? Kayıt ol',
                                textAlign: TextAlign.center,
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
