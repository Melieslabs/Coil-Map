import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../domain/app_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseProvider));
});

/// Fetches the signed-in user's profile row (users table), or null if
/// signed out / row not yet created.
final currentAppUserProvider = FutureProvider<AppUser?>((ref) async {
  ref.watch(authStateProvider); // rebuild on sign-in/out
  final repo = ref.watch(authRepositoryProvider);
  return repo.fetchCurrentProfile();
});

class AuthRepository {
  final SupabaseClient _client;
  AuthRepository(this._client);

  Future<void> signUp({
    required String email,
    required String password,
    required UserRole role,
    required String fullName,
  }) async {
    final res = await _client.auth.signUp(email: email, password: password);
    final userId = res.user?.id;
    if (userId == null) {
      throw const AuthException('Signup did not return a user id.');
    }
    // Profile row insert — matches the RLS "users insert own" policy.
    await _client.from('users').insert({
      'id': userId,
      'email': email,
      'role': role.dbValue,
      'full_name': fullName,
    });
  }

  Future<void> signIn({required String email, required String password}) {
    return _client.auth
        .signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<AppUser?> fetchCurrentProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;
    final row =
        await _client.from('users').select().eq('id', userId).maybeSingle();
    if (row == null) return null;
    return AppUser.fromMap(row);
  }

  Future<void> updateFullName(String fullName) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AuthException('Not signed in.');
    }
    await _client.from('users').update({'full_name': fullName}).eq('id', userId);
  }
}