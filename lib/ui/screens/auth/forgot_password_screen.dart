import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../data/repositories/charge_api.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';
import 'auth_scaffold.dart';

/// Réinitialisation du mot de passe en deux étapes : demande par email, puis saisie du code reçu.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialToken});

  /// Jeton fourni par le lien de l'email : ouvre directement l'étape « nouveau mot de passe ».
  final String? initialToken;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _emailForm = GlobalKey<FormState>();
  final GlobalKey<FormState> _resetForm = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _token = TextEditingController();
  final TextEditingController _password = TextEditingController();

  late bool _codeStep = (widget.initialToken ?? '').isNotEmpty;
  bool _loading = false;
  String? _error;
  String? _info;

  @override
  void initState() {
    super.initState();
    _token.text = widget.initialToken ?? '';
  }

  @override
  void dispose() {
    _email.dispose();
    _token.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _sendEmail() async {
    if (!(_emailForm.currentState?.validate() ?? false)) return;
    final ChargeApi api = context.read<ChargeApi>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final String msg = await api.forgotPassword(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _info = msg;
        _codeStep = true;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.friendly);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reset() async {
    if (!(_resetForm.currentState?.validate() ?? false)) return;
    final ChargeApi api = context.read<ChargeApi>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final String msg = await api.resetPassword(_token.text.trim(), _password.text);
      if (!mounted) return;
      setState(() => _info = msg);
      await Future<void>.delayed(const Duration(milliseconds: 1400));
      if (mounted) context.go('/login');
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.friendly);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Mot de passe oublié',
      subtitle: _codeStep
          ? 'Colle le code reçu par email et choisis un nouveau mot de passe.'
          : 'Indique ton email : si un compte existe, tu recevras un lien de réinitialisation.',
      child: _codeStep ? _buildReset() : _buildEmail(),
    );
  }

  Widget _buildEmail() {
    return Form(
      key: _emailForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _sendEmail(),
            decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
            validator: (String? v) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch((v ?? '').trim()) ? null : 'Saisis un email valide.',
          ),
          const SizedBox(height: 20),
          if (_error != null) ...<Widget>[InlineMessage(_error!), const SizedBox(height: 16)],
          LoadingButton(label: 'Envoyer le lien', loading: _loading, onPressed: _sendEmail, icon: Icons.send_rounded),
          const SizedBox(height: 8),
          TextButton(onPressed: () => setState(() => _codeStep = true), child: const Text('J’ai déjà un code')),
        ],
      ),
    );
  }

  Widget _buildReset() {
    return Form(
      key: _resetForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (_info != null) ...<Widget>[InlineMessage(_info!, kind: InlineKind.success), const SizedBox(height: 16)],
          TextFormField(
            controller: _token,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Code de réinitialisation', prefixIcon: Icon(Icons.vpn_key_outlined)),
            validator: (String? v) => (v ?? '').trim().isEmpty ? 'Colle le code reçu par email.' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _password,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _reset(),
            decoration: const InputDecoration(labelText: 'Nouveau mot de passe', prefixIcon: Icon(Icons.lock_outline_rounded)),
            validator: (String? v) => (v ?? '').length < 8 ? 'Au moins 8 caractères.' : null,
          ),
          const SizedBox(height: 20),
          if (_error != null) ...<Widget>[InlineMessage(_error!), const SizedBox(height: 16)],
          LoadingButton(label: 'Changer le mot de passe', loading: _loading, onPressed: _reset, icon: Icons.check_rounded),
          const SizedBox(height: 8),
          TextButton(onPressed: () => setState(() => _codeStep = false), child: const Text('Renvoyer un email')),
        ],
      ),
    );
  }
}
