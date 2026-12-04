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

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final AuthController auth = context.read<AuthController>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await auth.register(_name.text, _email.text, _password.text);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.statusCode == 409 ? 'Un compte existe déjà avec cet email.' : e.friendly);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int len = _password.text.length;
    return AuthScaffold(
      title: 'Crée ton compte coach',
      subtitle: 'Programme tes séances, suis le ressenti de chaque joueur. Tes joueurs recevront leur accès de ta part.',
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text('Déjà inscrit ?', style: AppText.body(14, color: AppColors.steel)),
          TextButton(onPressed: () => context.go('/login'), child: const Text('Se connecter')),
        ],
      ),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.name],
                decoration: const InputDecoration(labelText: 'Nom complet', prefixIcon: Icon(Icons.person_outline_rounded)),
                validator: (String? v) => (v ?? '').trim().isEmpty ? 'Saisis ton nom.' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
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
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscure ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
                    icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (String? v) => (v ?? '').length < 8 ? 'Au moins 8 caractères.' : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Icon(len >= 8 ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 16, color: len >= 8 ? AppColors.greenText : AppColors.steel),
                  const SizedBox(width: 8),
                  Text('8 caractères minimum', style: AppText.body(12, color: len >= 8 ? AppColors.greenText : AppColors.steel)),
                ],
              ),
              const SizedBox(height: 22),
              if (_error != null) ...<Widget>[InlineMessage(_error!), const SizedBox(height: 16)],
              LoadingButton(label: 'Créer mon compte', loading: _loading, onPressed: _submit, icon: Icons.arrow_forward_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
