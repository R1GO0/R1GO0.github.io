import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class EmailSignIn extends StatefulWidget {
  const EmailSignIn({super.key});

  @override
  State<EmailSignIn> createState() => _EmailSignInState();
}

class _EmailSignInState extends State<EmailSignIn> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final auth = Supabase.instance.client.auth;
      if (_register) {
        final response = await auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          emailRedirectTo: 'https://r1go0.github.io/liveboard/',
        );
        if (mounted && response.session == null) {
          _register = false;
          _message =
              'Проверьте почту. Подтвердите адрес по ссылке в письме и войдите в приложение.';
        }
      } else {
        await auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on AuthException catch (error) {
      _message = switch (error.code) {
        'invalid_credentials' => 'Проверьте почту и пароль',
        'email_not_confirmed' =>
          'Подтвердите адрес по ссылке в письме и повторите вход',
        'weak_password' => 'Выберите более сложный пароль',
        'over_email_send_rate_limit' ||
        'over_request_rate_limit' => 'Слишком много попыток. Попробуйте позже.',
        _ => 'Не удалось войти. Проверьте данные и повторите попытку.',
      };
    } catch (_) {
      _message =
          'Нет связи с сервером. Проверьте подключение и повторите попытку.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Электронная почта'),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: const [AutofillHints.email],
              validator: (value) => (value ?? '').trim().contains('@')
                  ? null
                  : 'Укажите электронную почту',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _password,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Пароль'),
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: [
                _register ? AutofillHints.newPassword : AutofillHints.password,
              ],
              onFieldSubmitted: (_) => _submit(),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Введите пароль';
                if (_register && value.length < 6) {
                  return 'Нужно хотя бы 6 символов';
                }
                return null;
              },
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Semantics(liveRegion: true, child: Text(_message!)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy
                    ? 'Подождите…'
                    : _register
                    ? 'Создать аккаунт'
                    : 'Войти',
              ),
            ),
            const SizedBox(height: 4),
            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      _form.currentState?.reset();
                      setState(() {
                        _register = !_register;
                        _message = null;
                      });
                    },
              child: Text(
                _register ? 'Уже есть аккаунт' : 'Зарегистрироваться',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
