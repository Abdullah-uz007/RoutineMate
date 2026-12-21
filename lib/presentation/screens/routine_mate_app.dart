import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/repositories/api_practice_repository.dart';
import '../../domain/repositories/auth_repository.dart';
import '../widgets/routine_widgets.dart';

class RoutineData {
  RoutineData({
    String? id,
    required this.title,
    required this.time,
    required this.repeatDays,
    required this.category,
    this.done = false,
    this.endTime,
    this.deadline,
    this.durationMinutes = 30,
    this.emoji = '🌿',
  }) : id = id ?? _newId();

  /// Stable identifier, so completion ticks survive renames and duplicates.
  final String id;
  String title;
  String time;
  List<String> repeatDays;
  String category;
  bool done;
  String? endTime;
  DateTime? deadline;
  int durationMinutes;
  String emoji;

  static const weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Whether this routine is scheduled on [date]'s weekday.
  bool occursOn(DateTime date) =>
      repeatDays.contains(weekdayNames[date.weekday - 1]);

  /// Start time as minutes after midnight, parsed from e.g. "06:11 PM".
  int get minutesOfDay => parseMinutes(time) ?? 24 * 60;

  /// Parses "6:11 PM", "06:11 PM" or "18:11" into minutes after midnight.
  static int? parseMinutes(String text) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*([AaPp][Mm])?$')
        .firstMatch(text.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)?.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return hour * 60 + minute;
  }

  static int _idCounter = 0;
  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'time': time,
    'repeatDays': repeatDays,
    'category': category,
    'endTime': endTime,
    'deadline': deadline?.toIso8601String(),
    'durationMinutes': durationMinutes,
    'emoji': emoji,
  };

  factory RoutineData.fromJson(Map<String, dynamic> json) => RoutineData(
    id: json['id'] as String?,
    title: json['title'] as String? ?? 'Untitled routine',
    time: json['time'] as String? ?? '07:00 PM',
    repeatDays: List<String>.from(json['repeatDays'] as List? ?? const []),
    category: json['category'] as String? ?? 'Personal',
    endTime: json['endTime'] as String?,
    deadline: json['deadline'] == null
        ? null
        : DateTime.tryParse(json['deadline'] as String),
    durationMinutes: json['durationMinutes'] as int? ?? 30,
    emoji: json['emoji'] as String? ?? '🌿',
  );
}

/// Local storage keys used by RoutineMate.
abstract final class _StorageKeys {
  static const routines = 'routinemate_routines';
  static const progressDate = 'sky_garden_date';
  static const completedIds = 'sky_garden_completed_ids';
  static const history = 'routinemate_daily_history';
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Routines scheduled on [date], earliest start time first.
List<RoutineData> _routinesOn(List<RoutineData> routines, DateTime date) =>
    routines.where((routine) => routine.occursOn(date)).toList()
      ..sort((a, b) => a.minutesOfDay.compareTo(b.minutesOfDay));

String _dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class RoutineMateApp extends StatefulWidget {
  const RoutineMateApp({
    super.key,
    this.apiRepository,
    this.authRepository,
    this.isDarkMode = false,
    this.onToggleTheme,
  });

  final ApiPracticeRepository? apiRepository;
  final AuthRepository? authRepository;
  final bool isDarkMode;
  final Future<void> Function()? onToggleTheme;

  @override
  State<RoutineMateApp> createState() => _RoutineMateAppState();
}

class _RoutineMateAppState extends State<RoutineMateApp>
    with WidgetsBindingObserver {
  bool _signedIn = false;
  int _tab = 0;
  final List<RoutineData> _routines = [];
  bool _isLoadingRoutines = false;
  String? _routineError;
  DateTime _selectedDate = DateTime.now();
  Map<String, int> _history = {};
  String _currentDay = _dateKey(DateTime.now());
  Timer? _midnightTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _signedIn = widget.authRepository?.currentUser != null;
    if (_signedIn) {
      _loadRoutines();
    }
    _restoreDailyProgress();
    _scheduleMidnightReset();
  }

  @override
  void dispose() {
    _midnightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Phones pause timers in the background, so also check when the app returns.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _rollOverIfNewDay();
  }

  void _scheduleMidnightReset() {
    _midnightTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      _rollOverIfNewDay,
    );
  }

  /// Starts a fresh day: every routine is unticked and the garden regrows.
  Future<void> _rollOverIfNewDay() async {
    final today = _dateKey(DateTime.now());
    if (today != _currentDay && mounted) {
      setState(() {
        _currentDay = today;
        _selectedDate = DateTime.now();
        for (final routine in _routines) {
          routine.done = false;
        }
      });
      await _restoreDailyProgress();
    }
    _scheduleMidnightReset();
  }

  Future<void> _restoreDailyProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final dateKey = _dateKey(DateTime.now());
    final history = _decodeHistory(prefs.getString(_StorageKeys.history));
    if (mounted) setState(() => _history = history);

    final savedDate = prefs.getString(_StorageKeys.progressDate);
    if (savedDate != dateKey) {
      // New day: every routine starts unticked again.
      await prefs.setString(_StorageKeys.progressDate, dateKey);
      await prefs.remove(_StorageKeys.completedIds);
      return;
    }
    final completed = prefs.getStringList(_StorageKeys.completedIds) ?? [];
    if (!mounted) return;
    setState(() {
      for (final routine in _routines) {
        routine.done = completed.contains(routine.id);
      }
    });
  }

  Future<void> _saveDailyProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final dateKey = _dateKey(DateTime.now());
    await prefs.setString(_StorageKeys.progressDate, dateKey);
    await prefs.setStringList(
      _StorageKeys.completedIds,
      _routines
          .where((routine) => routine.done)
          .map((routine) => routine.id)
          .toList(),
    );

    // Record today's completion % so the weekly chart shows real history.
    final todays = _routinesOn(_routines, DateTime.now());
    final done = todays.where((routine) => routine.done).length;
    final percent = todays.isEmpty ? 0 : done * 100 ~/ todays.length;
    final history = Map<String, int>.from(_history)..[dateKey] = percent;
    final keys = history.keys.toList()..sort();
    for (final old in keys.take(math.max(0, keys.length - 30))) {
      history.remove(old);
    }
    await prefs.setString(_StorageKeys.history, jsonEncode(history));
    if (mounted) setState(() => _history = history);
  }

  Map<String, int> _decodeHistory(String? raw) {
    if (raw == null) return {};
    try {
      return (jsonDecode(raw) as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as num).toInt()),
      );
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _StorageKeys.routines,
      jsonEncode(_routines.map((routine) => routine.toJson()).toList()),
    );
  }

  /// Saves routines and today's progress after any add, edit or delete.
  Future<void> _persistAll() async {
    await _saveRoutines();
    await _saveDailyProgress();
  }

  Future<void> _loadRoutines() async {
    setState(() {
      _isLoadingRoutines = true;
      _routineError = null;
    });

    // 1. Routines the user already saved on this device.
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_StorageKeys.routines);
    if (saved != null) {
      try {
        final decoded = (jsonDecode(saved) as List)
            .map((item) => RoutineData.fromJson(item as Map<String, dynamic>))
            .toList();
        if (!mounted) return;
        setState(() {
          _routines
            ..clear()
            ..addAll(decoded);
          _isLoadingRoutines = false;
        });
        await _restoreDailyProgress();
        return;
      } catch (_) {
        // Corrupt data: fall through and seed a fresh starter list.
      }
    }

    // 2. First launch: seed starter routines from the REST API.
    final repository = widget.apiRepository;
    if (repository == null) {
      if (mounted) setState(() => _isLoadingRoutines = false);
      return;
    }

    try {
      final todos = await repository.fetchTodos();
      if (!mounted) return;
      setState(() {
        final taskCount = todos.length < 5 ? todos.length : 5;
        _routines
          ..clear()
          ..addAll(
            List.generate(taskCount, (index) {
              final templates = [
                (
                  'CS-314: Attend Mobile Development Lab',
                  '08:00 AM',
                  '09:30 AM',
                  'Study',
                  90,
                ),
                (
                  'Submit Semester Project Update',
                  '10:15 AM',
                  '11:15 AM',
                  'Study',
                  60,
                ),
                (
                  'Prepare Data Structures Lecture',
                  '02:00 PM',
                  '03:30 PM',
                  'Study',
                  90,
                ),
                ('Evening Walk', '05:30 PM', '06:15 PM', 'Health', 45),
                (
                  'Plan Tomorrow and Review Notes',
                  '09:30 PM',
                  '10:00 PM',
                  'Personal',
                  30,
                ),
              ];
              final template = templates[index];
              return RoutineData(
                title: template.$1,
                time: template.$2,
                endTime: template.$3,
                repeatDays: const [
                  'Mon',
                  'Tue',
                  'Wed',
                  'Thu',
                  'Fri',
                  'Sat',
                  'Sun',
                ],
                category: template.$4,
                durationMinutes: template.$5,
                deadline: index < 2
                    ? DateTime.now().add(Duration(days: index == 0 ? 0 : 2))
                    : null,
                done: todos[index].completed,
              );
            }),
          );
      });
      await _restoreDailyProgress();
      await _persistAll();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _routineError =
            'Could not load routines. Check your internet connection.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRoutines = false;
        });
      }
    }
  }

  void _openAdd([RoutineData? routine]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddEditRoutineScreen(
          routine: routine,
          onSave: (saved) {
            setState(() {
              if (routine == null) {
                _routines.add(saved);
              } else {
                final index = _routines.indexOf(routine);
                _routines[index] = saved;
              }
            });
            _persistAll();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  routine == null
                      ? 'Routine added successfully'
                      : 'Routine updated successfully',
                ),
              ),
            );
          },
          onDelete: routine == null
              ? null
              : () {
                  setState(() => _routines.remove(routine));
                  _persistAll();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Routine deleted')),
                  );
                },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_signedIn) {
      return WelcomeScreen(
        authRepository: widget.authRepository,
        isDarkMode: widget.isDarkMode,
        onToggleTheme: widget.onToggleTheme,
        onSignIn: () async {
          setState(() => _signedIn = true);
          await _loadRoutines();
        },
      );
    }

    final screens = [
      TodayScreen(
        routines: _routines,
        isDarkMode: widget.isDarkMode,
        onToggleTheme: widget.onToggleTheme,
        selectedDate: _selectedDate,
        onSelectDate: (date) => setState(() => _selectedDate = date),
        isLoading: _isLoadingRoutines,
        errorMessage: _routineError,
        onRetry: _loadRoutines,
        onToggle: (routine) {
          setState(() => routine.done = !routine.done);
          _saveDailyProgress();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                routine.done
                    ? '${routine.title} marked complete'
                    : '${routine.title} moved back to remaining',
              ),
            ),
          );
        },
        onAdd: () => _openAdd(),
        onSignOut: () async {
          final messenger = ScaffoldMessenger.of(context);
          try {
            await widget.authRepository?.signOut();
          } catch (_) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Sign out failed. Try again.')),
            );
            return;
          }
          if (!mounted) return;
          setState(() {
            _signedIn = false;
            _tab = 0;
            _routines.clear();
            _routineError = null;
          });
          messenger.showSnackBar(
            const SnackBar(content: Text('Signed out successfully')),
          );
        },
      ),
      AllRoutinesScreen(
        routines: _routines,
        onAdd: () => _openAdd(),
        onEdit: _openAdd,
        onDelete: (routine) {
          setState(() => _routines.remove(routine));
          _persistAll();
        },
      ),
      ScheduleScreen(
        routines: _routines,
        selectedDate: _selectedDate,
        onSelectDate: (date) => setState(() => _selectedDate = date),
      ),
      TimeScreen(routines: _routines),
      ProgressScreen(routines: _routines, history: _history),
    ];

    return Scaffold(
      body: IndexedStack(index: _tab, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'All Routines',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Time',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Progress',
          ),
        ],
      ),
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({
    super.key,
    required this.onSignIn,
    this.authRepository,
    this.isDarkMode = false,
    this.onToggleTheme,
  });

  final Future<void> Function() onSignIn;
  final AuthRepository? authRepository;
  final bool isDarkMode;
  final Future<void> Function()? onToggleTheme;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _formKey = GlobalKey<FormState>();
  static const _demoEmail = 'demo@routinemate.app';
  static const _demoPassword = 'routine123';

  final _emailController = TextEditingController(text: _demoEmail);
  final _passwordController = TextEditingController(text: _demoPassword);
  bool _isSigningIn = false;
  bool _obscurePassword = true;
  String? _authError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete the required fields')),
      );
      return;
    }

    setState(() {
      _isSigningIn = true;
      _authError = null;
    });

    try {
      final repository = widget.authRepository;
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final isSampleLogin = email == _demoEmail && password == _demoPassword;

      if (repository != null && !isSampleLogin) {
        await repository.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      }
      if (!mounted) return;
      await widget.onSignIn();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSigningIn = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: widget.isDarkMode ? 'Use light mode' : 'Use dark mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(
              widget.isDarkMode
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 700 ? 48.0 : 20.0;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    24,
                    horizontalPadding,
                    24,
                  ),
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppTheme.skyBlue,
                            AppTheme.primary,
                            AppTheme.sunset,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          stops: [0.0, 0.65, 1.0],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x24325678),
                            blurRadius: 24,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 62,
                            height: 62,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.wb_sunny_rounded,
                              color: AppTheme.flowerGold,
                              size: 34,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'RoutineMate',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Plan better. Stay consistent.',
                            style: TextStyle(
                              color: Color(0xFFE0ECFF),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: AppTheme.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Welcome Back',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Sign in to view and manage your routines',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextFormField(
                                    key: const Key('emailField'),
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    validator: (value) {
                                      final email = value?.trim() ?? '';
                                      if (email.isEmpty) {
                                        return 'University email is required';
                                      }
                                      if (!email.contains('@') ||
                                          !email.contains('.')) {
                                        return 'Enter a valid email address';
                                      }
                                      return null;
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'University Email',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    key: const Key('passwordField'),
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Password is required';
                                      }
                                      if (value.length < 6) {
                                        return 'Password must be at least 6 characters';
                                      }
                                      return null;
                                    },
                                    decoration: InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        onPressed: () => setState(() {
                                          _obscurePassword = !_obscurePassword;
                                        }),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    onPressed: _isSigningIn ? null : _submit,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _isSigningIn
                                        ? const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text(
                                            'Sign In',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ),
                            if (_authError != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFFFCA5A5),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.error_outline,
                                      color: AppTheme.danger,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _authError!,
                                        style: TextStyle(
                                          color: AppTheme.danger,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primarySoft,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFBFDBFE),
                                ),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.verified_user_outlined,
                                    size: 18,
                                    color: AppTheme.primaryDark,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Demo account: demo@routinemate.app / routine123',
                                      style: TextStyle(
                                        color: AppTheme.primaryDark,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class SkyGardenWidget extends StatefulWidget {
  const SkyGardenWidget({
    super.key,
    required this.routines,
    required this.previewHour,
    required this.onHourChanged,
  });

  final List<RoutineData> routines;
  final double previewHour;
  final ValueChanged<double> onHourChanged;

  @override
  State<SkyGardenWidget> createState() => _SkyGardenWidgetState();
}

class _SkyGardenWidgetState extends State<SkyGardenWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reducedMotion) {
      _reducedMotion = reduce;
      if (_reducedMotion) {
        _controller.stop();
      } else if (!_controller.isAnimating) {
        _controller.repeat();
      }
    } else if (!_reducedMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _period {
    if (widget.previewHour < 6) return 'Dawn';
    if (widget.previewHour < 12) return 'Morning';
    if (widget.previewHour < 17) return 'Afternoon';
    if (widget.previewHour < 20) return 'Evening';
    return 'Night';
  }

  @override
  Widget build(BuildContext context) {
    final done = widget.routines.where((routine) => routine.done).length;
    final fullBloom =
        widget.routines.isNotEmpty && done == widget.routines.length;

    return RepaintBoundary(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The garden itself, with nothing covering the flowers.
            SizedBox(
              height: 250,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) => CustomPaint(
                        painter: _SkyGardenPainter(
                          hour: widget.previewHour,
                          routines: widget.routines,
                          animation: _controller.value,
                          fullBloom: fullBloom,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    top: 12,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCCFFFFFF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _period,
                            style: TextStyle(
                              color: AppTheme.primaryDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCCFFFFFF),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            fullBloom
                                ? 'Full bloom'
                                : '$done / ${widget.routines.length} grown',
                            style: TextStyle(
                              color: AppTheme.primaryDark,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Time-of-day preview, in its own strip below the garden.
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Slider(
                    value: widget.previewHour,
                    min: 5,
                    max: 23,
                    divisions: 72,
                    activeColor: AppTheme.primary,
                    onChanged: widget.onHourChanged,
                  ),
                  Text(
                    '${_formatHour(widget.previewHour)}  •  Drag to preview the day',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatHour(double hour) {
    final h = hour.floor();
    final minute = ((hour - h) * 60).round();
    final normalizedMinute = minute == 60 ? 0 : minute;
    final normalizedHour = minute == 60 ? h + 1 : h;
    final displayHour = normalizedHour % 12 == 0 ? 12 : normalizedHour % 12;
    return '$displayHour:${normalizedMinute.toString().padLeft(2, '0')} '
        '${normalizedHour >= 12 ? 'PM' : 'AM'}';
  }
}

class _SkyGardenPainter extends CustomPainter {
  _SkyGardenPainter({
    required this.hour,
    required this.routines,
    required this.animation,
    required this.fullBloom,
  });

  final double hour;
  final List<RoutineData> routines;
  final double animation;
  final bool fullBloom;

  @override
  void paint(Canvas canvas, Size size) {
    final night = hour >= 20 || hour < 5;
    final evening = hour >= 17 && hour < 20;
    final dawn = hour >= 5 && hour < 8;
    final top = night
        ? const Color(0xFF171A46)
        : dawn
        ? const Color(0xFF7A78B8)
        : evening
        ? const Color(0xFF7C77C4)
        : const Color(0xFF74BEE9);
    final horizon = night
        ? const Color(0xFF36366F)
        : dawn
        ? const Color(0xFFFFCFA8)
        : evening
        ? const Color(0xFFFFB57F)
        : const Color(0xFFFFE8C7);

    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [top, horizon],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, skyPaint);

    _drawSunAndMoon(canvas, size, night);
    _drawClouds(canvas, size);
    if (night) _drawStars(canvas, size);
    _drawHills(canvas, size);
    _drawPond(canvas, size);
    _drawFlowers(canvas, size);
    if (night) _drawFireflies(canvas, size);
  }

  void _drawSunAndMoon(Canvas canvas, Size size, bool night) {
    final progress = ((hour - 5) / 18).clamp(0.0, 1.0);
    final cx = 28 + (size.width - 56) * progress;
    final cy =
        size.height * 0.68 - math.sin(progress * math.pi) * size.height * 0.50;
    final center = Offset(cx, cy);
    final glowPaint = Paint()
      ..color = (night ? const Color(0xFFF4F1FF) : const Color(0xFFFFC85A))
          .withValues(alpha: night ? 0.10 : 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(center, 34, glowPaint);
    canvas.drawCircle(
      center,
      night ? 10 : 16,
      Paint()
        ..color = night ? const Color(0xFFF7F4D3) : const Color(0xFFFFD56A),
    );
  }

  void _drawStars(Canvas canvas, Size size) {
    final stars = <Offset>[
      Offset(size.width * .10, 42),
      Offset(size.width * .24, 20),
      Offset(size.width * .42, 50),
      Offset(size.width * .58, 24),
      Offset(size.width * .72, 58),
      Offset(size.width * .88, 28),
      Offset(size.width * .94, 82),
    ];
    for (var i = 0; i < stars.length; i++) {
      final pulse = .55 + math.sin(animation * math.pi * 2 + i) * .25;
      canvas.drawCircle(
        stars[i],
        1.2,
        Paint()..color = Colors.white.withValues(alpha: pulse),
      );
    }
  }

  void _drawClouds(Canvas canvas, Size size) {
    for (var i = 0; i < 3; i++) {
      final base =
          ((animation * (18 + i * 4) + i * size.width * .38) %
              (size.width + 120)) -
          60;
      final y = 48 + i * 31.0;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: hour >= 20 ? .10 : .42);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(base, y), width: 62, height: 12),
        paint,
      );
      canvas.drawCircle(Offset(base - 18, y - 5), 10, paint);
      canvas.drawCircle(Offset(base + 4, y - 9), 14, paint);
    }
  }

  void _drawHills(Canvas canvas, Size size) {
    final far = Path()
      ..moveTo(0, size.height * .65)
      ..quadraticBezierTo(
        size.width * .20,
        size.height * .48,
        size.width * .40,
        size.height * .66,
      )
      ..quadraticBezierTo(
        size.width * .65,
        size.height * .43,
        size.width,
        size.height * .63,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      far,
      Paint()..color = const Color(0xFF6B9A77).withValues(alpha: .88),
    );

    final near = Path()
      ..moveTo(0, size.height * .72)
      ..quadraticBezierTo(
        size.width * .28,
        size.height * .58,
        size.width * .52,
        size.height * .73,
      )
      ..quadraticBezierTo(
        size.width * .76,
        size.height * .56,
        size.width,
        size.height * .69,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(near, Paint()..color = const Color(0xFF39795A));
  }

  void _drawPond(Canvas canvas, Size size) {
    final pondTop = size.height * .68;
    final pondRect = Rect.fromLTWH(
      size.width * .12,
      pondTop,
      size.width * .76,
      size.height * .24,
    );
    final pondPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xD098C1D1), const Color(0xCC476F86)],
      ).createShader(pondRect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pondRect, const Radius.circular(80)),
      pondPaint,
    );

    for (var i = 0; i < 5; i++) {
      final y = pondTop + 12.0 + i * 11;
      final wave = math.sin(animation * math.pi * 2 + i * .8) * 5;
      final ripple = Path()
        ..moveTo(size.width * .30 + wave, y)
        ..quadraticBezierTo(
          size.width * .50,
          y + 4,
          size.width * .70 - wave,
          y,
        );
      canvas.drawPath(
        ripple,
        Paint()
          ..color = Colors.white.withValues(alpha: .28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  void _drawFlowers(Canvas canvas, Size size) {
    if (routines.isEmpty) return;
    final count = routines.length;
    final spacing = size.width * .76 / (count + 1);
    for (var i = 0; i < count; i++) {
      final routine = routines[i];
      final x = size.width * .12 + spacing * (i + 1);
      final baseY = size.height * .82;
      final growth = routine.done ? 1.0 : .12;
      final spring = routine.done
          ? math.sin(animation * math.pi * 4 + i) * .015
          : 0.0;
      final stemHeight = (46 + i % 2 * 10) * (growth + spring);
      canvas.drawLine(
        Offset(x, baseY),
        Offset(x, baseY - stemHeight),
        Paint()
          ..color = const Color(0xFF2F704D)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );

      if (growth > .12) {
        final leafY = baseY - stemHeight * .52;
        _drawLeaf(canvas, Offset(x - 5, leafY), -1);
        _drawLeaf(canvas, Offset(x + 5, leafY - 8), 1);
        _drawFlower(canvas, Offset(x, baseY - stemHeight), i);
      }
    }
  }

  void _drawLeaf(Canvas canvas, Offset position, int direction) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.scale(direction.toDouble(), 1);
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(16, -16, 28, 0)
      ..quadraticBezierTo(14, 8, 0, 0)
      ..close();
    canvas.drawPath(leaf, Paint()..color = const Color(0xFF79A96D));
    canvas.restore();
  }

  void _drawFlower(Canvas canvas, Offset center, int index) {
    final petalColor = [
      AppTheme.flowerPink,
      AppTheme.flowerGold,
      const Color(0xFFA8A6FF),
      const Color(0xFF80CDB4),
    ][index % 4];
    for (var i = 0; i < 6; i++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(i * math.pi / 3);
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(8, -18, 0, -27)
        ..quadraticBezierTo(-8, -18, 0, 0)
        ..close();
      canvas.drawPath(
        petal,
        Paint()
          ..color = petalColor
          ..style = PaintingStyle.fill,
      );
      canvas.restore();
    }
    canvas.drawCircle(center, 7, Paint()..color = const Color(0xFF7A4A12));
  }

  void _drawFireflies(Canvas canvas, Size size) {
    for (var i = 0; i < 8; i++) {
      final t = animation * math.pi * 2 + i * .9;
      final offset = Offset(
        size.width * (.12 + (i * .11) % .76) + math.sin(t) * 7,
        size.height * (.54 + (i % 3) * .07) + math.cos(t * .7) * 5,
      );
      final glow = Paint()
        ..color = const Color(0xFFFFEBAA).withValues(alpha: .24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(offset, 5, glow);
      canvas.drawCircle(offset, 1.2, Paint()..color = const Color(0xFFFFEFA8));
    }
  }

  @override
  bool shouldRepaint(covariant _SkyGardenPainter oldDelegate) =>
      oldDelegate.hour != hour ||
      oldDelegate.routines != routines ||
      oldDelegate.animation != animation ||
      oldDelegate.fullBloom != fullBloom;
}

class TodayScreen extends StatefulWidget {
  const TodayScreen({
    super.key,
    required this.routines,
    this.isDarkMode = false,
    this.onToggleTheme,
    required this.selectedDate,
    required this.onSelectDate,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onToggle,
    required this.onAdd,
    required this.onSignOut,
  });

  final List<RoutineData> routines;
  final bool isDarkMode;
  final Future<void> Function()? onToggleTheme;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRetry;
  final ValueChanged<RoutineData> onToggle;
  final VoidCallback onAdd;
  final VoidCallback onSignOut;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  double _previewHour = 12;

  @override
  void initState() {
    super.initState();
    final now = TimeOfDay.now();
    // The slider covers 5 AM to 11 PM; keep late-night and early-morning
    // times inside that range so the slider never gets an invalid value.
    _previewHour = (now.hour + now.minute / 60).clamp(5.0, 23.0);
  }

  List<RoutineData> get routines => widget.routines;
  bool get isLoading => widget.isLoading;
  String? get errorMessage => widget.errorMessage;
  Future<void> Function() get onRetry => widget.onRetry;
  ValueChanged<RoutineData> get onToggle => widget.onToggle;
  VoidCallback get onAdd => widget.onAdd;
  VoidCallback get onSignOut => widget.onSignOut;
  DateTime get selectedDate => widget.selectedDate;
  ValueChanged<DateTime> get onSelectDate => widget.onSelectDate;
  bool get isDarkMode => widget.isDarkMode;
  Future<void> Function()? get onToggleTheme => widget.onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = _isSameDay(selectedDate, now);
    final dayRoutines = _routinesOn(routines, selectedDate);
    final todayRoutines = _routinesOn(routines, now);
    final dateLabel = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ][selectedDate.weekday - 1];
    final month = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ][selectedDate.month - 1];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              DateTime.now().hour < 12
                  ? 'Good morning'
                  : DateTime.now().hour < 18
                  ? 'Good afternoon'
                  : 'Good evening',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            Text(
              '$dateLabel, $month ${selectedDate.day}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDarkMode ? 'Use light mode' : 'Use dark mode',
            onPressed: onToggleTheme,
            icon: Icon(
              isDarkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
          TextButton(onPressed: onSignOut, child: const Text('Sign Out')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        children: [
          if (isLoading)
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Text('Loading routines from the backend...'),
                  ],
                ),
              ),
            ),
          if (errorMessage != null)
            Card(
              color: const Color(0xFFFEE2E2),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      errorMessage!,
                      style: TextStyle(color: AppTheme.danger),
                    ),
                    TextButton(onPressed: onRetry, child: const Text('Retry')),
                  ],
                ),
              ),
            ),
          if (isLoading || errorMessage != null) const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: Row(
                children: List.generate(7, (index) {
                  final date = selectedDate
                      .subtract(Duration(days: selectedDate.weekday - 1))
                      .add(Duration(days: index));
                  final isSelected =
                      date.year == selectedDate.year &&
                      date.month == selectedDate.month &&
                      date.day == selectedDate.day;
                  final shortDay = ['M', 'T', 'W', 'T', 'F', 'S', 'S'][index];
                  return Expanded(
                    child: InkWell(
                      onTap: () => onSelectDate(date),
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(
                              shortDay,
                              style: TextStyle(
                                fontSize: 11,
                                color: isSelected
                                    ? Colors.white70
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SkyGardenWidget(
            routines: todayRoutines,
            previewHour: _previewHour,
            onHourChanged: (hour) => setState(() => _previewHour = hour),
          ),
          const SizedBox(height: 12),
          if (!isToday && dayRoutines.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Viewing another day. Ticks can only be added for today.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
          if (dayRoutines.isEmpty)
            Card(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 32, horizontal: 16),
                child: Column(
                  children: [
                    Icon(Icons.event_available_outlined, size: 40),
                    SizedBox(height: 8),
                    Text(
                      isToday
                          ? 'No routines scheduled for today'
                          : 'No routines scheduled for this day',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          for (final routine in dayRoutines)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: isToday ? () => onToggle(routine) : null,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Checkbox(
                          value: isToday && routine.done,
                          onChanged: isToday ? (_) => onToggle(routine) : null,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          activeColor: AppTheme.accent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${routine.emoji} ${routine.title}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  decoration: isToday && routine.done
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: isToday && routine.done
                                      ? Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant
                                      : Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Text(
                                    '${routine.time}${routine.endTime == null ? '' : ' - ${routine.endTime}'}',
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  CategoryChip(category: routine.category),
                                ],
                              ),
                              if (routine.deadline != null) ...[
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.flag_outlined,
                                      size: 14,
                                      color: AppTheme.warning,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Deadline: ${routine.deadline!.day}/${routine.deadline!.month}/${routine.deadline!.year}',
                                      style: TextStyle(
                                        color: AppTheme.warning,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: onAdd,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({
    super.key,
    required this.routines,
    required this.selectedDate,
    required this.onSelectDate,
  });

  final List<RoutineData> routines;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final isToday = _isSameDay(selectedDate, DateTime.now());
    final dayRoutines = _routinesOn(routines, selectedDate);
    final month = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ][selectedDate.month - 1];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Schedule', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(
              '$month ${selectedDate.year}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Row(
                children: List.generate(7, (index) {
                  final date = selectedDate
                      .subtract(Duration(days: selectedDate.weekday - 1))
                      .add(Duration(days: index));
                  final isSelected =
                      date.day == selectedDate.day &&
                      date.month == selectedDate.month &&
                      date.year == selectedDate.year;
                  final names = [
                    'Mon',
                    'Tue',
                    'Wed',
                    'Thu',
                    'Fri',
                    'Sat',
                    'Sun',
                  ];
                  return Expanded(
                    child: InkWell(
                      onTap: () => onSelectDate(date),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppTheme.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              names[index],
                              style: TextStyle(
                                fontSize: 11,
                                color: isSelected
                                    ? Colors.white70
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${date.day}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isToday
                ? 'Today’s timeline'
                : '${RoutineData.weekdayNames[selectedDate.weekday - 1]} ${selectedDate.day} timeline',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 10),
          if (dayRoutines.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Nothing scheduled for this day.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          for (final routine in dayRoutines)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 72,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              routine.time,
                              style: TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                            if (routine.endTime != null)
                              Text(
                                routine.endTime!,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Container(
                        width: 3,
                        height: 50,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: routine.done
                              ? AppTheme.accent
                              : AppTheme.primary,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              routine.title,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                CategoryChip(category: routine.category),
                                if (routine.deadline != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    'Due ${routine.deadline!.day}/${routine.deadline!.month}',
                                    style: TextStyle(
                                      color: AppTheme.warning,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TimeScreen extends StatefulWidget {
  const TimeScreen({super.key, required this.routines});

  final List<RoutineData> routines;

  @override
  State<TimeScreen> createState() => _TimeScreenState();
}

class _TimeScreenState extends State<TimeScreen> {
  Timer? _timer;
  int _remainingSeconds = 25 * 60;
  bool _isRunning = false;
  RoutineData? _selectedTask;

  @override
  void initState() {
    super.initState();
    if (widget.routines.isNotEmpty) {
      _selectedTask = widget.routines.first;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remainingSeconds <= 1) {
        _timer?.cancel();
        if (!mounted) return;
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Focus session complete')));
        return;
      }
      if (!mounted) return;
      setState(() => _remainingSeconds -= 1);
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _remainingSeconds = 25 * 60;
    });
  }

  @override
  Widget build(BuildContext context) {
    final minutes = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Focus Time',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  DropdownButtonFormField<RoutineData>(
                    // Rebuild when routines change so a deleted routine is
                    // never left selected.
                    key: ValueKey(
                      Object.hashAll(widget.routines.map((r) => r.id)),
                    ),
                    initialValue: widget.routines.contains(_selectedTask)
                        ? _selectedTask
                        : (widget.routines.isEmpty
                              ? null
                              : widget.routines.first),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Focus on',
                      prefixIcon: Icon(Icons.assignment_outlined),
                    ),
                    items: [
                      for (final routine in widget.routines)
                        DropdownMenuItem(
                          value: routine,
                          child: Text(
                            routine.title,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (routine) {
                      setState(() => _selectedTask = routine);
                    },
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: CircularProgressIndicator(
                            value: _remainingSeconds / (25 * 60),
                            strokeWidth: 10,
                            backgroundColor: AppTheme.border,
                            color: AppTheme.primary,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$minutes:$seconds',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 42,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              _isRunning ? 'FOCUSING' : '25 MINUTES',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _toggleTimer,
                          icon: Icon(
                            _isRunning ? Icons.pause : Icons.play_arrow,
                          ),
                          label: Text(_isRunning ? 'Pause' : 'Start'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _resetTimer,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Upcoming deadlines',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurface,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          for (final routine in widget.routines.where(
            (r) => r.deadline != null,
          ))
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(
                  Icons.flag_outlined,
                  color: AppTheme.warning,
                ),
                title: Text(routine.title),
                subtitle: Text(
                  'Due ${routine.deadline!.day}/${routine.deadline!.month}/${routine.deadline!.year}',
                ),
                trailing: Text(
                  '${routine.durationMinutes} min',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AllRoutinesScreen extends StatelessWidget {
  const AllRoutinesScreen({
    super.key,
    required this.routines,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<RoutineData> routines;
  final VoidCallback onAdd;
  final ValueChanged<RoutineData> onEdit;
  final ValueChanged<RoutineData> onDelete;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('All Routines', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(
              '${routines.length} saved routine items',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New'),
            ),
          ),
        ],
      ),
      body: routines.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.format_list_bulleted_add,
                      size: 48,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No saved routines yet',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tap New to add your first routine.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Routine'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: routines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final routine = routines[index];
                final repeatText = routine.repeatDays.length == 7
                    ? 'Every day'
                    : routine.repeatDays.take(3).join(', ');
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                routine.title,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '${routine.time}  -  $repeatText',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 7),
                              CategoryChip(category: routine.category),
                            ],
                          ),
                        ),
                        Column(
                          children: [
                            IconButton(
                              tooltip: 'Edit',
                              onPressed: () => onEdit(routine),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Delete routine?'),
                                    content: Text(
                                      'Remove "${routine.title}" from your routines?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Cancel'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppTheme.danger,
                                        ),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed == true) {
                                  onDelete(routine);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Routine deleted'),
                                      ),
                                    );
                                  }
                                }
                              },
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppTheme.danger,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({
    super.key,
    required this.routines,
    this.history = const {},
  });

  final List<RoutineData> routines;

  /// Completion % per day, keyed by `yyyy-MM-dd`.
  final Map<String, int> history;

  @override
  Widget build(BuildContext context) {
    final todays = _routinesOn(routines, DateTime.now());
    final done = todays.where((routine) => routine.done).length;
    final missed = todays.length - done;
    final percent = todays.isEmpty ? 0 : (done * 100 ~/ todays.length);
    // Last 7 days ending today, from saved history (today is always live).
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = [
      for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i)),
    ];
    final weekly = [
      for (final day in days)
        day == today ? percent : (history[_dateKey(day)] ?? 0),
    ];
    final labels = [
      for (final day in days)
        day == today ? 'Today' : dayNames[day.weekday - 1],
    ];
    final trackedDays = days
        .where((day) => day == today || history.containsKey(_dateKey(day)))
        .length;
    final weeklyAverage = trackedDays == 0
        ? 0
        : weekly.reduce((a, b) => a + b) ~/ trackedDays;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Progress', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(
              'Completed vs. missed summary',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: _KpiCard(
                  value: '$done',
                  label: 'Completed Today',
                  color: AppTheme.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _KpiCard(
                  value: '$missed',
                  label: 'Missed / Remaining',
                  color: AppTheme.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Today's Consistency",
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '$percent%',
                        style: TextStyle(
                          color: AppTheme.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: percent / 100,
                      minHeight: 9,
                      backgroundColor: AppTheme.border,
                      color: AppTheme.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Last 7 Days (Completed %)',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Avg $weeklyAverage%',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 150,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < weekly.length; i++)
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor:
                                          math.max(weekly[i], 2) / 100,
                                      widthFactor: 0.55,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: AppTheme.primary,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  labels[i],
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddEditRoutineScreen extends StatefulWidget {
  const AddEditRoutineScreen({
    super.key,
    this.routine,
    required this.onSave,
    this.onDelete,
  });

  final RoutineData? routine;
  final ValueChanged<RoutineData> onSave;
  final VoidCallback? onDelete;

  @override
  State<AddEditRoutineScreen> createState() => _AddEditRoutineScreenState();
}

class _AddEditRoutineScreenState extends State<AddEditRoutineScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _time;
  late final TextEditingController _endTime;
  late List<String> _days;

  /// After a failed save, re-check fields as they change so old errors clear.
  bool _showErrorsLive = false;
  late String _category;
  late String _emoji;
  DateTime? _deadline;

  static const _allDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _icons = ['🌿', '📚', '💻', '🏃', '💧', '📖', '🧘', '🌙'];

  Future<void> _pickTime(TextEditingController controller) async {
    final current = RoutineData.parseMinutes(controller.text);
    final picked = await showTimePicker(
      context: context,
      initialTime: current == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null && mounted) {
      setState(() => controller.text = picked.format(context));
    }
  }

  @override
  void initState() {
    super.initState();
    final routine = widget.routine;
    _title = TextEditingController(text: routine?.title ?? '');
    _time = TextEditingController(text: routine?.time ?? '');
    _endTime = TextEditingController(text: routine?.endTime ?? '');
    _days = List<String>.from(
      routine?.repeatDays ?? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
    );
    _category = routine?.category ?? 'Study';
    _emoji = routine?.emoji ?? '🌿';
    _deadline = routine?.deadline;
  }

  @override
  void dispose() {
    _title.dispose();
    _time.dispose();
    _endTime.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.routine != null;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(
          isEdit ? 'Edit Routine' : 'Add Routine',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                autovalidateMode: _showErrorsLive
                    ? AutovalidateMode.always
                    : AutovalidateMode.disabled,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const Key('routineTitleField'),
                      controller: _title,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Routine title is required';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        labelText: 'Routine Title',
                        prefixIcon: Icon(Icons.edit_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Icon',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final icon in _icons)
                          ChoiceChip(
                            label: Text(
                              icon,
                              style: const TextStyle(fontSize: 18),
                            ),
                            selected: _emoji == icon,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _emoji = icon),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('routineTimeField'),
                      controller: _time,
                      readOnly: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Scheduled time is required';
                        }
                        return null;
                      },
                      onTap: () => _pickTime(_time),
                      decoration: const InputDecoration(
                        labelText: 'Start Time',
                        prefixIcon: Icon(Icons.schedule_outlined),
                        suffixIcon: Icon(Icons.access_time),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('routineEndTimeField'),
                      controller: _endTime,
                      readOnly: true,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final start = RoutineData.parseMinutes(_time.text);
                        final end = RoutineData.parseMinutes(value);
                        if (start != null && end != null && end <= start) {
                          return 'End time must be after the start time';
                        }
                        return null;
                      },
                      onTap: () => _pickTime(_endTime),
                      decoration: InputDecoration(
                        labelText: 'End Time (optional)',
                        prefixIcon: const Icon(Icons.timelapse_outlined),
                        suffixIcon: _endTime.text.isEmpty
                            ? const Icon(Icons.access_time)
                            : IconButton(
                                tooltip: 'Clear end time',
                                icon: const Icon(Icons.close),
                                onPressed: () =>
                                    setState(() => _endTime.clear()),
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          firstDate: DateTime.now().subtract(
                            const Duration(days: 365),
                          ),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365 * 2),
                          ),
                          initialDate: _deadline ?? DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() => _deadline = picked);
                        }
                      },
                      icon: const Icon(Icons.flag_outlined),
                      label: Text(
                        _deadline == null
                            ? 'Add deadline'
                            : 'Deadline: ${_deadline!.day}/${_deadline!.month}/${_deadline!.year}',
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                    if (_deadline != null)
                      TextButton(
                        onPressed: () => setState(() => _deadline = null),
                        child: const Text('Remove deadline'),
                      ),
                    const SizedBox(height: 14),
                    Text(
                      'Repeat Days',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final day in _allDays)
                          FilterChip(
                            label: Text(day),
                            selected: _days.contains(day),
                            selectedColor: AppTheme.primary,
                            checkmarkColor: Colors.white,
                            labelStyle: TextStyle(
                              color: _days.contains(day)
                                  ? Colors.white
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _days.add(day);
                                } else {
                                  _days.remove(day);
                                }
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Category',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Study', label: Text('Study')),
                        ButtonSegment(value: 'Health', label: Text('Health')),
                        ButtonSegment(
                          value: 'Personal',
                          label: Text('Personal'),
                        ),
                      ],
                      selected: {_category},
                      onSelectionChanged: (selection) {
                        setState(() => _category = selection.first);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) {
                setState(() => _showErrorsLive = true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please check the highlighted fields'),
                  ),
                );
                return;
              }
              if (_days.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Select at least one repeat day'),
                  ),
                );
                return;
              }
              final title = _title.text.trim();
              final endTime = _endTime.text.trim();
              final start = RoutineData.parseMinutes(_time.text);
              final end = RoutineData.parseMinutes(endTime);
              widget.onSave(
                RoutineData(
                  id: widget.routine?.id,
                  endTime: endTime.isEmpty ? null : endTime,
                  durationMinutes: start != null && end != null
                      ? end - start
                      : widget.routine?.durationMinutes ?? 30,
                  title: title,
                  time: _time.text.trim().isEmpty
                      ? '07:00 PM'
                      : _time.text.trim(),
                  repeatDays: _days,
                  category: _category,
                  done: widget.routine?.done ?? false,
                  emoji: _emoji,
                  deadline: _deadline,
                ),
              );
              Navigator.of(context).pop();
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Save Routine'),
          ),
          if (widget.onDelete != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                widget.onDelete?.call();
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.danger,
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Delete Routine'),
            ),
          ],
        ],
      ),
    );
  }
}
