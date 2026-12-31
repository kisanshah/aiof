import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/auth/auth_cubit.dart';
import '../../../../core/sync/sync_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Bottom sheet for linking an email/password to the current guest backup
/// or signing into an existing account. Returns `'signed_in'` or `'linked'`
/// on success, or `null` if dismissed.
Future<String?> showAccountAuthSheet(BuildContext context) {
  return showAppBottomSheet<String>(
    context,
    builder: (_) => const _AccountAuthSheet(),
  );
}

class _AccountAuthSheet extends StatefulWidget {
  const _AccountAuthSheet();

  @override
  State<_AccountAuthSheet> createState() => _AccountAuthSheetState();
}

class _AccountAuthSheetState extends State<_AccountAuthSheet> {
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
    _isSignIn = auth.status != CloudAuthStatus.anonymous;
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
    final ok = _isSignIn
        ? await authCubit.signInWithEmail(email, password)
        : await authCubit.linkEmail(email, password);

    if (!mounted) return;
    setState(() => _submitting = false);

    if (!ok) return;
    Navigator.of(context).pop(_isSignIn ? 'signed_in' : 'linked');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppSheet(
      title: _isSignIn ? 'Sign in' : 'Back up with email',
      subtitle: _isSignIn
          ? 'Restore your workouts, routines and diet logs'
          : 'Keep your current data and sync across devices',
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isSignIn ? 'Sign In' : 'Create & Link Account'),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          const SizedBox(height: AppSpacing.lg),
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
        ],
      ),
    );
  }
}

Future<void> showMergeOrReplaceSheet(
  BuildContext context,
  SyncCubit syncCubit,
) async {
  final choice = await showAppBottomSheet<String>(
    context,
    isDismissible: false,
    enableDrag: false,
    builder: (ctx) => AppSheet(
      title: 'Sync local data?',
      subtitle:
          'Choose how to handle workouts and routines stored on this device.',
      footer: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(ctx, 'replace'),
              child: const Text('Use Cloud Only'),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: FilledButton(
              onPressed: () => Navigator.pop(ctx, 'merge'),
              child: const Text('Merge Both'),
            ),
          ),
        ],
      ),
      child: const SizedBox.shrink(),
    ),
  );

  if (choice == 'merge') {
    await syncCubit.mergeAndSync();
  } else if (choice == 'replace') {
    await syncCubit.clearLocalAndResync();
  }
}
