import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/store_profile.dart';

class UserProfileService {
  UserProfileService._();
  static final instance = UserProfileService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<StoreProfile?> fetchCurrentProfile() async {
    final user = _db.auth.currentUser;
    if (user == null) return null;

    final row = await _db
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (row == null) return null;
    return StoreProfile.fromJson(row);
  }
}
