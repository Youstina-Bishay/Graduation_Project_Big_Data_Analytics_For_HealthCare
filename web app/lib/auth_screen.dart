import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:lottie/lottie.dart';
import 'admin/admin_shell.dart';
import 'admin/api_service.dart';
import 'admin/login_screen.dart';
import 'api_service.dart' hide ApiException;
import 'home_screen.dart';
import 'main.dart';

class AuthScreen extends StatefulWidget {
  static const String routeName = '/auth';
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with TickerProviderStateMixin {

  // ── Mode ──
  bool _isLoginMode = true;

  // ── Login controllers ──
  final _loginFormKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePass   = true;

  // ── Register controllers ──
  final _registerFormKey = GlobalKey<FormState>();
  final _regUsernameCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();
  final _confirmCtrl     = TextEditingController();
  final _licenseCtrl     = TextEditingController();
  bool _obscureRegPass   = true;
  bool _obscureConfirm   = true;

  bool _loading = false;

  // ── Animations ──
  late AnimationController _pulseCtrl;
  late AnimationController _floatCtrl;
  late AnimationController _entryCtrl;
  late AnimationController _ecgCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _floatCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat();
    _ecgCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200))
      ..repeat();
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim  = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
        begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut));
    _entryCtrl.forward();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _floatCtrl.dispose();
    _entryCtrl.dispose();
    _ecgCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _regUsernameCtrl.dispose();
    _regPasswordCtrl.dispose();
    _confirmCtrl.dispose();
    _licenseCtrl.dispose();
    super.dispose();
  }

  // ── Login ──
  Future<void> _login() async {
    if (!_loginFormKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final data = await ApiService.login(
        username: _usernameCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      if (!mounted) return;

      final user = data['user'] as Map<String, dynamic>?;

      // ✅ لو الـ user هو admin → روحه لـ Admin Panel
      final isStaff = user?['is_staff'] == true;
      if (isStaff) {
        final token = data['token']?.toString() ?? '';
        ApiServiceAdmin.instance.setToken(token);
        Navigator.pushReplacementNamed(context, AdminLoginScreen.routeName);
        return;
      }

      // ✅ تحقق من حالة الدكتور (pending / rejected / approved)
      final status = user?['status']?.toString() ??
          data['status']?.toString() ??
          'approved';

      if (status == 'pending') {
        // امسح الـ token عشان ميقدرش يدخل
        await ApiService.clearSession();
        _showPendingDialog();
        return;
      }

      if (status == 'rejected') {
        await ApiService.clearSession();
        _showRejectedDialog();
        return;
      }

      // ✅ دكتور approved — روح الداشبورد العادي
      _navigateAfterAuth(data);
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('تعذّر الاتصال بالخادم');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Pending dialog ──
  void _showPendingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF111827),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFF39C12), width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFF39C12).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.hourglass_empty_rounded,
                    color: Color(0xFFF39C12), size: 30),
              ),
              const SizedBox(height: 16),
              const Text('Awaiting Approval',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 10),
              const Text(
                'Your registration request is under review.\nAn admin will approve or reject it shortly.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: Color(0xFF8892AA),
                    height: 1.6),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF39C12),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('OK',
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Rejected dialog ──
  void _showRejectedDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF111827),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE53935), width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.cancel_outlined,
                    color: Color(0xFFE53935), size: 30),
              ),
              const SizedBox(height: 16),
              const Text('Access Denied',
                  style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 10),
              const Text(
                'Your registration request was rejected.\nPlease contact the administrator for more information.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: 13,
                    color: Color(0xFF8892AA),
                    height: 1.6),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE53935),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('OK',
                      style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.w700,
                          color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Register ──  ✅ بيستدعي ApiService.register فعلياً
  Future<void> _register() async {
    if (!_registerFormKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final data = await ApiService.register(
        username: _regUsernameCtrl.text.trim(),
        password: _regPasswordCtrl.text,
        medicalLicense: _licenseCtrl.text.trim(),
      );
      if (!mounted) return;
      _showSuccess('تم إنشاء الحساب بنجاح');

      // لو الباك إند رجّع token مع الـ register نروح للـ home مباشرة
      if (data['token'] != null && (data['token'] as String).isNotEmpty) {
        _navigateAfterAuth(data);
      } else {
        // مفيش token — نوجّه المستخدم للـ login بـ username اللي اتسجل
        setState(() {
          _isLoginMode = true;
          _usernameCtrl.text = _regUsernameCtrl.text.trim();
          _passwordCtrl.clear();
        });
      }
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('تعذّر إنشاء الحساب');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _navigateAfterAuth(Map<String, dynamic> data) {
    final isDesktop = MediaQuery.of(context).size.width > 700;
    if (isDesktop) {
      Navigator.pushReplacementNamed(context, MainShell.routeName,
          arguments: data);
    } else {
      Navigator.pushReplacementNamed(context, HomeScreen.routeName,
          arguments: data);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.error_outline_rounded,
            color: Color(0xFFEF4444), size: 18),
        const SizedBox(width: 8),
        Expanded(
            child: Text(msg,
                style: const TextStyle(
                    fontFamily: 'Cairo', color: Color(0xFF7F1D1D)))),
      ]),
      backgroundColor: const Color(0xFFFEF2F2),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        const Icon(Icons.check_circle_outline_rounded,
            color: Color(0xFF16A34A), size: 18),
        const SizedBox(width: 8),
        Expanded(
            child: Text(msg,
                style: const TextStyle(
                    fontFamily: 'Cairo', color: Color(0xFF14532D)))),
      ]),
      backgroundColor: const Color(0xFFF0FDF4),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ════════════════════════════════════════
  //  BUILD
  // ════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final size      = MediaQuery.of(context).size;
    final isDesktop = size.width > 700;

    return Scaffold(
      backgroundColor: const Color(0xFF111827),
      bottomNavigationBar: _buildEcgBar(size.width),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: Container(
                width: isDesktop
                    ? math.min(size.width * 0.88, 920)
                    : size.width,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.purple.withOpacity(0.28),
                        blurRadius: 52,
                        spreadRadius: 4)
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: IntrinsicHeight(
                    child: Stack(
                      children: [

                        Positioned.fill(
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  Color(0xFF241E51),
                                  Color(0xFF2A2354),
                                  Color(0xFF412E57),
                                  Color(0xFF4A2D63),
                                ],
                                stops: [0.0, 0.5, 0.5, 1.0],
                              ),
                            ),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                              child: Container(color: Colors.transparent),
                            ),
                          ),
                        ),
                        isDesktop
                            ? Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _buildLeftPanel()),
                            Container(
                                width: 1,
                                color: Colors.white.withOpacity(0.07)),
                            Expanded(child: _buildRightPanel()),
                          ],
                        )
                            : Column(
                          children: [
                            _buildLeftPanel(compact: true),
                            _buildRightPanel(),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════
  //  ECG BAR
  // ════════════════════════════════════════
  Widget _buildEcgBar(double screenWidth) {
    const double barHeight = 72;

    return SizedBox(
      width: screenWidth,
      height: barHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    const Color(0xFF111827).withOpacity(0.85),
                    const Color(0xFF111827),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _ecgCtrl,
              builder: (_, __) => CustomPaint(
                painter: _EcgPainter(
                  progress: _ecgCtrl.value,
                  width: screenWidth,
                  height: barHeight,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════
  //  LEFT PANEL
  // ════════════════════════════════════════
  Widget _buildLeftPanel({bool compact = false}) {
    return AnimatedBuilder(
      animation: _floatCtrl,
      builder: (_, __) => Transform.translate(
        offset:
        Offset(0, math.sin(_floatCtrl.value * math.pi * 2) * 12),
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: compact ? 24 : 36,
              vertical: compact ? 28 : 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (_, __) => Container(
                  width: compact ? 120 : 200,
                  height: compact ? 120 : 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      const Color(0xFF8B5CF6).withOpacity(
                          0.45 + _pulseCtrl.value * 0.2),
                      const Color(0xFF6366F1).withOpacity(0.25),
                      Colors.transparent,
                    ]),
                  ),
                  child: Center(
                    child: Lottie.asset(
                      'assets/Brain.json',
                      width:  compact ? 110 : 190,
                      height: compact ? 110 : 190,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              SizedBox(height: compact ? 16 : 40),
              const Text('NOX',
                  style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2)),
              const SizedBox(height: 10),
              const Text('Advanced Stroke Diagnosis',
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                      letterSpacing: 1)),
              SizedBox(height: compact ? 20 : 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildStatCard('99.2%', 'Accuracy'),
                  const SizedBox(width: 20),
                  _buildStatCard('24/7', 'Available'),
                  const SizedBox(width: 20),
                  _buildStatCard('10k+', 'Diagnoses'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label) => Container(
    padding:
    const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.1),
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
          color: Colors.purple.withOpacity(0.3), width: 1),
    ),
    child: Column(children: [
      Text(value,
          style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF8B5CF6))),
      const SizedBox(height: 5),
      Text(label,
          style: const TextStyle(
              fontSize: 12, color: Colors.white60)),
    ]),
  );

  // ════════════════════════════════════════
  //  RIGHT PANEL
  // ════════════════════════════════════════
  Widget _buildRightPanel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isLoginMode ? 'Welcome Back' : 'Create Account',
            style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white),
          ),
          const SizedBox(height: 10),
          Text(
            _isLoginMode
                ? 'Enter your credentials to access the platform'
                : 'Sign up to start diagnosing patients',
            style: const TextStyle(fontSize: 14, color: Colors.white60),
          ),
          const SizedBox(height: 40),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _isLoginMode
                ? _buildLoginFields(key: const ValueKey('login'))
                : _buildRegisterFields(key: const ValueKey('reg')),
          ),

          const SizedBox(height: 30),

          GestureDetector(
            onTap: _loading
                ? null
                : (_isLoginMode ? _login : _register),
            child: Container(
              width: double.infinity,
              height: 55,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)]),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF8B5CF6).withOpacity(0.5),
                      blurRadius: 20,
                      offset: const Offset(0, 10)),
                ],
              ),
              child: Center(
                child: _loading
                    ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white))
                    : Text(
                    _isLoginMode ? 'Sign In' : 'Create Account',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1)),
              ),
            ),
          ),

          const SizedBox(height: 20),

          Center(
            child: TextButton(
              onPressed: () =>
                  setState(() => _isLoginMode = !_isLoginMode),
              child: Text(
                _isLoginMode
                    ? "Don't have an account? Sign Up"
                    : 'Already have an account? Sign In',
                style: const TextStyle(
                    color: Color(0xFF8B5CF6), fontSize: 14),
              ),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () {
                Navigator.pushNamed(context,AdminLoginScreen.routeName);

              },

              child: Text(

                    "Admin Screen",
                style: const TextStyle(
                    color: Color(0xFF8B5CF6), fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginFields({Key? key}) => Form(
    key: _loginFormKey,
    child: Column(
      key: key,
      children: [
        _buildGlassTextField(
          ctrl: _usernameCtrl,
          hint: 'Username',
          icon: Icons.person_outline_rounded,
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 20),
        _buildGlassTextField(
          ctrl: _passwordCtrl,
          hint: 'Password',
          icon: Icons.lock_outline,
          isPassword: true,
          obscure: _obscurePass,
          onToggle: () =>
              setState(() => _obscurePass = !_obscurePass),
          validator: (v) =>
          v!.length < 4 ? 'Too short' : null,
        ),
      ],
    ),
  );

  Widget _buildRegisterFields({Key? key}) => Form(
    key: _registerFormKey,
    child: Column(
      key: key,
      children: [
        _buildGlassTextField(
          ctrl: _regUsernameCtrl,
          hint: 'Username',
          icon: Icons.person_outline_rounded,
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 20),
        _buildGlassTextField(
          ctrl: _regPasswordCtrl,
          hint: 'Password',
          icon: Icons.lock_outline,
          isPassword: true,
          obscure: _obscureRegPass,
          onToggle: () =>
              setState(() => _obscureRegPass = !_obscureRegPass),
          validator: (v) =>
          v!.length < 4 ? 'Too short' : null,
        ),
        const SizedBox(height: 20),
        _buildGlassTextField(
          ctrl: _confirmCtrl,
          hint: 'Confirm Password',
          icon: Icons.lock_outline,
          isPassword: true,
          obscure: _obscureConfirm,
          onToggle: () =>
              setState(() => _obscureConfirm = !_obscureConfirm),
          validator: (v) => v != _regPasswordCtrl.text
              ? 'Passwords do not match'
              : null,
        ),
        const SizedBox(height: 20),
        _buildGlassTextField(
          ctrl: _licenseCtrl,
          hint: 'Medical License Number',
          icon: Icons.badge_outlined,
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
      ],
    ),
  );

  Widget _buildGlassTextField({
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    bool obscure = false,
    VoidCallback? onToggle,
    String? Function(String?)? validator,
  }) =>
      Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
              color: Colors.purple.withOpacity(0.3), width: 1),
        ),
        child: TextFormField(
          controller: ctrl,
          obscureText: isPassword ? obscure : false,
          validator: validator,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.white70),
            prefixIcon:
            Icon(icon, color: const Color(0xFF8B5CF6)),
            suffixIcon: isPassword
                ? IconButton(
                onPressed: onToggle,
                icon: Icon(
                    obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: Colors.white54,
                    size: 20))
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 20, vertical: 18),
            errorStyle: const TextStyle(
                color: Color(0xFFEF4444), fontSize: 11),
          ),
        ),
      );
}

// ════════════════════════════════════════
//  ECG PAINTER
// ════════════════════════════════════════
class _EcgPainter extends CustomPainter {
  final double progress;
  final double width;
  final double height;

  _EcgPainter({
    required this.progress,
    required this.width,
    required this.height,
  });

  static const List<Offset> _ecgShape = [
    Offset(0.00, 0.50),
    Offset(0.03, 0.50),
    Offset(0.05, 0.46),
    Offset(0.07, 0.54),
    Offset(0.09, 0.50),
    Offset(0.11, 0.52),
    Offset(0.13, 0.48),
    Offset(0.15, 0.50),
    // P wave صغيرة
    Offset(0.17, 0.44),
    Offset(0.19, 0.50),
    Offset(0.21, 0.50),
    // Q dip
    Offset(0.23, 0.65),
    // R spike كبير
    Offset(0.26, 0.02),
    // S dip عميق
    Offset(0.29, 0.80),
    Offset(0.32, 0.55),
    // ST segment مع ارتفاع بسيط
    Offset(0.35, 0.45),
    Offset(0.38, 0.42),
    // T wave
    Offset(0.41, 0.35),
    Offset(0.44, 0.50),
    Offset(0.47, 0.50),
    // noise صغير
    Offset(0.49, 0.47),
    Offset(0.51, 0.53),
    Offset(0.53, 0.50),
    Offset(0.55, 0.50),
    // P wave تانية
    Offset(0.57, 0.43),
    Offset(0.59, 0.50),
    Offset(0.61, 0.52),
    // Q dip
    Offset(0.63, 0.68),
    // R spike تاني أطول شوية
    Offset(0.66, 0.00),
    // S dip
    Offset(0.69, 0.85),
    Offset(0.72, 0.58),
    // ST مع انخفاض بسيط
    Offset(0.75, 0.48),
    Offset(0.77, 0.46),
    // T wave أعلى
    Offset(0.80, 0.32),
    Offset(0.83, 0.50),
    Offset(0.86, 0.50),
    // noise
    Offset(0.88, 0.46),
    Offset(0.90, 0.54),
    Offset(0.92, 0.49),
    Offset(0.94, 0.51),
    // P wave صغيرة في النهاية
    Offset(0.96, 0.44),
    Offset(0.98, 0.50),
    Offset(1.00, 0.50),
  ];
  @override
  void paint(Canvas canvas, Size size) {
    final double w = width;
    final double h = height;

    // ابني قائمة النقاط المرئية أولاً
    final List<Offset> visiblePoints = [];
    Offset? dotPos;

    for (int i = 0; i < _ecgShape.length - 1; i++) {
      final a = _ecgShape[i];
      final b = _ecgShape[i + 1];

      if (visiblePoints.isEmpty) {
        visiblePoints.add(Offset(a.dx * w, a.dy * h));
      }

      if (b.dx <= progress) {
        visiblePoints.add(Offset(b.dx * w, b.dy * h));
      } else if (a.dx < progress) {
        final t  = (progress - a.dx) / (b.dx - a.dx);
        final px = (a.dx + t * (b.dx - a.dx)) * w;
        final py = (a.dy + t * (b.dy - a.dy)) * h;
        visiblePoints.add(Offset(px, py));
        dotPos = Offset(px, py);
        break;
      } else {
        break;
      }
    }

    if (visiblePoints.length < 2) return;

    // ارسم باستخدام drawPoints بدل Path عشان نتجنب StackOverflow على Web
    final Paint glowPaint = Paint()
      ..color = const Color(0xFF8B5CF6).withOpacity(0.25)
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final Paint linePaint = Paint()
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF8B5CF6).withOpacity(0.15),
          const Color(0xFF8B5CF6).withOpacity(0.6),
          Colors.white,
        ],
        stops: const [0.0, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w * progress, h));

    // ارسم segment by segment بدل path واحد كبير
    for (int i = 0; i < visiblePoints.length - 1; i++) {
      canvas.drawLine(visiblePoints[i], visiblePoints[i + 1], glowPaint);
    }
    for (int i = 0; i < visiblePoints.length - 1; i++) {
      canvas.drawLine(visiblePoints[i], visiblePoints[i + 1], linePaint);
    }

    // Dot at head
    if (dotPos != null) {
      final dotGlowPaint = Paint()
        ..color = const Color(0xFF8B5CF6).withOpacity(0.4)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      final dotPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;

      canvas.drawCircle(dotPos, 8, dotGlowPaint);
      canvas.drawCircle(dotPos, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_EcgPainter old) =>
      old.progress != progress || old.width != width || old.height != height;
}