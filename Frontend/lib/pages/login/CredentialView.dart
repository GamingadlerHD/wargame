import 'package:flutter/material.dart';

class LoginComponentActionsParams {
  final Function(String username, String password) callLogin;
  final Function(String email, String password, String username) callRegister;
  final Function(String code, String email, String username, String password)
  callVerifyEmail;
  final Function(String email) callResendVerificationEmail;

  LoginComponentActionsParams({
    required this.callLogin,
    required this.callRegister,
    required this.callVerifyEmail,
    required this.callResendVerificationEmail,
  });
}

class CredentialView extends StatefulWidget {
  final LoginComponentActionsParams params;
  const CredentialView({super.key, required this.params});

  @override
  State<CredentialView> createState() => _CredentialViewState();
}

class _CredentialViewState extends State<CredentialView> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isLoginMode = true; // Toggle between login and register

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    final username = _usernameController.text;
    final password = _passwordController.text;
    widget.params.callLogin(username, password);
  }

  void _handleRegister() {
    final email = _emailController.text;
    final password = _passwordController.text;
    final username = _usernameController.text;
    widget.params.callRegister(username, email, password);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: Column(
            children: <Widget>[
              const Spacer(),
              SegmentedButton<bool>(
                segments: const <ButtonSegment<bool>>[
                  ButtonSegment<bool>(value: true, label: Text('Login')),
                  ButtonSegment<bool>(value: false, label: Text('Register')),
                ],
                selected: <bool>{_isLoginMode},
                onSelectionChanged: (Set<bool> newSelection) {
                  setState(() {
                    _isLoginMode = newSelection.first;
                  });
                },
              ),
              const Spacer(),
              Text(_isLoginMode ? 'Login' : 'Register'),
              TextField(
                key: const Key('usernameField'),
                controller: _usernameController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Username',
                ),
              ),
              if (!_isLoginMode)
                TextField(
                  key: const Key('emailField'),
                  controller: _emailController,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    labelText: 'Email',
                  ),
                ),
              TextField(
                key: const Key('passwordField'),
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Password',
                ),
              ),
              OutlinedButton(
                onPressed: _isLoginMode ? _handleLogin : _handleRegister,
                child: Text(_isLoginMode ? 'Login' : 'Register'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
