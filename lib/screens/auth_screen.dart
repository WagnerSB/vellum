import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/paper.dart';
import '../theme/tokens.dart';

enum _Mode { entrar, criar }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _auth = AuthService();
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  _Mode _mode = _Mode.entrar;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _switchMode(_Mode mode) {
    setState(() {
      _mode = mode;
      _error = null;
      _confirm.clear();
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_mode == _Mode.entrar) {
        await _auth.signIn(email: _email.text, password: _password.text);
      } else {
        await _auth.register(email: _email.text, password: _password.text);
      }
    } catch (error) {
      if (mounted) setState(() => _error = authErrorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _auth.signInWithGoogle();
    } catch (error) {
      if (mounted) setState(() => _error = authErrorText(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Paper(
        padding: EdgeInsets.zero,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(VellumSpace.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: _buildForm(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    final isLogin = _mode == _Mode.entrar;

    return AutofillGroup(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isLogin ? 'Entrar' : 'Criar conta',
              style: VellumType.title.copyWith(fontSize: 26),
            ),
            const SizedBox(height: VellumSpace.md),
            const Rule(),
            const SizedBox(height: VellumSpace.xl),
            VellumField(
              label: 'e-mail',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              enabled: !_busy,
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Informe seu e-mail.';
                if (!text.contains('@') || !text.contains('.')) {
                  return 'Esse e-mail não parece válido.';
                }
                return null;
              },
            ),
            const SizedBox(height: VellumSpace.lg),
            VellumField(
              label: 'senha',
              controller: _password,
              obscure: true,
              textInputAction: isLogin
                  ? TextInputAction.done
                  : TextInputAction.next,
              autofillHints: isLogin
                  ? const [AutofillHints.password]
                  : const [AutofillHints.newPassword],
              enabled: !_busy,
              onFieldSubmitted: isLogin ? (_) => _submit() : null,
              validator: (value) {
                final text = value ?? '';
                if (text.isEmpty) return 'Informe sua senha.';
                if (!isLogin && text.length < 6) {
                  return 'A senha precisa de pelo menos 6 caracteres.';
                }
                return null;
              },
            ),
            if (!isLogin) ...[
              const SizedBox(height: VellumSpace.lg),
              VellumField(
                label: 'confirmar senha',
                controller: _confirm,
                obscure: true,
                textInputAction: TextInputAction.done,
                enabled: !_busy,
                onFieldSubmitted: (_) => _submit(),
                validator: (value) {
                  if (value != _password.text) {
                    return 'As senhas não coincidem.';
                  }
                  return null;
                },
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: VellumSpace.lg),
              _ErrorNote(_error!),
            ],
            const SizedBox(height: VellumSpace.xl),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.6,
                        color: VellumColors.page,
                      ),
                    )
                  : Text(isLogin ? 'Entrar' : 'Criar conta'),
            ),
            const SizedBox(height: VellumSpace.md),
            Center(
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => _switchMode(isLogin ? _Mode.criar : _Mode.entrar),
                child: Text(
                  isLogin
                      ? 'Ainda não tem um tomo? Criar conta'
                      : 'Já tem conta? Entrar',
                  style: const TextStyle(
                    decoration: TextDecoration.underline,
                    decorationThickness: 0.8,
                    decorationColor: VellumColors.sepia,
                  ),
                ),
              ),
            ),
            const SizedBox(height: VellumSpace.xl),
            const _OrRule(),
            const SizedBox(height: VellumSpace.xl),
            OutlinedButton(
              onPressed: _busy ? null : _google,
              child: const Text('Entrar com Google'),
            ),
          ],
        ),
      ),
    );
  }
}

// Filete com ou no meio
class _OrRule extends StatelessWidget {
  const _OrRule();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Rule()),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: VellumSpace.md),
          child: Text('ou', style: VellumType.marginal),
        ),
        const Expanded(child: Rule()),
      ],
    );
  }
}

// Aviso de erro
class _ErrorNote extends StatelessWidget {
  const _ErrorNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VellumSpace.md,
        vertical: VellumSpace.sm,
      ),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: VellumColors.vermillion, width: 2),
        ),
      ),
      child: Text(
        message,
        style: VellumType.small.copyWith(color: VellumColors.vermillion),
      ),
    );
  }
}
