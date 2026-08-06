import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import 'supabase_provider.dart';

/// Holds the *current* authenticated profile (the row in the `users` table).
/// `null` means either a guest or a state where the auth claim is present but
/// the profile hasn't been fetched yet.
final currentUserProvider =
    AsyncNotifierProvider<CurrentUserController, AppUser?>(
        CurrentUserController.new);

class CurrentUserController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final supabase = ref.watch(supabaseServiceProvider);
    final session = await supabase.currentSession();
    if (session == null) return null;

    final user = await supabase.fetchUserProfile(session.user.id);
    return user;
  }

  Future<void> signIn(String email, String password) async {
    try {
      final supabase = ref.read(supabaseServiceProvider);
      await supabase.signIn(email, password);
      // ref.invalidateSelf() triggers a rebuild that emits ONE loading->data
      // transition. Don't double-set state here.
      ref.invalidateSelf();
      await future;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final supabase = ref.read(supabaseServiceProvider);
      final res = await supabase.signUp(
        email: email,
        password: password,
        name: name,
      );
      final authUser = res.user;
      if (authUser != null) {
        await supabase.ensureUserProfile(
          id: authUser.id,
          email: authUser.email ?? email,
          name: name,
        );
      }
      ref.invalidateSelf();
      await future;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> signOut() async {
    await ref.read(supabaseServiceProvider).signOut();
    ref.invalidateSelf();
    state = const AsyncValue.data(null);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    state = AsyncValue.data(await future);
  }
}
