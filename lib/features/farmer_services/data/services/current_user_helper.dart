import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/errors/exceptions.dart';
import 'package:wua_mobile/features/authentication/data/datasources/auth_local_datasource.dart';
import 'package:wua_mobile/features/authentication/domain/entities/user_entity.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:wua_mobile/features/authentication/presentation/bloc/auth_state.dart';

/// Safely resolves the current authenticated [UserEntity] from an ancestor
/// [AuthBloc] if present, or falls back to [AuthLocalDataSource.getCachedUser].
Future<UserEntity?> resolveCurrentUser(BuildContext context) async {
  try {
    final authState = context.read<AuthBloc>().state;
    if (authState is AuthAuthenticated) {
      return authState.user;
    }
  } catch (_) {
    // No AuthBloc provider above this pushed route — fall back to local cache.
  }

  if (sl.isRegistered<AuthLocalDataSource>()) {
    try {
      final cached = await sl<AuthLocalDataSource>().getCachedUser();
      return cached.toEntity();
    } catch (_) {}
  }
  return null;
}

/// Resolves the `society_farmer` member ID without accidentally treating
/// `security_user.id` as a farmer member ID when `refTable` is not a farmer.
int? resolveFarmerMemberId(UserEntity? user) {
  if (user == null) return null;
  if (user.refTableId != null &&
      user.refTableId! > 0 &&
      (user.refTable == null || user.refTable == 'society_farmer')) {
    return user.refTableId;
  }
  return null;
}

/// Extracts a clean, user-facing message from [error].
String formatServiceError(Object error, String fallback) {
  if (error is UnauthorizedException) {
    return error.message.isNotEmpty ? error.message : fallback;
  }
  if (error is NetworkException) {
    return error.message.isNotEmpty ? error.message : fallback;
  }
  if (error is TimeoutException) {
    return error.message.isNotEmpty ? error.message : fallback;
  }
  if (error is ServerException) {
    return error.message.isNotEmpty ? error.message : fallback;
  }
  return fallback;
}
