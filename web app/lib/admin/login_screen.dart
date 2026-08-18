import 'package:flutter/material.dart';
import 'admin_shell.dart';
import 'api_service.dart';

class AdminLoginScreen extends StatefulWidget {
  static const String routeName = '/admin/login';
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen>
    with SingleTickerProviderStateMixin {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocusNode = FocusNode();
  bool _isLoading = false;
  bool _hasError = false;
  bool _obscurePassword = true;
  String _errorMsg = '';
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocusNode.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        _hasError = true;
        _errorMsg = 'Please enter both username and password.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final body = await ApiServiceAdmin.instance.login(username, password);
      final user = body['user'] as Map<String, dynamic>?;
      final isStaff = user?['is_staff'] == true;

      if (!isStaff) {
        ApiServiceAdmin.instance.clearToken();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMsg = 'This account does not have admin access.';
        });
        _shakeController.forward(from: 0);
        return;
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AdminShellScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMsg = e is ApiException ? e.message : 'Login failed. Please try again.';
      });
      _shakeController.forward(from: 0);
      _passwordController.clear();
      _passwordFocusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColorsAdmin.bgDeep,
      body: Row(
        children: [
          // ── Left panel: branding ───────────────────────────
          Expanded(
            flex: 5,
            child: Container(
              decoration: const BoxDecoration(
                color: AppColorsAdmin.bgSidebar,
                border: Border(right: BorderSide(color: AppColorsAdmin.border)),
              ),
              child: Stack(
                children: [
                  // Background grid pattern
                  CustomPaint(
                    painter: _GridPainter(),
                    size: Size.infinite,
                  ),
                  // Glow orb top-left
                  Positioned(
                    top: -100, left: -100,
                    child: Container(
                      width: 400, height: 400,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          AppColorsAdmin.primary.withOpacity(0.12),
                          Colors.transparent,
                        ]),
                      ),
                    ),
                  ),
                  // Glow orb bottom-right
                  Positioned(
                    bottom: -80, right: -80,
                    child: Container(
                      width: 300, height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          AppColorsAdmin.secondary.withOpacity(0.10),
                          Colors.transparent,
                        ]),
                      ),
                    ),
                  ),
                  // Content
                  Padding(
                    padding: const EdgeInsets.all(52),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Logo
                        Row(children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppColorsAdmin.primary, AppColorsAdmin.secondary],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.local_hospital_rounded, color: Colors.white, size: 24),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('ClinicAdmin', style: TextStyle(
                                color: AppColorsAdmin.textPrimary,
                                fontSize: 18, fontWeight: FontWeight.w700,
                                fontFamily: 'Cairo',
                              )),
                              Text('Doctor Booking Platform', style: TextStyle(
                                color: AppColorsAdmin.textMuted,
                                fontSize: 11, fontFamily: 'Cairo',
                              )),
                            ],
                          ),
                        ]),

                        const Spacer(),

                        // Main headline
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColorsAdmin.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColorsAdmin.primary.withOpacity(0.2)),
                          ),
                          child: const Text('ADMIN CONTROL CENTER', style: TextStyle(
                            color: AppColorsAdmin.primary, fontSize: 10,
                            fontWeight: FontWeight.w700, letterSpacing: 2,
                            fontFamily: 'Cairo',
                          )),
                        ),
                        const SizedBox(height: 20),
                        const Text('Manage your\nclinic platform.', style: TextStyle(
                          color: AppColorsAdmin.textPrimary,
                          fontSize: 42, fontWeight: FontWeight.w800,
                          fontFamily: 'Cairo', height: 1.15,
                        )),
                        const SizedBox(height: 16),
                        const Text(
                          'Full control over doctors, appointments,\nand platform analytics — all in one place.',
                          style: TextStyle(
                            color: AppColorsAdmin.textSecondary,
                            fontSize: 14, fontFamily: 'Cairo', height: 1.6,
                          ),
                        ),
                        const Spacer(),
                        const Text(
                          '© 2026 ClinicAdmin. All rights reserved.',
                          style: TextStyle(
                            color: AppColorsAdmin.textMuted,
                            fontSize: 11, fontFamily: 'Cairo',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Right panel: form ───────────────────────────────
          Expanded(
            flex: 4,
            child: Container(
              color: AppColorsAdmin.bgDeep,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 380),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Welcome back', style: TextStyle(
                          color: AppColorsAdmin.textPrimary,
                          fontSize: 24, fontWeight: FontWeight.w700,
                          fontFamily: 'Cairo',
                        )),
                        const SizedBox(height: 6),
                        const Text('Sign in with your admin credentials.', style: TextStyle(
                          color: AppColorsAdmin.textSecondary,
                          fontSize: 13, fontFamily: 'Cairo',
                        )),
                        const SizedBox(height: 32),

                        // Username field
                        const Text('Username', style: TextStyle(
                          color: AppColorsAdmin.textSecondary, fontSize: 12,
                          fontFamily: 'Cairo', fontWeight: FontWeight.w600,
                        )),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _usernameController,
                          autofocus: true,
                          style: const TextStyle(
                            color: AppColorsAdmin.textPrimary,
                            fontFamily: 'Cairo',
                            fontSize: 14,
                          ),
                          onSubmitted: (_) => _passwordFocusNode.requestFocus(),
                          decoration: InputDecoration(
                            hintText: 'admin',
                            hintStyle: const TextStyle(color: AppColorsAdmin.textMuted),
                            prefixIcon: const Padding(
                              padding: EdgeInsets.only(left: 16, right: 12),
                              child: Icon(Icons.person_outline_rounded, color: AppColorsAdmin.textMuted, size: 20),
                            ),
                            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                            filled: true,
                            fillColor: AppColorsAdmin.bgCard,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: AppColorsAdmin.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: _hasError ? AppColorsAdmin.danger : AppColorsAdmin.border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: _hasError ? AppColorsAdmin.danger : AppColorsAdmin.primary,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Password field
                        const Text('Password', style: TextStyle(
                          color: AppColorsAdmin.textSecondary, fontSize: 12,
                          fontFamily: 'Cairo', fontWeight: FontWeight.w600,
                        )),
                        const SizedBox(height: 8),
                        AnimatedBuilder(
                          animation: _shakeAnimation,
                          builder: (context, child) {
                            final offset = _hasError
                                ? 8 * (0.5 - (_shakeAnimation.value - 0.5).abs())
                                : 0.0;
                            return Transform.translate(
                              offset: Offset(offset * 8, 0),
                              child: child,
                            );
                          },
                          child: TextField(
                            controller: _passwordController,
                            focusNode: _passwordFocusNode,
                            obscureText: _obscurePassword,
                            style: const TextStyle(
                              color: AppColorsAdmin.textPrimary,
                              fontFamily: 'Cairo',
                              fontSize: 14,
                            ),
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              hintText: '••••••••',
                              hintStyle: const TextStyle(color: AppColorsAdmin.textMuted),
                              prefixIcon: const Padding(
                                padding: EdgeInsets.only(left: 16, right: 12),
                                child: Icon(Icons.lock_outline_rounded, color: AppColorsAdmin.textMuted, size: 20),
                              ),
                              prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                  color: AppColorsAdmin.textMuted, size: 18,
                                ),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                              filled: true,
                              fillColor: AppColorsAdmin.bgCard,
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: AppColorsAdmin.border),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: _hasError ? AppColorsAdmin.danger : AppColorsAdmin.border,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: _hasError ? AppColorsAdmin.danger : AppColorsAdmin.primary,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Error message
                        AnimatedSize(
                          duration: const Duration(milliseconds: 200),
                          child: _hasError
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Row(children: [
                                    const Icon(Icons.error_outline_rounded, color: AppColorsAdmin.danger, size: 14),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(_errorMsg, style: const TextStyle(
                                        color: AppColorsAdmin.danger, fontSize: 12, fontFamily: 'Cairo',
                                      )),
                                    ),
                                  ]),
                                )
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 28),

                        // Submit button
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColorsAdmin.primary,
                              disabledBackgroundColor: AppColorsAdmin.primary.withOpacity(0.5),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 20, height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('Enter Dashboard', style: TextStyle(
                                        color: Colors.white, fontSize: 14,
                                        fontWeight: FontWeight.w700, fontFamily: 'Cairo',
                                      )),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                                    ],
                                  ),
                          ),
                        ),

                        const SizedBox(height: 40),

                        // Divider
                        Row(children: [
                          Expanded(child: Divider(color: AppColorsAdmin.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text('v1.0.0', style: TextStyle(
                              color: AppColorsAdmin.textMuted, fontSize: 11, fontFamily: 'Cairo',
                            )),
                          ),
                          Expanded(child: Divider(color: AppColorsAdmin.border)),
                        ]),

                        const SizedBox(height: 24),

                        // Info box
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColorsAdmin.bgCard,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColorsAdmin.border),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.info_outline_rounded, color: AppColorsAdmin.textMuted, size: 15),
                              const SizedBox(width: 10),
                              const Expanded(child: Text(
                                'Admin credentials are issued by the system administrator. Contact your IT team if you need access.',
                                style: TextStyle(
                                  color: AppColorsAdmin.textMuted, fontSize: 11,
                                  fontFamily: 'Cairo', height: 1.5,
                                ),
                              )),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Background grid painter ───────────────────────────────────

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColorsAdmin.border.withOpacity(0.4)
      ..strokeWidth = 0.5;

    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
