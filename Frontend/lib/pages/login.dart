import 'package:flutter/material.dart';
import 'package:wargame/api/auth.api.dart';
import 'package:wargame/pages/login/ActivationView.dart';
import 'package:wargame/pages/login/CredentialView.dart';
import '../main.dart';

enum ActionResult {
  success,
  invalidCredentials,
  userAlreadyExists,
  emailAlreadyExists,
  emailNotVerified,
}

class Login {
  Login();

  // ---------------------------------------------------------------------
  // 1. LOGIN
  // ---------------------------------------------------------------------
  Future<void> login(
    String username,
    String password,
    LoginComponentActionsParams params,
  ) async {
    final auth = AuthService();
    final context = navigatorKey.currentContext;
    if (context == null) {
      throw Exception('No navigator mounted, nothing we can do');
    }

    try {
      await auth.login(username, password);
      final status = await auth.getLoginStatus();

      if (status == LoginStatus.loggedIn) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Login successful'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      } else if (status == LoginStatus.loggedInButUnverified) {
        // NOTE: the login form only collects `username`, not `email`, and
        // the backend's ActivateDto/ResendCodeDto need `email`. If your
        // users log in with their email address (i.e. `username` IS the
        // email), this works as-is. If usernames and emails are genuinely
        // different in your app, you'll need another way to know the
        // email here (e.g. have CredentialView also collect/remember the
        // email, or add a backend lookup) — plug that value in below
        // instead of `username`.
        await openActivationView(context, params, username);
        return;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Wrong credentials entered'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wrong credentials entered'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // 2. REGISTER
  // ---------------------------------------------------------------------
  // Matches the backend's RegisterDto: { username, email, password }.
  Future<void> register(
    String username,
    String email,
    String password,
    LoginComponentActionsParams params,
  ) async {
    final auth = AuthService();
    final context = navigatorKey.currentContext;
    if (context == null) {
      throw Exception('No navigator mounted, nothing we can do');
    }

    final status = await auth.register(username, email, password);

    if (status == RegisterStatus.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Registration successful. Please check your email to verify your account.',
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      // Send the user straight to the activation screen so they can enter
      // the code that was just emailed to them.
      await openActivationView(context, params, email);
    } else if (status == RegisterStatus.userAlreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Username already exists.'),
          backgroundColor: Colors.red,
        ),
      );
    } else if (status == RegisterStatus.emailAlreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email already exists.'),
          backgroundColor: Colors.red,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration failed. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // 3. VERIFY (activate account with the code the user received by email)
  // ---------------------------------------------------------------------
  // Returns true on success so ActivationView can pop itself / navigate on.
  Future<bool> verifyEmail(String code, String email) async {
    final auth = AuthService();
    final context = navigatorKey.currentContext;
    if (context == null) {
      throw Exception('No navigator mounted, nothing we can do');
    }

    try {
      await auth.verifyEmail(code, email);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account verified successfully. You can now log in.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      return true;
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
      return false;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification failed. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
  }

  // ---------------------------------------------------------------------
  // 4. RESEND VERIFICATION CODE
  // ---------------------------------------------------------------------
  Future<void> resendVerificationEmail(String email) async {
    final auth = AuthService();
    final context = navigatorKey.currentContext;
    if (context == null) {
      throw Exception('No navigator mounted, nothing we can do');
    }

    try {
      await auth.resendVerificationEmail(email);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A new verification code has been sent to your email.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not resend the verification code. Please try again.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------
  // ENTRY POINT
  // ---------------------------------------------------------------------
  Future<void> startLoginProcess() async {
    await ApiClient().init();
    final auth = AuthService();
    final loggedIn = await auth.getLoginStatus();
    final context = navigatorKey.currentContext;
    if (context == null) {
      throw Exception('No navigator mounted, nothing we can do');
    }

    if (loggedIn != LoginStatus.loggedIn) {
      late final LoginComponentActionsParams params;
      params = LoginComponentActionsParams(
        callLogin: (username, password) => login(username, password, params),
        callRegister: (username, email, password) =>
            register(username, email, password, params),
        callVerifyEmail: (code, email) => verifyEmail(code, email),
        callResendVerificationEmail: (email) => resendVerificationEmail(email),
      );
      await openCredentialView(context, params);
    }
  }
}

/// Call this from anywhere with a [BuildContext] (a menu button, a
/// "resume game" tile, after login, etc.) to launch the credential form as
/// a new route. Returns false if the user backed out without logging in.
Future<bool> openCredentialView(
  BuildContext context,
  LoginComponentActionsParams params,
) async {
  final result = await Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => CredentialView(params: params)));
  return result ?? false;
}

/// Opens the "enter your activation code" screen, pre-loaded with the
/// email the code was sent to (so ActivationView can call verify/resend
/// without asking the user to retype it).
Future<bool> openActivationView(
  BuildContext context,
  LoginComponentActionsParams params,
  String email,
) async {
  final result = await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ActivationView(params: params, email: email),
    ),
  );
  return result ?? false;
}
