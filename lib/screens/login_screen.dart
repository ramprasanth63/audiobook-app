import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/user_account_service.dart';
import '../widgets/overlay_toast.dart';
import '../l10n/app_localizations.dart';

class LoginScreen extends StatefulWidget {
  final SavedAccount? prefillAccount;
  final String? prefillServerUrl;

  const LoginScreen({
    super.key,
    this.prefillAccount,
    this.prefillServerUrl,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // Selected language preference (SRS AUTH-11)
  String _selectedLanguage = 'English';

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));
    _animController.forward();

    if (widget.prefillAccount != null) {
      _emailController.text = widget.prefillAccount!.username;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handlePrimaryAction() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final auth = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    try {
      final bool success;
      if (_isSignUp) {
        success = await auth.register(
          name: name,
          email: email,
          password: password,
        );
      } else {
        success = await auth.login(
          serverUrl: AuthProvider.defaultApiUrl,
          username: email,
          password: password,
          l: AppLocalizations.of(context),
        );
      }

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (success) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      } else {
        setState(() {
          _errorMessage = auth.errorMessage ?? 'Authentication failed. Please try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'An error occurred: $e';
        });
      }
    }
  }

  void _handleGuestAccess() {
    context.read<AuthProvider>().continueAsGuest();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _handleSocialLogin(String provider) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final auth = context.read<AuthProvider>();
      await auth.loginWithSocial(
        provider: provider,
        displayName: provider == 'google' ? 'Google Listener' : 'Apple Listener',
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Could not sign in with $provider';
        });
      }
    }
  }

  void _showForgotPasswordDialog() {
    final emailCtrl = TextEditingController(text: _emailController.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your email or phone number and we will send you a verification code to reset your password.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'Email or Mobile Number',
                prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              showOverlayToast(
                context,
                'Password reset code sent to ${emailCtrl.text.trim().isNotEmpty ? emailCtrl.text.trim() : 'your contact'}',
                icon: Icons.check_circle_outline_rounded,
              );
            },
            child: const Text('Send Code'),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker() {
    final languages = ['English', 'தமிழ் (Tamil)', 'മലയാളം (Malayalam)', 'हिंदी (Hindi)', 'తెలుగు (Telugu)', 'ಕನ್ನಡ (Kannada)'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                'Select Listening & App Language',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(),
            ...languages.map((lang) => ListTile(
              title: Text(lang),
              trailing: _selectedLanguage == lang ? Icon(Icons.check_rounded, color: Theme.of(context).colorScheme.primary) : null,
              onTap: () {
                setState(() => _selectedLanguage = lang);
                Navigator.pop(ctx);
              },
            )),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: cs.surface,
      body: Stack(
        children: [
          // Ambient background glow spheres
          Positioned(
            top: -100,
            right: -80,
            width: 380,
            height: 380,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    cs.primary.withValues(alpha: isDark ? 0.30 : 0.15),
                    cs.primary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -60,
            left: -80,
            width: 340,
            height: 340,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    cs.secondary.withValues(alpha: isDark ? 0.25 : 0.12),
                    cs.secondary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          // Main content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: SlideTransition(
                    position: _slideAnim,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Language Switcher Chip (Top Right)
                          Align(
                            alignment: Alignment.topRight,
                            child: ActionChip(
                              avatar: Icon(Icons.language_rounded, size: 16, color: cs.primary),
                              label: Text(
                                _selectedLanguage.split(' ').first,
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.primary),
                              ),
                              side: BorderSide(color: cs.primary.withValues(alpha: 0.3)),
                              backgroundColor: cs.primary.withValues(alpha: 0.08),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              onPressed: _showLanguagePicker,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Brand Logo & Glow
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  cs.primary,
                                  cs.tertiary,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: cs.primary.withValues(alpha: 0.40),
                                  blurRadius: 28,
                                  spreadRadius: -2,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.auto_stories_rounded,
                                size: 38,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // App Title & Tagline
                          Text(
                            'Listenly',
                            style: tt.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'AI-Powered Audiobooks & Audio Learning',
                            style: tt.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                              letterSpacing: 0.2,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 28),

                          // Auth Mode Tab Switcher (Sign In vs Create Account)
                          Container(
                            height: 46,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: cs.onSurface.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setState(() {
                                      _isSignUp = false;
                                      _errorMessage = null;
                                    }),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      decoration: BoxDecoration(
                                        color: !_isSignUp ? cs.surface : Colors.transparent,
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: !_isSignUp
                                            ? [
                                                BoxShadow(
                                                  color: Colors.black.withValues(alpha: 0.08),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Sign In',
                                          style: TextStyle(
                                            fontWeight: !_isSignUp ? FontWeight.w700 : FontWeight.w500,
                                            color: !_isSignUp ? cs.primary : cs.onSurfaceVariant,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => setState(() {
                                      _isSignUp = true;
                                      _errorMessage = null;
                                    }),
                                    child: AnimatedContainer(
                                      duration: const Duration(milliseconds: 200),
                                      decoration: BoxDecoration(
                                        color: _isSignUp ? cs.surface : Colors.transparent,
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: _isSignUp
                                            ? [
                                                BoxShadow(
                                                  color: Colors.black.withValues(alpha: 0.08),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Create Account',
                                          style: TextStyle(
                                            fontWeight: _isSignUp ? FontWeight.w700 : FontWeight.w500,
                                            color: _isSignUp ? cs.primary : cs.onSurfaceVariant,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Glassmorphic Card Container for Form
                          ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                              child: Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color: cs.surfaceContainerHighest.withValues(alpha: 0.40),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: cs.onSurface.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      // Name Field (Sign Up only)
                                      if (_isSignUp) ...[
                                        TextFormField(
                                          controller: _nameController,
                                          style: TextStyle(color: cs.onSurface),
                                          decoration: InputDecoration(
                                            labelText: 'Full Name',
                                            hintText: 'Enter your name',
                                            prefixIcon: Icon(Icons.person_outline_rounded, color: cs.primary),
                                            filled: true,
                                            fillColor: cs.surface.withValues(alpha: 0.6),
                                            border: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(14),
                                              borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.2)),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius: BorderRadius.circular(14),
                                              borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.15)),
                                            ),
                                          ),
                                          validator: (v) {
                                            if (_isSignUp && (v == null || v.trim().isEmpty)) {
                                              return 'Please enter your name';
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),
                                      ],

                                      // Email / Phone Field
                                      TextFormField(
                                        controller: _emailController,
                                        keyboardType: TextInputType.emailAddress,
                                        style: TextStyle(color: cs.onSurface),
                                        decoration: InputDecoration(
                                          labelText: _isSignUp ? 'Email Address' : 'Email or Username',
                                          hintText: _isSignUp ? 'you@example.com' : 'Enter email or username',
                                          prefixIcon: Icon(Icons.alternate_email_rounded, color: cs.primary),
                                          filled: true,
                                          fillColor: cs.surface.withValues(alpha: 0.6),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.2)),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.15)),
                                          ),
                                        ),
                                        validator: (v) {
                                          if (v == null || v.trim().isEmpty) {
                                            return 'Please enter your email or username';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 14),

                                      // Password Field
                                      TextFormField(
                                        controller: _passwordController,
                                        obscureText: _obscurePassword,
                                        style: TextStyle(color: cs.onSurface),
                                        decoration: InputDecoration(
                                          labelText: 'Password',
                                          hintText: '••••••••',
                                          prefixIcon: Icon(Icons.lock_outline_rounded, color: cs.primary),
                                          suffixIcon: IconButton(
                                            icon: Icon(
                                              _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                              size: 20,
                                              color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                                            ),
                                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                          ),
                                          filled: true,
                                          fillColor: cs.surface.withValues(alpha: 0.6),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.2)),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            borderSide: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.15)),
                                          ),
                                        ),
                                        validator: (v) {
                                          if (v == null || v.isEmpty) {
                                            return 'Please enter your password';
                                          }
                                          if (_isSignUp && v.length < 6) {
                                            return 'Password must be at least 6 characters';
                                          }
                                          return null;
                                        },
                                      ),

                                      // Forgot Password (Sign In mode only)
                                      if (!_isSignUp) ...[
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: TextButton(
                                            onPressed: _showForgotPasswordDialog,
                                            style: TextButton.styleFrom(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                              visualDensity: VisualDensity.compact,
                                            ),
                                            child: Text(
                                              'Forgot Password?',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: cs.primary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ] else ...[
                                        const SizedBox(height: 14),
                                      ],

                                      // Error Message Display
                                      if (_errorMessage != null) ...[
                                        Container(
                                          margin: const EdgeInsets.only(bottom: 14),
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          decoration: BoxDecoration(
                                            color: cs.error.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(color: cs.error.withValues(alpha: 0.25)),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.error_outline_rounded, size: 16, color: cs.error),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  _errorMessage!,
                                                  style: TextStyle(color: cs.error, fontSize: 12),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],

                                      // Primary Submit Button
                                      SizedBox(
                                        height: 48,
                                        child: ElevatedButton(
                                          onPressed: _isLoading ? null : _handlePrimaryAction,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: cs.primary,
                                            foregroundColor: cs.onPrimary,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(16),
                                            ),
                                            elevation: 4,
                                            shadowColor: cs.primary.withValues(alpha: 0.45),
                                          ),
                                          child: _isLoading
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                                )
                                              : Text(
                                                  _isSignUp ? 'Create Listenly Account' : 'Sign In',
                                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Social Login Divider
                          Row(
                            children: [
                              Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.12))),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  'OR CONTINUE WITH',
                                  style: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                              Expanded(child: Divider(color: cs.onSurface.withValues(alpha: 0.12))),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Social Buttons Row
                          Row(
                            children: [
                              // Google
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _handleSocialLogin('google'),
                                  icon: const Icon(Icons.g_mobiledata_rounded, size: 24),
                                  label: const Text('Google', style: TextStyle(fontWeight: FontWeight.w600)),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.25)),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    backgroundColor: cs.surfaceContainerHighest.withValues(alpha: 0.25),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Apple
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _handleSocialLogin('apple'),
                                  icon: const Icon(Icons.apple_rounded, size: 22),
                                  label: const Text('Apple', style: TextStyle(fontWeight: FontWeight.w600)),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.25)),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    backgroundColor: cs.surfaceContainerHighest.withValues(alpha: 0.25),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),

                          // Guest Access (SRS AUTH-10)
                          TextButton.icon(
                            onPressed: _handleGuestAccess,
                            icon: const Icon(Icons.explore_rounded, size: 18),
                            label: const Text(
                              'Explore as Guest (Browse Free Books)',
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: cs.secondary,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Terms and Privacy Notice
                          Text(
                            'By continuing, you accept Listenly\'s Terms of Service and Privacy Policy.',
                            style: TextStyle(
                              fontSize: 11,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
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
