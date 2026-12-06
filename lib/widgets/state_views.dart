import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_error.dart';
import '../services/web_button.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Shown on every data screen when Google Drive is not connected.
/// Honest empty state: data lives in Drive, so nothing can load yet.
class ConnectDriveView extends StatelessWidget {
  final AppState app;
  final String feature;

  const ConnectDriveView({
    super.key,
    required this.app,
    required this.feature,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.softBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_outlined,
                size: 40,
                color: AppColors.deepBlue,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Connect Google Drive',
              style: AppText.titleMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Your $feature are stored securely in your Google Drive. '
              'Connect your account to view and manage them.',
              style: AppText.bodyMd.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            _connectAction(context, app),
            if (app.errorMessage != null && !app.isBusy) ...[
              const SizedBox(height: 12),
              Text(
                app.errorMessage!,
                style: AppText.bodySm.copyWith(color: AppColors.error),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The sign-in control for the current platform and state.
  ///
  /// Mobile uses the app's own button driving [AppState.signIn]. Web cannot
  /// sign in programmatically, so it shows Google's official button; once
  /// that completes, a Drive-permission grant button appears if needed.
  Widget _connectAction(BuildContext context, AppState app) {
    if (app.isBusy) return const CircularProgressIndicator();
    if (!app.supportsDirectSignIn) {
      if (app.needsDriveAuthorization) {
        return ElevatedButton.icon(
          onPressed: () async {
            final ok = await app.authorizeDriveAccess();
            if (!ok && context.mounted) {
              showSnack(
                context,
                app.errorMessage ?? 'Could not connect.',
                isError: true,
              );
            }
          },
          icon: const Icon(Icons.drive_file_rename_outline, size: 20),
          label: const Text('Grant Drive access'),
        );
      }
      return buildGoogleSignInButton();
    }
    return ElevatedButton.icon(
      onPressed: () async {
        final ok = await app.signIn();
        if (!ok && context.mounted) {
          showSnack(
            context,
            app.errorMessage ?? 'Could not connect.',
            isError: true,
          );
        }
      },
      icon: const Icon(Icons.login, size: 20),
      label: const Text('Connect Google Drive'),
    );
  }
}

class LoadingView extends StatelessWidget {
  final String? message;

  const LoadingView({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 12),
            Text(message!, style: AppText.bodyMd),
          ],
        ],
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: const BoxDecoration(
                color: AppColors.veryLightBlue,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            Text(title, style: AppText.titleSm, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style:
                  AppText.bodyMd.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style:
                  AppText.bodyMd.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Destructive-action confirmation. Returns true when confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete',
  bool danger = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: danger
              ? ElevatedButton.styleFrom(
                  backgroundColor: AppColors.blood,
                  foregroundColor: Colors.white,
                )
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Discard-changes confirmation for dirty forms.
Future<bool> showDiscardDialog(BuildContext context) => showConfirmDialog(
      context,
      title: 'Discard changes?',
      message: 'You have unsaved changes. They will be lost if you leave.',
      confirmLabel: 'Discard',
    );

void showSnack(BuildContext context, String message, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppColors.blood : AppColors.textPrimary,
      ),
    );
}

/// Runs [action] showing [dialogTitle] progress; on success shows a
/// SnackBar and returns true. Errors surface as an error SnackBar.
Future<bool> runWithProgress(
  BuildContext context, {
  required String dialogTitle,
  required String successMessage,
  required Future<void> Function() action,
}) async {
  String? error;
  unawaited(
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(width: 16),
            Expanded(child: Text(dialogTitle)),
          ],
        ),
      ),
    ),
  );
  try {
    await action();
  } catch (e) {
    error = userMessageOf(e);
  }
  if (context.mounted) {
    Navigator.of(context, rootNavigator: true).pop();
    if (error != null) {
      showSnack(context, error, isError: true);
      return false;
    }
    showSnack(context, successMessage);
  }
  return error == null;
}
