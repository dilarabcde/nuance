import 'package:material_ui/material_ui.dart';

import '../../core/models/user.dart';
import 'auth_repository.dart';
import 'login_screen.dart';
import 'register_screen.dart';

typedef AuthenticatedCallback = Future<void> Function(User user);

class AuthFlow extends StatefulWidget {
  const AuthFlow({
    super.key,
    required this.authRepository,
    required this.onAuthenticated,
  });

  final AuthRepository authRepository;
  final AuthenticatedCallback onAuthenticated;

  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  bool _showRegister = false;

  Future<User> _login(String email, String password) async {
    final user = await widget.authRepository.login(
      email: email,
      password: password,
    );
    await widget.onAuthenticated(user);
    return user;
  }

  Future<User> _register(String name, String email, String password) async {
    final user = await widget.authRepository.register(
      name: name,
      email: email,
      password: password,
    );
    await widget.onAuthenticated(user);
    return user;
  }

  @override
  Widget build(BuildContext context) {
    if (_showRegister) {
      return RegisterScreen(
        onRegister: _register,
        onShowLogin: () {
          setState(() {
            _showRegister = false;
          });
        },
      );
    }

    return LoginScreen(
      onLogin: _login,
      onShowRegister: () {
        setState(() {
          _showRegister = true;
        });
      },
    );
  }
}
