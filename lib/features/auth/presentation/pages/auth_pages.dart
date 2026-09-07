import 'package:ecommerce_app/core/widgets/feedback.dart';
import 'package:ecommerce_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:ecommerce_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state.message != null && state.status != AuthStatus.authenticated) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message!)),
              );
            }
          },
          builder: (context, state) {
            final loading = state.status == AuthStatus.loading;
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 32),
                Text(l10n.appName, style: Theme.of(context).textTheme.headlineLarge),
                Text(l10n.tagline),
                const SizedBox(height: 32),
                Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(labelText: l10n.email),
                        validator: (value) {
                          if (value == null || value.isEmpty) return l10n.requiredField;
                          if (!value.contains('@')) return l10n.invalidEmail;
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: InputDecoration(labelText: l10n.password),
                        validator: (value) {
                          if (value == null || value.length < 6) {
                            return l10n.passwordTooShort;
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password'),
                    child: Text(l10n.forgotPassword),
                  ),
                ),
                AppButton(
                  label: l10n.login,
                  onPressed: loading
                      ? null
                      : () {
                          if (!_formKey.currentState!.validate()) return;
                          context.read<AuthBloc>().add(
                            AuthSignInRequested(
                              email: _email.text,
                              password: _password.text,
                            ),
                          );
                        },
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: l10n.continueWithGoogle,
                  icon: Icons.g_mobiledata,
                  outlined: true,
                  onPressed: loading
                      ? null
                      : () => context.read<AuthBloc>().add(const AuthGoogleRequested()),
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => context.push('/register'),
                  child: Text('${l10n.noAccount} ${l10n.register}'),
                ),
                if (loading) const LinearProgressIndicator(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.register)),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.message != null && state.status != AuthStatus.authenticated) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message!)),
            );
          }
        },
        builder: (context, state) {
          final loading = state.status == AuthStatus.loading;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _name,
                      decoration: InputDecoration(labelText: l10n.fullName),
                      validator: (value) =>
                          value == null || value.isEmpty ? l10n.requiredField : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _email,
                      decoration: InputDecoration(labelText: l10n.email),
                      validator: (value) {
                        if (value == null || !value.contains('@')) {
                          return l10n.invalidEmail;
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: InputDecoration(labelText: l10n.password),
                      validator: (value) =>
                          value == null || value.length < 6 ? l10n.passwordTooShort : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirm,
                      obscureText: true,
                      decoration: InputDecoration(labelText: l10n.confirmPassword),
                      validator: (value) =>
                          value != _password.text ? l10n.passwordsDoNotMatch : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: l10n.register,
                onPressed: loading
                    ? null
                    : () {
                        if (!_formKey.currentState!.validate()) return;
                        context.read<AuthBloc>().add(
                          AuthSignUpRequested(
                            email: _email.text,
                            password: _password.text,
                            displayName: _name.text,
                          ),
                        );
                      },
              ),
            ],
          );
        },
      ),
    );
  }
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPassword)),
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state.message == 'reset_sent') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.resetEmailSent)),
            );
            context.pop();
          } else if (state.message != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message!)),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              TextFormField(
                controller: _email,
                decoration: InputDecoration(labelText: l10n.email),
              ),
              const SizedBox(height: 16),
              AppButton(
                label: l10n.sendResetLink,
                onPressed: () {
                  context.read<AuthBloc>().add(
                    AuthPasswordResetRequested(_email.text),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
