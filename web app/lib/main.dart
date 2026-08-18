import 'package:flutter/material.dart';
import 'package:project_final_strok/patientDetailScreen.dart';
import 'admin/admin_shell.dart';
import 'admin/approvals_screen.dart';
import 'admin/login_screen.dart';
import 'app_theme.dart';
import 'api_service.dart';
import 'auth_screen.dart';
import 'dashboard_screen.dart';
import 'high_risk_screen.dart';
import 'patient_screen.dart';
import 'predict_screen.dart';
import 'predictions_screen.dart';
import 'add_patient.dart';
import 'result_Screen.dart';
import 'home_screen.dart';
import 'my_prescriptions_screen.dart';
import 'model_registry_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StrokeAIApp());
}

class StrokeAIApp extends StatelessWidget {
  const StrokeAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NeuraScan — Stroke Risk System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const SplashScreen(),
      routes: {
        AuthScreen.routeName: (_) => const AuthScreen(),
        AdminShellScreen.routeName: (_) => const AdminShellScreen(),
        AdminLoginScreen.routeName: (_) => const AdminLoginScreen(),

        HomeScreen.routeName: (_) => const HomeScreen(),
        AddPatient.routeName: (_) => const AddPatient(),
        ResultScreen.routeName: (_) => const ResultScreen(),
        PatientDetailScreen.routeName: (_) => const PatientDetailScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == MainShell.routeName) {
          final args = settings.arguments as Map<String, dynamic>?;
          return MaterialPageRoute(
            builder: (_) => MainShell(token: args?['token'] ?? ''),
          );
        }
        if (settings.name == ModelRegistryScreen.routeName) {
          final args = settings.arguments as Map<String, dynamic>?;
          return MaterialPageRoute(
            builder: (_) => ModelRegistryScreen(token: args?['token'] ?? ''),
          );
        }
        if (settings.name == MyPrescriptionsScreen.routeName) {
          final args = settings.arguments as Map<String, dynamic>?;
          return MaterialPageRoute(
            builder: (_) => MyPrescriptionsScreen(token: args?['token'] ?? ''),
          );
        }
        return null;
      },
    );
  }
}

// ════════════════════════════════════════════════════════════
//  SPLASH SCREEN
// ════════════════════════════════════════════════════════════
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.delayed(const Duration(milliseconds: 600));
    final token = await ApiService.getSavedToken();
    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      final isWide = MediaQuery.of(context).size.width > 700;
      if (isWide) {
        Navigator.pushReplacementNamed(context, MainShell.routeName,
            arguments: {'token': token});
      } else {
        Navigator.pushReplacementNamed(context, HomeScreen.routeName,
            arguments: {'token': token});
      }
    } else {
      Navigator.pushReplacementNamed(context, AuthScreen.routeName);
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF060B18),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.psychology_alt_rounded,
                color: Color(0xFF0EA5E9), size: 64),
            SizedBox(height: 20),
            Text('NeuraScan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  fontFamily: 'Cairo',
                )),
            SizedBox(height: 6),
            Text('Stroke Risk Prediction System',
                style: TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 13,
                  fontFamily: 'Cairo',
                )),
            SizedBox(height: 28),
            CircularProgressIndicator(
                color: Color(0xFF0EA5E9), strokeWidth: 2.5),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  MAIN SHELL — Responsive Sidebar + All Screens
// ════════════════════════════════════════════════════════════
class MainShell extends StatefulWidget {
  static const String routeName = '/dashboard';
  final String token;
  const MainShell({super.key, required this.token});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selected = 0;

  // ── Doctor info loaded from saved session ──
  String _doctorName     = 'Doctor';
  String _doctorUsername = '';
  String _doctorInitials = 'DR';

  late final List<_NavEntry> _navItems;
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      DashboardScreen(token: widget.token),
      PatientsScreen(token: widget.token),
      HighRiskScreen(token: widget.token),
      PredictScreen(token: widget.token),
      PredictionsScreen(token: widget.token),
      MyPrescriptionsScreen(token: widget.token),
      ModelRegistryScreen(token: widget.token),
    ];
    _navItems = [
      _NavEntry(Icons.grid_view_rounded,    'Dashboard',         'Overview'),
      _NavEntry(Icons.people_alt_rounded,   'All Patients',      'Patients'),
      _NavEntry(Icons.warning_rounded,      'High Risk',         'Patients', badge: '!'),
      _NavEntry(Icons.bolt_rounded,         'New Prediction',    'Analysis'),
      _NavEntry(Icons.bar_chart_rounded,    'Predictions Log',   'Analysis'),
      _NavEntry(Icons.receipt_long_rounded, 'My Prescriptions',  'Doctor'),
      _NavEntry(Icons.smart_toy_rounded,    'AI Model Registry', 'Doctor'),
    ];

    // Load doctor info from saved session
    _loadDoctorInfo();
  }

  /// Reads the saved user object and extracts display name + initials.
  Future<void> _loadDoctorInfo() async {
    final user = await ApiService.getSavedUser();
    if (user == null || !mounted) return;

    // Support common field names returned by different backends
    final firstName = (user['first_name'] ?? '').toString().trim();
    final lastName  = (user['last_name']  ?? '').toString().trim();
    final username  = (user['username']   ?? '').toString().trim();
    final fullName  = (user['full_name']  ?? user['name'] ?? '').toString().trim();

    String displayName;
    String initials;

    if (fullName.isNotEmpty) {
      displayName = fullName;
      final parts = fullName.split(' ');
      initials = parts.length >= 2
          ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
          : fullName.substring(0, fullName.length >= 2 ? 2 : 1).toUpperCase();
    } else if (firstName.isNotEmpty) {
      displayName = lastName.isNotEmpty ? '$firstName $lastName' : firstName;
      initials = lastName.isNotEmpty
          ? '${firstName[0]}${lastName[0]}'.toUpperCase()
          : firstName.substring(0, firstName.length >= 2 ? 2 : 1).toUpperCase();
    } else if (username.isNotEmpty) {
      displayName = username;
      initials = username.substring(0, username.length >= 2 ? 2 : 1).toUpperCase();
    } else {
      return; // nothing to update
    }

    setState(() {
      _doctorName     = displayName;
      _doctorUsername = username;
      _doctorInitials = initials;
    });
  }

  Future<void> _doLogout() async {
    await ApiService.logout(widget.token);
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AuthScreen.routeName, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final width    = MediaQuery.of(context).size.width;
    final isNarrow = width < 900;

    return Scaffold(
      body: Row(
        children: [
          // ── Sidebar ──────────────────────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isNarrow ? 56.0 : 230.0,
            decoration: const BoxDecoration(color: AppColors.surface),
            child: Column(
              children: [
                // Brand
                Container(
                  padding: EdgeInsets.fromLTRB(
                      isNarrow ? 8 : 20, 24, isNarrow ? 8 : 20, 20),
                  decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.border))),
                  child: isNarrow
                      ? const Icon(Icons.psychology_alt_rounded,
                      color: AppColors.accent, size: 24)
                      : Row(
                    children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.accent, AppColors.accent2],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.psychology_alt_rounded,
                            color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('NeuraScan',
                              style: TextStyle(fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text)),
                          Text('Stroke Risk System',
                              style: TextStyle(fontSize: 11, color: AppColors.text2)),
                        ],
                      ),
                    ],
                  ),
                ),

                // Nav items
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: isNarrow ? 4 : 10, vertical: 12),
                    child: _buildNavGroups(isNarrow),
                  ),
                ),

                // Logout footer — shows real doctor name
                Container(
                  padding: EdgeInsets.all(isNarrow ? 8 : 16),
                  decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: AppColors.border))),
                  child: isNarrow
                      ? IconButton(
                    icon: const Icon(Icons.logout_rounded,
                        color: AppColors.text2, size: 18),
                    tooltip: 'Logout',
                    onPressed: _doLogout,
                  )
                      : Row(
                    children: [
                      // Avatar with dynamic initials
                      Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.accent, AppColors.accent2],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            _doctorInitials,
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dr. $_doctorName',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.text),
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _doctorUsername.isNotEmpty
                                  ? '@$_doctorUsername'
                                  : 'Neurologist',
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.text2),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout_rounded,
                            color: AppColors.text2, size: 18),
                        tooltip: 'Logout',
                        onPressed: _doLogout,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Main Content ──────────────────────────────────────
          Expanded(
            child: Column(
              children: [
                // Topbar
                Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(
                          bottom: BorderSide(color: AppColors.border))),
                  child: Row(
                    children: [
                      Text(_navItems[_selected].label,
                          style: const TextStyle(fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text)),
                      const Spacer(),
                      ElevatedButton.icon(
                        onPressed: () => setState(() => _selected = 3),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: isNarrow
                            ? const SizedBox.shrink()
                            : const Text('New Prediction'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          padding: EdgeInsets.symmetric(
                              horizontal: isNarrow ? 12 : 16, vertical: 10),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: _screens[_selected]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavGroups(bool compact) {
    final Map<String, List<int>> groups = {};
    for (int i = 0; i < _navItems.length; i++) {
      final section = _navItems[i].section;
      groups.putIfAbsent(section, () => []);
      groups[section]!.add(i);
    }

    final widgets = <Widget>[];
    for (final entry in groups.entries) {
      if (!compact) widgets.add(_navSection(entry.key));
      for (final idx in entry.value) {
        widgets.add(_navItem(idx, compact));
      }
      if (compact) widgets.add(const SizedBox(height: 4));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget _navSection(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
    child: Text(title.toUpperCase(),
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700,
            color: AppColors.text3, letterSpacing: 1.2)),
  );

  Widget _navItem(int idx, bool compact) {
    final item   = _navItems[idx];
    final active = _selected == idx;
    return Tooltip(
      message: compact ? item.label : '',
      preferBelow: false,
      child: GestureDetector(
        onTap: () => setState(() => _selected = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.only(bottom: 2),
          padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: compact ? 10 : 9),
          decoration: BoxDecoration(
            color: active ? AppColors.accent.withOpacity(0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: compact
              ? Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(item.icon, size: 20,
                    color: active ? AppColors.accent : AppColors.text2),
                if (item.badge != null)
                  Positioned(
                    right: -4, top: -4,
                    child: Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(
                          color: AppColors.danger, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
          )
              : Row(
            children: [
              Icon(item.icon, size: 18,
                  color: active ? AppColors.accent : AppColors.text2),
              const SizedBox(width: 10),
              Text(item.label,
                  style: TextStyle(fontSize: 13.5,
                      color: active ? AppColors.accent : AppColors.text2,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w400)),
              if (item.badge != null) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                      color: AppColors.danger,
                      borderRadius: BorderRadius.circular(99)),
                  child: Text(item.badge!,
                      style: const TextStyle(fontSize: 10,
                          fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NavEntry {
  final IconData icon;
  final String   label;
  final String   section;
  final String?  badge;
  const _NavEntry(this.icon, this.label, this.section, {this.badge});
}