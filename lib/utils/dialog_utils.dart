import 'package:flutter/material.dart';

class DialogUtils {
  // Show error dialog with options to fix
  static void showPermissionErrorDialog(
    BuildContext context, 
    String errorMessage,
    Function() onPostAnyway
  ) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Firestore Permission Error'),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                const Text('There seems to be a permission issue with Firestore:'),
                const SizedBox(height: 8),
                Text(
                  errorMessage,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
                const SizedBox(height: 16),
                const Text('This is likely because the Firebase security rules need to be updated.'),
                const SizedBox(height: 8),
                const Text('However, we can still post your job to the main jobs collection.'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onPostAnyway();
              },
              child: const Text('POST ANYWAY'),
            ),
          ],
        );
      },
    );
  }
  
  // Show error dialog with fix options
  static void showErrorWithRetryDialog(
    BuildContext context, 
    String title,
    String content,
    Function() onClose,
    Function() onRetry,
    Function() onAlternative,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: Text(content),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onClose();
              },
              child: const Text('CLOSE'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onRetry();
              },
              child: const Text('FIX & RETRY'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onAlternative();
              },
              child: const Text('USE ALTERNATIVE METHOD'),
            ),
          ],
        );
      },
    );
  }
  
  // Show detailed error dialog
  static void showDetailedErrorDialog(
    BuildContext context, 
    String error,
    Function() onClose,
    Function() onRetry,
    Function() onAlternative,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Error Details'),
          content: SingleChildScrollView(
            child: ListBody(
              children: [
                const Text('Failed to post your job due to the following error:'),
                const SizedBox(height: 8),
                Text(
                  error,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
                const SizedBox(height: 16),
                const Text('This might be due to database structure issues. You can try to fix it.'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onClose();
              },
              child: const Text('CLOSE'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onRetry();
              },
              child: const Text('FIX & RETRY'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                onAlternative();
              },
              child: const Text('USE ALTERNATIVE METHOD'),
            ),
          ],
        );
      },
    );
  }
  
  // Show confirmation dialog
  static void showConfirmationDialog(
    BuildContext context,
    String title,
    String content,
    Function() onCancel,
    Function() onConfirm,
  ) {
    showDialog(
      context: context,
      barrierDismissible: false, // Prevent dismissal when clicking outside
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          // Cancel button removed
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onConfirm();
            },
            child: const Text('CONFIRM'),
          ),
        ],
      ),
    );
  }
  
  // Show loading snackbar
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showLoadingSnackBar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 10),
    Color backgroundColor = const Color(0xFF130160),
  }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    return ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(width: 16),
            Text(message),
          ],
        ),
        duration: duration,
        backgroundColor: backgroundColor,
      ),
    );
  }
  
  // Show simple message snackbar
  static void showMessageSnackBar(
    BuildContext context,
    String message, {
    Color backgroundColor = Colors.green,
    Duration duration = const Duration(seconds: 3),
  }) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        duration: duration,
      ),
    );
  }
} 