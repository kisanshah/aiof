import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/auth_cubit.dart';
import '../../../../core/sync/sync_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../widgets/account_auth_sheet.dart';

/// Dedicated Email & Password screen for creating/linking an account or signing
/// into an existing one.
@RoutePage()
class AccountAuthPage extends StatefulWidget {
  const AccountAuthPage({super.key});

  @override
  State<AccountAuthPage> createState() => _AccountAuthPageState();
}

class _AccountAuthPageState extends State<AccountAuthPage> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  late bool _isSignIn;
  bool _obscure = true;
  bool _submitting = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthCubit>().state;
    _isSignIn = auth.status == CloudAuthStatus.offline;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _validationError = 'Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(
          () => _validationError = 'Password must be at least 6 characters.');
      return;
    }

    setState(() {
      _validationError = null;
      _submitting = true;
    });

    final authCubit = context.read<AuthCubit>();
    final syncCubit = context.read<SyncCubit>();
    final ok = _isSignIn
        ? await authCubit.signInWithEmail(email, password)
        : await authCubit.linkEmail(email, password);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (!ok) return;

    if (_isSignIn) {
      await showMergeOrReplaceSheet(context, syncCubit);
    } else {
      await syncCubit.syncNow();
      if (mounted) {
        AppSnack.success(context, 'Account ready & synced');
      }
    }
    if (mounted) {
      context.router.maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isSignIn ? 'Sign In' : 'New Account'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            Text(
              _isSignIn
                  ? 'Sign in with your email and password to restore your data.'
                  : 'Create an account with email and password to back up your data.',
              style: context.text.regular14.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppSegmentedControl<bool>(
              value: _isSignIn,
              onChanged: (v) => setState(() {
                _isSignIn = v;
                _validationError = null;
              }),
              segments: const [
                AppSegment(value: false, label: 'New Account'),
                AppSegment(value: true, label: 'Sign In'),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'you@example.com',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _passwordCtrl,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: 'At least 6 characters',
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? HugeIcons.strokeRoundedView
                        : HugeIcons.strokeRoundedViewOff,
                    size: 20,
                    color: c.textSecondary,
                  ),
                ),
              ),
            ),
            if (_validationError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _validationError!,
                style: context.text.regular13.copyWith(color: c.danger),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isSignIn ? 'Sign In' : 'Create Account'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
