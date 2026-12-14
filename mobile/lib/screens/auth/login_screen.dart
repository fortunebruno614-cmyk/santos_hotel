import '../../core/widgets/responsive.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/loading_button.dart';
import '../../providers/app_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.next, this.staff = false});

  final String? next;
  final bool staff;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _loading) return;
    setState(() => _loading = true);
    try {
      final user = await ref
          .read(authControllerProvider.notifier)
          .login(
            email: _email.text,
            password: _password.text,
            staff: widget.staff,
          );
      if (!mounted) return;
      if (widget.staff && !user.isStaff) {
        await ref.read(authControllerProvider.notifier).logout();
        if (mounted) {
          showAppSnack(
            context,
            'This account is a guest account. Use the guest sign-in form.',
            error: true,
          );
        }
        return;
      }
      if (widget.next != null && widget.next!.isNotEmpty) {
        context.go(widget.next!);
      } else {
        context.go(widget.staff ? '/staff' : '/account');
      }
    } on ApiException catch (error) {
      if (mounted) showAppSnack(context, error.message, error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.forest,
      ),
      child: Scaffold(
        backgroundColor: AppColors.forest,
        body: PageBody(
          child: SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 28),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => context.canPop()
                              ? context.pop()
                              : context.go('/'),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        const BrandMark(light: true, compact: true),
                        const Spacer(),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.staff ? 'STAFF PORTAL' : 'WELCOME BACK',
                          style: context.text.labelSmall?.copyWith(
                            color: AppColors.goldSoft,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.staff
                              ? 'Your hotel, in your pocket.'
                              : 'Your stay, all in one place.',
                          style: context.text.displaySmall?.copyWith(
                            color: Colors.white,
                            fontSize: 34,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.staff
                              ? 'Sign in with your Santo staff account to manage arrivals, rooms and payments.'
                              : 'Sign in to view your reservations, manage your details and return to your next Santo stay.',
                          style: context.text.bodyMedium?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 26),
                      ],
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(26),
                      ),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sign in', style: context.text.headlineSmall),
                          const SizedBox(height: 4),
                          Text(
                            widget.staff
                                ? 'Staff and administrator accounts only.'
                                : 'Use the email address on your reservation.',
                            style: context.text.bodySmall,
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email address',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                            validator: Validators.email,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            obscureText: _obscure,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submit(),
                            autofillHints: const [AutofillHints.password],
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _obscure
                                    ? 'Show password'
                                    : 'Hide password',
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (value) => value == null || value.isEmpty
                                ? 'Password is required.'
                                : null,
                          ),
                          const SizedBox(height: 20),
                          LoadingButton(
                            label: 'Sign in',
                            loading: _loading,
                            icon: Icons.login_rounded,
                            onPressed: _submit,
                          ),
                          if (!widget.staff) ...[
                            const SizedBox(height: 16),
                            Center(
                              child: TextButton(
                                onPressed: () => context.push('/signup'),
                                child: const Text(
                                  'New to Santo? Create an account',
                                ),
                              ),
                            ),
                            Divider(color: context.colors.outline),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => context.go('/rooms'),
                                    child: const Text('Book as a guest'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => context.push('/staff'),
                                    icon: const Icon(
                                      Icons.badge_outlined,
                                      size: 18,
                                    ),
                                    label: const Text('Staff'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
