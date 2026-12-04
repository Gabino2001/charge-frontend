import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../state/auth_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/inline_message.dart';
import 'auth_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  bool _loading = false;
  bool _obscure = true;
  bool _slow = false;
  String? _error;
  Timer? _slowTimer;

  @override
  void dispose() {
    _slowTimer?.cancel();
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final AuthController auth = context.read<AuthController>();
    setState(() {
      _loading = true;
      _error = null;
      _slow = false;
    });
    // Le serveur gratuit peut mettre quelques secondes à se réveiller : on rassure l'utilisateur.
    _slowTimer = Timer(const Duration(seconds: 6), () {
      if (mounted && _loading) setState(() => _slow = true);
    });
    try {
      await auth.login(_email.text, _password.text);
      // Le routeur redirige automatiquement vers l'espace du préparateur ou du joueur.
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.statusCode == 401 ? 'Email ou mot de passe incorrect.' : e.friendly);
    } finally {
      _slowTimer?.cancel();
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool expired = context.read<AuthController>().sessionExpired;
    return AuthScaffold(
      title: 'Content de te revoir',
      subtitle: 'Connecte-toi pour retrouver ta séance ou ton effectif.',
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text('Pas encore de compte ?', style: AppText.body(14, color: AppColors.steel)),
          TextButton(onPressed: () => context.go('/register'), child: const Text('Créer un compte coach')),
        ],
      ),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (expired && _error == null) ...<Widget>[
                const InlineMessage('Ta session a expiré. Reconnecte-toi pour continuer.', kind: InlineKind.info),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email, AutofillHints.username],
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
                onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                validator: (String? v) {
                  final String t = (v ?? '').trim();
                  if (t.isEmpty) return 'Saisis ton email.';
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)) return 'Cet email ne semble pas valide.';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                focusNode: _passwordFocus,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                onFieldSubmitted: (_) => _submit(),
                validator: (String? v) => (v ?? '').isEmpty ? 'Saisis ton mot de passe.' : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => context.push('/forgot'), child: const Text('Mot de passe oublié ?')),
              ),
              if (_error != null) ...<Widget>[InlineMessage(_error!), const SizedBox(height: 16)],
              LoadingButton(label: 'Se connecter', loading: _loading, onPressed: _submit, icon: Icons.login_rounded),
              if (_slow) ...<Widget>[
                const SizedBox(height: 14),
                const InlineMessage('Le serveur se réveille, ça peut prendre jusqu’à une minute la première fois…', kind: InlineKind.info),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
