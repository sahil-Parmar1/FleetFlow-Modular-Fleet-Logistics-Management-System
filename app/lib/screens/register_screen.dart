import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_config.dart';
import '../theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  List<Map<String, dynamic>> _roles = [];
  int? _selectedRoleId;
  bool _rolesLoading = true;
  String? _rolesError;

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    setState(() { _rolesLoading = true; _rolesError = null; });
    try {
      final res = await ApiService.get(ApiConfig.authRoles);
      if (res.statusCode == 200) {
        _roles = List<Map<String, dynamic>>.from(jsonDecode(res.body) as List);
        if (_roles.isNotEmpty && _selectedRoleId == null) {
          _selectedRoleId = _roles.first['id'] as int?;
        }
      } else {
        _rolesError = 'Could not load roles';
      }
    } catch (e) {
      _rolesError = e.toString();
    }
    setState(() { _rolesLoading = false; });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a role'), behavior: SnackBarBehavior.floating),
      );
      return;
    }
    final ok = await context.read<AuthProvider>().register(
      _emailController.text.trim(),
      _passwordController.text,
      _fullNameController.text.trim(),
      _selectedRoleId!,
    );
    if (ok && mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<AuthProvider>().error ?? 'Registration failed'),
          backgroundColor: AppTheme.statusOutOfService,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.primaryDark,
              AppTheme.primary,
              AppTheme.primaryLight,
            ],
            stops: [0.0, 0.4, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Create account',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: AppTheme.spacingLg, vertical: AppTheme.spacingMd),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.person_add_rounded,
                        size: 48,
                        color: Colors.white.withOpacity(0.95),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Join FleetFlow',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withOpacity(0.95),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Register for fleet & logistics access',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Material(
                        elevation: 12,
                        shadowColor: Colors.black26,
                        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppTheme.spacingLg),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _fullNameController,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    labelText: 'Full name *',
                                    prefixIcon: Icon(Icons.person_outline_rounded, size: 22),
                                  ),
                                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter your full name' : null,
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    labelText: 'Email *',
                                    prefixIcon: Icon(Icons.email_outlined, size: 22),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.trim().isEmpty) return 'Enter email';
                                    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(v.trim())) return 'Enter a valid email';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  decoration: InputDecoration(
                                    labelText: 'Password * (min 6 characters)',
                                    prefixIcon: const Icon(Icons.lock_outline, size: 22),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                        size: 22,
                                      ),
                                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) return 'Enter password';
                                    if (v.length < 6) return 'Password must be at least 6 characters';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: _obscureConfirm,
                                  decoration: InputDecoration(
                                    labelText: 'Confirm password *',
                                    prefixIcon: const Icon(Icons.lock_outline, size: 22),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscureConfirm ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                        size: 22,
                                      ),
                                      onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                    ),
                                  ),
                                  validator: (v) {
                                    if (v == null || v.isEmpty) return 'Confirm your password';
                                    if (v != _passwordController.text) return 'Passwords do not match';
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                if (_rolesLoading)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 8),
                                    child: Center(child: SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2))),
                                  )
                                else if (_rolesError != null)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                    child: Row(
                                      children: [
                                        Icon(Icons.error_outline, size: 20, color: Theme.of(context).colorScheme.error),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(_rolesError!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 13))),
                                        TextButton(onPressed: _loadRoles, child: const Text('Retry')),
                                      ],
                                    ),
                                  )
                                else
                                  DropdownButtonFormField<int>(
                                    value: _selectedRoleId,
                                    decoration: const InputDecoration(
                                      labelText: 'Role *',
                                      prefixIcon: Icon(Icons.badge_outlined, size: 22),
                                    ),
                                    items: _roles
                                        .map((r) => DropdownMenuItem<int>(
                                              value: r['id'] as int,
                                              child: Text(r['name'] as String? ?? ''),
                                            ))
                                        .toList(),
                                    onChanged: (v) => setState(() => _selectedRoleId = v),
                                  ),
                                const SizedBox(height: 24),
                                FilledButton(
                                  onPressed: (auth.loading || _rolesLoading) ? null : _submit,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.primary,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                  ),
                                  child: auth.loading
                                      ? const SizedBox(
                                          height: 24,
                                          width: 24,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                        )
                                      : const Text('Create account'),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('Already have an account? ', style: TextStyle(color: AppTheme.onSurfaceVariant, fontSize: 14)),
                                    TextButton(
                                      onPressed: () => Navigator.of(context).pop(),
                                      child: const Text('Sign in'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
