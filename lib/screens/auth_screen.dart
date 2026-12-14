import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../models/domain.dart';
import '../services/failures.dart';
import '../services/marketplace.dart';
import '../widgets/common.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({required this.service, this.incomplete, super.key});
  final Marketplace service;
  final User? incomplete;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  Role _role = Role.tourist;
  bool _register = false;
  bool _busy = false;
  bool _hidden = true;
  String? _error;

  bool get _needsProfile => widget.incomplete != null;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = widget.incomplete;
      if (user != null) {
        await widget.service.finishProfile(user, _name.text.trim(), _role);
      } else if (_register) {
        await widget.service.register(
          _name.text.trim(),
          _email.text.trim(),
          _password.text,
          _role,
        );
      } else {
        await widget.service.signIn(_email.text.trim(), _password.text);
      }
    } catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final creating = _register || _needsProfile;
    return Scaffold(
      appBar: AppBar(
        title: const Brand(),
        actions: [
          if (_needsProfile)
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      try {
                        await widget.service.signOut();
                      } catch (error) {
                        if (context.mounted) {
                          notifyUser(context, errorMessage(error));
                        }
                      }
                    },
              child: const Text('Odjava'),
            ),
        ],
      ),
      body: PageBody(
        children: [
          const ListingHero(
            title: 'Doživi Slovenijo\nz domačini',
            subtitle: 'Poišči lokalno turo ali vodi svojo.',
            icon: Icons.landscape_outlined,
          ),
          space(20),
          Panel(
            padding: 20,
            child: AutofillGroup(
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PageHeading(
                      _needsProfile
                          ? 'Dokončaj profil'
                          : creating
                          ? 'Ustvari račun'
                          : 'Prijava',
                      subtitle: _needsProfile ? widget.incomplete?.email : null,
                    ),
                    if (creating) ...[
                      TextFormField(
                        controller: _name,
                        enabled: !_busy,
                        autofillHints: const [AutofillHints.name],
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Ime in priimek',
                        ),
                        validator: (value) {
                          final length = value?.trim().length ?? 0;
                          return length < 2 || length > 80
                              ? 'Vnesite ime in priimek (2–80 znakov).'
                              : null;
                        },
                      ),
                      space(),
                    ],
                    if (!_needsProfile) ...[
                      TextFormField(
                        controller: _email,
                        enabled: !_busy,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(labelText: 'E-pošta'),
                        validator: (value) =>
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(value?.trim() ?? '')
                            ? null
                            : 'Vnesite veljaven e-poštni naslov.',
                      ),
                      space(),
                      TextFormField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: _hidden,
                        autofillHints: [
                          creating
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        textInputAction: creating
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: creating ? null : (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Geslo',
                          suffixIcon: IconButton(
                            tooltip: _hidden ? 'Pokaži geslo' : 'Skrij geslo',
                            onPressed: () => setState(() => _hidden = !_hidden),
                            icon: Icon(
                              _hidden
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) => (value?.length ?? 0) < 6
                            ? 'Geslo mora imeti najmanj 6 znakov.'
                            : null,
                      ),
                      space(),
                      if (creating) ...[
                        TextFormField(
                          controller: _confirmation,
                          enabled: !_busy,
                          obscureText: _hidden,
                          decoration: const InputDecoration(
                            labelText: 'Potrdite geslo',
                          ),
                          validator: (value) => value == _password.text
                              ? null
                              : 'Gesli se ne ujemata.',
                        ),
                        space(),
                      ],
                    ],
                    if (creating) ...[
                      Text(
                        'Vloga',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      space(6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final role in Role.values)
                            ChoiceChip(
                              label: Text(role.label),
                              selected: _role == role,
                              onSelected: _busy
                                  ? null
                                  : (_) => setState(() => _role = role),
                            ),
                        ],
                      ),
                      space(),
                    ],
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      space(),
                    ],
                    ActionButton(
                      busy: _busy,
                      onPressed: _submit,
                      icon: Icons.arrow_forward,
                      label: _needsProfile
                          ? 'Shrani profil'
                          : creating
                          ? 'Ustvari račun'
                          : 'Prijava',
                    ),
                    if (!_needsProfile)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _register = !_register;
                                _error = null;
                                _confirmation.clear();
                                _form.currentState?.reset();
                              }),
                        child: Text(
                          creating
                              ? 'Že imaš račun? Prijavi se'
                              : 'Nov račun? Registriraj se',
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
