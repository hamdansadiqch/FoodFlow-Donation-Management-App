import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Utility class to convert technical errors into user-friendly messages
class ErrorHandler {
  /// Get user-friendly error message from any error
  static String getErrorMessage(dynamic error) {
    // Log the full error for debugging
    debugPrint('Error occurred: $error');

    // Handle Firebase Auth exceptions
    if (error is FirebaseAuthException) {
      return _getAuthErrorMessage(error);
    }

    // Handle Firestore exceptions
    if (error is FirebaseException) {
      return _getFirestoreErrorMessage(error);
    }

    // Handle Platform exceptions (e.g., location services)
    if (error.toString().contains('PlatformException')) {
      return _getPlatformErrorMessage(error);
    }

    // Handle network-related errors
    if (error.toString().contains('SocketException') ||
        error.toString().contains('network') ||
        error.toString().contains('connection')) {
      return 'Unable to connect. Please check your internet connection and try again.';
    }

    // Handle permission errors
    if (error.toString().contains('permission') ||
        error.toString().contains('PERMISSION_DENIED')) {
      return 'Access denied. Please contact support if this issue persists.';
    }

    // Handle timeout errors
    if (error.toString().contains('timeout') ||
        error.toString().contains('TimeoutException')) {
      return 'Request timed out. Please try again.';
    }

    // Generic fallback - don't show technical details
    return 'Something went wrong. Please try again.';
  }

  /// Handle Firebase Auth specific errors
  static String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'invalid-credential':
        return 'Invalid credentials. Please check your email and password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  /// Handle Firestore specific errors
  static String _getFirestoreErrorMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Access denied. You don\'t have permission to perform this action.';
      case 'unavailable':
        return 'Service is temporarily unavailable. Please try again later.';
      case 'deadline-exceeded':
        return 'Request took too long. Please try again.';
      case 'not-found':
        return 'The requested information could not be found.';
      case 'already-exists':
        return 'This item already exists.';
      case 'failed-precondition':
        return 'Operation cannot be completed. Please try again.';
      case 'aborted':
        return 'Operation was cancelled. Please try again.';
      case 'out-of-range':
        return 'Invalid request. Please check your input.';
      case 'unimplemented':
        return 'This feature is not available.';
      case 'internal':
        return 'An internal error occurred. Please try again later.';
      case 'data-loss':
        return 'Data error occurred. Please try again.';
      default:
        return 'Unable to save data. Please try again.';
    }
  }

  /// Handle Platform-specific errors (location, etc.)
  static String _getPlatformErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();

    if (errorStr.contains('location') || errorStr.contains('gps')) {
      return 'Location services are unavailable. Please enable location access in settings.';
    }

    if (errorStr.contains('permission')) {
      return 'Permission denied. Please enable required permissions in settings.';
    }

    return 'Service is currently unavailable. Please try again later.';
  }

  /// Get context-specific error messages for common operations
  static String getOperationErrorMessage(String operation, dynamic error) {
    final baseMessage = getErrorMessage(error);

    // Add operation context if needed
    switch (operation) {
      case 'complete_pickup':
        return 'Unable to complete pickup. $baseMessage';
      case 'save_donation':
        return 'Unable to save donation. $baseMessage';
      case 'load_data':
        return 'Unable to load data. $baseMessage';
      case 'update_profile':
        return 'Unable to update profile. $baseMessage';
      case 'delete_item':
        return 'Unable to delete item. $baseMessage';
      case 'logout':
        return 'Unable to sign out. $baseMessage';
      default:
        return baseMessage;
    }
  }
}

