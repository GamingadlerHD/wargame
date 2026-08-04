import 'package:flutter/material.dart';
import './CredentialView.dart';

class ActivationView extends StatefulWidget {
  final LoginComponentActionsParams params;
  final String email;
  final String username;
  final String password;
  const ActivationView({
    super.key,
    required this.params,
    required this.email,
    required this.username,
    required this.password,
  });

  @override
  State<ActivationView> createState() => _ActivationViewState();
}

class _ActivationViewState extends State<ActivationView> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _handleResendVerificationEmail() {
    final code = _codeController.text;
    widget.params.callResendVerificationEmail(widget.email);
  }

  void _handleVerifyEmail() {
    final code = _codeController.text;
    widget.params.callVerifyEmail(
      code,
      widget.email,
      widget.username,
      widget.password,
    );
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
              Text("Email verification required for ${widget.email}"),
              TextField(
                controller: _codeController,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Code',
                ),
              ),
              OutlinedButton(
                onPressed: _handleVerifyEmail,
                child: const Text('Verify Email'),
              ),
              OutlinedButton(
                onPressed: _handleResendVerificationEmail,
                child: const Text('Resend Verification Email'),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
