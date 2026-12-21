import 'package:flutter/material.dart';

import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../widgets/status_banner.dart';

class AuthPracticeScreen extends StatefulWidget {
  const AuthPracticeScreen({
    super.key,
    required this.firebaseReady,
    this.authRepository,
    this.firebaseError,
  });

  final bool firebaseReady;
  final AuthRepository? authRepository;
  final String? firebaseError;

  @override
  State<AuthPracticeScreen> createState() => _AuthPracticeScreenState();
}

class _AuthPracticeScreenState extends State<AuthPracticeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSigningIn = false;
  String? _statusMessage;
  bool _isError = false;
  AuthUser? _signedInUser;

  @override
  void initState() {
    super.initState();
    if (widget.firebaseReady && widget.authRepository != null) {
      _signedInUser = widget.authRepository!.currentUser;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final repository = widget.authRepository;
    if (repository == null) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSigningIn = true;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final user = await repository.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;
      setState(() {
        _signedInUser = user;
        _statusMessage = 'Signed in successfully.';
        _isError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSigningIn = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
    final repository = widget.authRepository;
    if (repository == null) return;

    await repository.signOut();
    if (!mounted) return;
    setState(() {
      _signedInUser = null;
      _statusMessage = 'Signed out.';
      _isError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.firebaseReady || widget.authRepository == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Firebase Not Initialized',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Run flutterfire configure for this platform and enable Email/Password in Firebase Console.',
                ),
                if (widget.firebaseError != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner(message: widget.firebaseError!, isError: true),
                ],
              ],
            ),
          ),
        ),
      );
    }

    if (_signedInUser != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_user, size: 48, color: Colors.teal),
                  const SizedBox(height: 12),
                  Text(
                    'Signed In',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(_signedInUser!.email),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _signOut,
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Part B: Simple Email/Password Sign-In',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Use a test account created in Firebase Console (routinemate-dev).',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your email.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _isSigningIn ? null : _signIn,
                  child: _isSigningIn
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Sign In'),
                ),
                if (_statusMessage != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner(message: _statusMessage!, isError: _isError),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
