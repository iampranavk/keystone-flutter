import 'dart:async';
import 'dart:developer';

import 'package:keystone_flutter/features/profile/data/models/profile.dart';
import 'package:keystone_flutter/features/profile/data/models/profile_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and updates rows in `public.profiles`. Row level security makes
/// sure users can only touch their own row.
class ProfileRepository {
  new({required this._client, this._timeout = const Duration(seconds: 15)});

  static const _table = 'profiles';
  static const _columns = 'id, display_name';

  final SupabaseClient _client;
  final Duration _timeout;

  Future<Profile> fetchProfile(String userId) => _guard(() async {
    final row = await _client
        .from(_table)
        .select(_columns)
        .eq('id', userId)
        .single();
    return Profile.fromJson(row);
  });

  /// An empty or whitespace-only [displayName] clears the name.
  Future<Profile> updateDisplayName(String userId, String displayName) =>
      _guard(() async {
        final name = displayName.trim();
        final row = await _client
            .from(_table)
            .update({'display_name': name.isEmpty ? null : name})
            .eq('id', userId)
            .select(_columns)
            .single();
        return Profile.fromJson(row);
      });

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action().timeout(_timeout);
    } on PostgrestException catch (e) {
      throw ProfileFailure.server(e.message);
    } on TimeoutException {
      throw const ProfileFailure.timeout();
    } on Object catch (e, s) {
      log('ProfileRepository', error: e, stackTrace: s);
      throw const ProfileFailure.unexpected();
    }
  }
}
