import 'package:flutter/material.dart';

import '../../domain/repositories/api_practice_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import 'api_practice_screen.dart';
import 'auth_practice_screen.dart';

class Lab11HomeScreen extends StatefulWidget {
  const Lab11HomeScreen({
    super.key,
    required this.apiRepository,
    required this.firebaseReady,
    this.authRepository,
    this.firebaseError,
  });

  final ApiPracticeRepository apiRepository;
  final bool firebaseReady;
  final AuthRepository? authRepository;
  final String? firebaseError;

  @override
  State<Lab11HomeScreen> createState() => _Lab11HomeScreenState();
}

class _Lab11HomeScreenState extends State<Lab11HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      ApiPracticeScreen(repository: widget.apiRepository),
      AuthPracticeScreen(
        firebaseReady: widget.firebaseReady,
        authRepository: widget.authRepository,
        firebaseError: widget.firebaseError,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedIndex == 0
              ? 'Lab 11: GET & POST Practice'
              : 'Lab 11: Firebase Sign-In',
        ),
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.http), label: 'API Practice'),
          NavigationDestination(
            icon: Icon(Icons.lock_outline),
            label: 'Firebase Auth',
          ),
        ],
      ),
    );
  }
}
