import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/subscription_plan.dart';
import '../services/supabase_service.dart';
import 'auth_provider.dart';
import 'supabase_provider.dart';

final subscriptionProvider =
    AsyncNotifierProvider<SubscriptionController, List<SubscriptionPlan>>(
        SubscriptionController.new);

class SubscriptionController extends AsyncNotifier<List<SubscriptionPlan>> {
  // Reassignable: `build()` re-runs when the user changes.
  late SupabaseService _supabase;

  @override
  Future<List<SubscriptionPlan>> build() async {
    _supabase = ref.watch(supabaseServiceProvider);
    // Plans are protected by RLS, so wait for an authenticated user and
    // reload when the account changes.
    final user = await ref.watch(currentUserProvider.future);
    if (user == null) return const [];
    return _supabase.fetchPlans();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final list = await _supabase.fetchPlans();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
