import 'dart:ui';

import 'package:flutter/material.dart';

import '../app.dart';
import '../shell/shell.dart';
import '../theme/tokens.dart';
import '../widgets/icons.dart';

/// MediaHub glassmorphic authentication screen (Login & Signup).
/// Preserves the centered frosted-card + floating 3D spheres layout from Image 1
/// while using the official MediaHub palette & gradient from Image 2.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _confirmCtrl = TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmFocus = FocusNode();

  bool _isSignup = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _rememberMe = false;
  bool _isLoading = false;
  bool _btnHovered = false;
  String? _error;
  String? _infoMessage;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  void _toggleMode(bool signup) {
    if (_isSignup == signup) return;
    setState(() {
      _isSignup = signup;
      _error = null;
      _infoMessage = null;
    });
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    setState(() {
      _error = null;
      _infoMessage = null;
      _isLoading = true;
    });

    final state = AppStateScope.of(context);
    if (!mounted) return;

    String? err;
    if (_isSignup) {
      if (_passwordCtrl.text != _confirmCtrl.text) {
        err = 'Passwords do not match.';
      } else {
        err = await state.registerAccountAsync(
          _nameCtrl.text,
          _emailCtrl.text,
          _passwordCtrl.text,
        );
      }
    } else {
      err = await state.authenticateAsync(
        _emailCtrl.text,
        _passwordCtrl.text,
        remember: _rememberMe,
      );
    }

    if (!mounted) return;
    if (err != null) {
      setState(() {
        _error = err;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    final state = AppStateScope.of(context);
    final err = await state.requestPasswordResetAsync(_emailCtrl.text);
    if (!mounted) return;
    setState(() {
      if (err != null) {
        _error = err;
        _infoMessage = null;
      } else {
        _error = null;
        _infoMessage = 'Password reset link sent to your email address.';
      }
    });
  }

  Future<void> _handleGuest() async {
    if (_isLoading) return;
    setState(() {
      _error = null;
      _infoMessage = null;
      _isLoading = true;
    });
    final state = AppStateScope.of(context);
    final err = await state.guestSignInAsync();
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _error = err;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const tok = Tok.darkTok;
    return Scaffold(
      backgroundColor: tok.bg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 540;
          final cardWidth = isCompact ? constraints.maxWidth - 36 : 416.0;

          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.7, -0.85),
                radius: 1.4,
                colors: [
                  Color(0xFF2B1C30),
                  Color(0xFF171421),
                  Color(0xFF100F16),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Subtle orange / coral / purple ambient glows
                Positioned(
                  top: -120,
                  left: -100,
                  child: _AmbientGlow(
                    size: 460,
                    color: tok.accent.withValues(alpha: 0.16),
                  ),
                ),
                Positioned(
                  bottom: -140,
                  right: -120,
                  child: _AmbientGlow(
                    size: 520,
                    color: tok.purple.withValues(alpha: 0.18),
                  ),
                ),
                Positioned(
                  top: constraints.maxHeight * 0.25,
                  right: constraints.maxWidth * 0.08,
                  child: _AmbientGlow(
                    size: 280,
                    color: tok.teamDesign.withValues(alpha: 0.12),
                  ),
                ),

                // Centered glass card with overlapping 3D gradient spheres
                Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 18 : 24,
                      vertical: isCompact ? 28 : 36,
                    ),
                    child: SizedBox(
                      width: isCompact ? cardWidth : cardWidth + 240,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          // Large sphere behind top-right corner
                          Positioned(
                            top: isCompact ? -52 : -68,
                            right: isCompact ? -24 : 58,
                            child: _GradientSphere(
                              size: 168,
                              colors: const [
                                Color(0xFFFFB28A),
                                Color(0xFFFF7043),
                                Color(0xFFFF3D75),
                                Color(0xFF4A1842),
                              ],
                              glowColor: tok.accent.withValues(alpha: 0.34),
                            ),
                          ),

                          // Soft blurred sphere behind bottom-left corner
                          Positioned(
                            bottom: isCompact ? -28 : -16,
                            left: isCompact ? -28 : 54,
                            child: ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                              child: _GradientSphere(
                                size: 152,
                                colors: const [
                                  Color(0xFFE1A8FF),
                                  Color(0xFFB84DE8),
                                  Color(0xFF3E1854),
                                ],
                                glowColor: tok.purple.withValues(alpha: 0.34),
                              ),
                            ),
                          ),

                          // Small floating sphere out to the right (desktop/tablet)
                          if (!isCompact)
                            Positioned(
                              right: 0,
                              bottom: 165,
                              child: _GradientSphere(
                                size: 68,
                                colors: const [
                                  Color(0xFFFF9DB9),
                                  Color(0xFFFF3D75),
                                  Color(0xFFB84DE8),
                                  Color(0xFF24172E),
                                ],
                                glowColor: tok.teamDesign.withValues(alpha: 0.3),
                              ),
                            ),

                          SizedBox(
                            width: cardWidth,
                            child: _buildGlassCard(tok, isCompact),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGlassCard(Tok tok, bool isCompact) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 24 : 36,
            isCompact ? 34 : 42,
            isCompact ? 24 : 36,
            isCompact ? 30 : 38,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tok.surface2.withValues(alpha: 0.72),
                tok.surface.withValues(alpha: 0.62),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 1.15,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x99000000),
                blurRadius: 48,
                offset: Offset(0, 24),
              ),
              BoxShadow(
                color: Color(0x1AFF3D75),
                blurRadius: 40,
                spreadRadius: -12,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: _MediaHubMark(tok: tok)),
              const SizedBox(height: 22),

              Text(
                _isSignup ? 'Create account' : 'Welcome back',
                textAlign: TextAlign.center,
                style: display(
                  isCompact ? 27 : 31,
                  weight: 700,
                  em: -0.03,
                  lh: 1.1,
                  color: tok.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isSignup
                    ? 'Join MediaHub to get started'
                    : 'Sign in to continue',
                textAlign: TextAlign.center,
                style: sans(14.5, weight: 400, color: tok.muted),
              ),
              const SizedBox(height: 28),

              if (_isSignup) ...[
                _fieldLabel(tok, 'Full name'),
                const SizedBox(height: 8),
                _GlassInput(
                  tok: tok,
                  controller: _nameCtrl,
                  focusNode: _nameFocus,
                  hintText: 'Enter your full name',
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _emailFocus.requestFocus(),
                ),
                const SizedBox(height: 16),
              ],

              _fieldLabel(tok, 'Email address'),
              const SizedBox(height: 8),
              _GlassInput(
                tok: tok,
                controller: _emailCtrl,
                focusNode: _emailFocus,
                hintText: 'Enter your email',
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _passwordFocus.requestFocus(),
              ),
              const SizedBox(height: 16),

              _fieldLabel(tok, 'Password'),
              const SizedBox(height: 8),
              _GlassInput(
                tok: tok,
                controller: _passwordCtrl,
                focusNode: _passwordFocus,
                hintText: _isSignup ? 'Create a password' : 'Enter your password',
                obscureText: _obscurePassword,
                textInputAction:
                    _isSignup ? TextInputAction.next : TextInputAction.done,
                onSubmitted: (_) =>
                    _isSignup ? _confirmFocus.requestFocus() : _submit(),
                suffix: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  splashRadius: 18,
                  tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 19,
                    color: tok.muted,
                  ),
                ),
              ),

              if (_isSignup) ...[
                const SizedBox(height: 16),
                _fieldLabel(tok, 'Confirm password'),
                const SizedBox(height: 8),
                _GlassInput(
                  tok: tok,
                  controller: _confirmCtrl,
                  focusNode: _confirmFocus,
                  hintText: 'Confirm your password',
                  obscureText: _obscureConfirm,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  suffix: IconButton(
                    onPressed: () =>
                        setState(() => _obscureConfirm = !_obscureConfirm),
                    splashRadius: 18,
                    tooltip:
                        _obscureConfirm ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                      color: tok.muted,
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _rememberMe = !_rememberMe),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: 17,
                            height: 17,
                            decoration: BoxDecoration(
                              gradient: _rememberMe ? tok.brandGradient : null,
                              color: _rememberMe
                                  ? null
                                  : Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _rememberMe
                                    ? Colors.transparent
                                    : Colors.white.withValues(alpha: 0.36),
                              ),
                            ),
                            child: _rememberMe
                                ? const Icon(
                                    Icons.check,
                                    size: 12,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 9),
                          Text(
                            'Remember me',
                            style: sans(12.5, weight: 500, color: tok.text),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: _handleForgotPassword,
                        child: Text(
                          'Forgot password?',
                          style: sans(12.5, weight: 600, color: tok.accent),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0x26FF3D75),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x66FF3D75)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: Color(0xFFFF8BA7),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: sans(
                            12,
                            weight: 500,
                            color: const Color(0xFFFFD0DC),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_infoMessage != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                  decoration: BoxDecoration(
                    color: tok.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tok.accent.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: tok.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _infoMessage!,
                          style: sans(12, weight: 500, color: tok.text),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Official MediaHub gradient primary button
              MouseRegion(
                cursor: _isLoading
                    ? SystemMouseCursors.basic
                    : SystemMouseCursors.click,
                onEnter: (_) => setState(() => _btnHovered = true),
                onExit: (_) => setState(() => _btnHovered = false),
                child: GestureDetector(
                  onTap: _isLoading ? null : _submit,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: _btnHovered && !_isLoading
                          ? mhGradient(
                              120,
                              const [
                                Color(0xFFFF855E),
                                Color(0xFFFF5587),
                                Color(0xFFC566F0),
                              ],
                              const [0, .55, 1],
                            )
                          : tok.brandGradient,
                      boxShadow: [
                        BoxShadow(
                          color: tok.teamDesign.withValues(
                            alpha: _btnHovered && !_isLoading ? 0.44 : 0.28,
                          ),
                          blurRadius: _btnHovered && !_isLoading ? 26 : 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.3,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Text(
                            _isSignup ? 'Create account' : 'Sign in',
                            style: sans(
                              15,
                              weight: 700,
                              color: Colors.white,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Direct Guest access to the Learning Center (/course)
              if (!_isSignup) ...[
                MouseRegion(
                  cursor: _isLoading
                      ? SystemMouseCursors.basic
                      : SystemMouseCursors.click,
                  child: GestureDetector(
                    onTap: _isLoading ? null : _handleGuest,
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tok.surface3.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.play_circle_outline_rounded,
                            size: 18,
                            color: tok.accent,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Continue as Guest',
                            style: sans(
                              13.5,
                              weight: 600,
                              color: tok.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
              ] else
                const SizedBox(height: 8),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isSignup ? 'Already have an account?  ' : 'New here?  ',
                    style: sans(12.5, color: tok.muted),
                  ),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => _toggleMode(!_isSignup),
                      child: Text(
                        _isSignup ? 'Sign in' : 'Create account',
                        style: sans(
                          12.5,
                          weight: 600,
                          color: tok.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(Tok tok, String text) => Text(
        text,
        style: sans(12.5, weight: 500, color: tok.text),
      );
}

class _MediaHubMark extends StatelessWidget {
  const _MediaHubMark({required this.tok});

  final Tok tok;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            gradient: tok.brandGradient,
            boxShadow: const [
              BoxShadow(
                color: Color(0x55FF3D75),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: const Center(
            child: MhIcon('aperture', size: 17, color: Colors.white),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          'MediaHub',
          style: display(18, weight: 700, em: -0.02, color: tok.text),
        ),
      ],
    );
  }
}

class _GlassInput extends StatefulWidget {
  const _GlassInput({
    required this.tok,
    required this.controller,
    required this.focusNode,
    required this.hintText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.suffix,
  });

  final Tok tok;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String hintText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;

  @override
  State<_GlassInput> createState() => _GlassInputState();
}

class _GlassInputState extends State<_GlassInput> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() => _focused = widget.focusNode.hasFocus);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tok = widget.tok;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: 44,
      decoration: BoxDecoration(
        color: _focused
            ? tok.surface3.withValues(alpha: 0.92)
            : tok.surface3.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focused
              ? tok.accent
              : Colors.white.withValues(alpha: 0.24),
          width: _focused ? 1.3 : 1.0,
        ),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: tok.accent.withValues(alpha: 0.24),
                  blurRadius: 14,
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        obscureText: widget.obscureText,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        onSubmitted: widget.onSubmitted,
        cursorColor: tok.accent,
        style: sans(13.5, color: tok.text),
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.fromLTRB(
            14,
            12,
            widget.suffix != null ? 4 : 14,
            12,
          ),
          hintText: widget.hintText,
          hintStyle: sans(13, color: tok.muted.withValues(alpha: 0.72)),
          suffixIcon: widget.suffix,
        ),
      ),
    );
  }
}

class _GradientSphere extends StatelessWidget {
  const _GradientSphere({
    required this.size,
    required this.colors,
    required this.glowColor,
  });

  final double size;
  final List<Color> colors;
  final Color glowColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.32, -0.36),
          radius: 0.92,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor,
            blurRadius: 42,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  const _AmbientGlow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}

/// The prototype's loading screen: shimmering blocks.
class SkeletonScreen extends StatefulWidget {
  const SkeletonScreen({super.key});

  @override
  State<SkeletonScreen> createState() => _SkeletonScreenState();
}

class _SkeletonScreenState extends State<SkeletonScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1250),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MhTheme.of(context).isDesktop;
    return ScreenFrame(
      slivers: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            isDesktop ? 30 : 18,
            22,
            isDesktop ? 30 : 18,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Shimmer(
                widthFactor: .56,
                height: 32,
                radius: 9,
                controller: _controller,
              ),
              const SizedBox(height: 10),
              _Shimmer(
                widthFactor: .34,
                height: 11,
                controller: _controller,
              ),
              const SizedBox(height: 18),
              _Shimmer(height: 300, radius: 28, controller: _controller),
              const SizedBox(height: 12),
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _Shimmer(
                    height: 66,
                    radius: 26,
                    controller: _controller,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Shimmer extends StatelessWidget {
  const _Shimmer({
    required this.height,
    required this.controller,
    this.radius = 10,
    this.widthFactor,
  });

  final double height;
  final double radius;
  final double? widthFactor;
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    final tok = MhTheme.colors(context);
    final child = AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.value;
        return Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + t * 2.4, 0),
              end: Alignment(t * 2.4 - 0.2, 0),
              colors: [
                tok.dark ? const Color(0x0AFFFFFF) : const Color(0x0B1A121E),
                tok.dark ? const Color(0x16FFFFFF) : const Color(0x1A1A121E),
                tok.dark ? const Color(0x0AFFFFFF) : const Color(0x0B1A121E),
              ],
            ),
          ),
        );
      },
    );
    if (widthFactor == null) return child;
    return FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: child,
    );
  }
}
