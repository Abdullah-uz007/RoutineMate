import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'data/datasources/firebase_auth_datasource.dart';
import 'data/datasources/jsonplaceholder_datasource.dart';
import 'data/repositories/api_practice_repository_impl.dart';
import 'data/repositories/firebase_auth_repository_impl.dart';
import 'domain/repositories/api_practice_repository.dart';
import 'domain/repositories/auth_repository.dart';
import 'firebase_options.dart';
import 'presentation/screens/routine_mate_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseReady = false;
  String? firebaseError;
  AuthRepository? authRepository;

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseReady = true;
    authRepository = FirebaseAuthRepositoryImpl(
      dataSource: FirebaseAuthDataSource(),
    );
  } catch (e) {
    firebaseError = e.toString();
  }

  final apiRepository = ApiPracticeRepositoryImpl(
    dataSource: JsonPlaceholderDataSource(),
  );

  runApp(
    RoutineMateRoot(
      apiRepository: apiRepository,
      firebaseReady: firebaseReady,
      authRepository: authRepository,
      firebaseError: firebaseError,
    ),
  );
}

class RoutineMateRoot extends StatefulWidget {
  const RoutineMateRoot({
    super.key,
    this.apiRepository,
    this.firebaseReady = false,
    this.authRepository,
    this.firebaseError,
  });

  final ApiPracticeRepository? apiRepository;
  final bool firebaseReady;
  final AuthRepository? authRepository;
  final String? firebaseError;

  @override
  State<RoutineMateRoot> createState() => _RoutineMateRootState();
}

class _RoutineMateRootState extends State<RoutineMateRoot>
    with WidgetsBindingObserver {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreTheme();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Keep the toggle icon right when the phone switches light/dark itself.
  @override
  void didChangePlatformBrightness() {
    if (_themeMode == ThemeMode.system) setState(() {});
  }

  Future<void> _restoreTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('routinemate_theme');
    if (!mounted || saved == null) return;
    setState(() {
      _themeMode = saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
    });
  }

  /// True when the app is actually showing dark colours, including when it
  /// follows a phone that is set to dark mode.
  bool get _isDark {
    if (_themeMode == ThemeMode.system) {
      return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
          Brightness.dark;
    }
    return _themeMode == ThemeMode.dark;
  }

  Future<void> _toggleTheme() async {
    final next = _isDark ? ThemeMode.light : ThemeMode.dark;
    setState(() => _themeMode = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'routinemate_theme',
      next == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RoutineMate',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: RoutineMateApp(
        apiRepository: widget.apiRepository,
        authRepository: widget.authRepository,
        isDarkMode: _isDark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
