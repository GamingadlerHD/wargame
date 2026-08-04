import 'package:flutter/material.dart';
import 'package:wargame/api/auth.api.dart';
import 'package:wargame/pages/login/ActivationView.dart';
import 'package:wargame/pages/login/CredentialView.dart';
import 'package:wargame/pages/main_menu.dart';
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
        // Login succeeded: move on to the real app content, clearing the
        // login/registration screens (and the auth-gate HomeScreen) off
        // the back stack so the user can't navigate back into them.
        _openMenu(context);
      } else if (status == LoginStatus.loggedInButUnverified) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Your account is not verified, please use the Registration view to resend the code.',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 10),
          ),
        );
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
      await openActivationView(context, params, email, username, password);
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
  Future<void> verifyEmail(
    String code,
    String email,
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
      await auth.verifyEmail(code, email);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account verified successfully. You can now log in.'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      await login(username, password, params);
      return;
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
      return;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verification failed. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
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
  // Called once from main.dart's HomeScreen. If the user already has a
  // valid session we skip the credential form entirely and go straight to
  // the menu. Otherwise we show the credential view; login() will take
  // care of opening the menu once the user successfully authenticates.
  Future<void> startLoginProcess() async {
    await ApiClient().init();
    final auth = AuthService();
    final loggedIn = await auth.getLoginStatus();
    final context = navigatorKey.currentContext;
    if (context == null) {
      throw Exception('No navigator mounted, nothing we can do');
    }

    if (loggedIn == LoginStatus.loggedIn) {
      _openMenu(context);
      return;
    }

    late final LoginComponentActionsParams params;
    params = LoginComponentActionsParams(
      callLogin: (username, password) => login(username, password, params),
      callRegister: (username, email, password) =>
          register(username, email, password, params),
      callVerifyEmail: (code, email, username, password) =>
          verifyEmail(code, email, username, password, params),
      callResendVerificationEmail: (email) => resendVerificationEmail(email),
    );
    await openCredentialView(context, params);
  }

  /// Opens the app's real content (currently [MenuPage]) and clears the
  /// auth-gate HomeScreen plus any login/registration screens from the
  /// back stack, so the user can't navigate back to them with the back
  /// button.
  void _openMenu(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MenuPage()),
      (route) => false,
    );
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
  String username,
  String password,
) async {
  final result = await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ActivationView(
        params: params,
        email: email,
        username: username,
        password: password,
      ),
    ),
  );
  return result ?? false;
}
