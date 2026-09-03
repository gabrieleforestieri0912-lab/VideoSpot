import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Handles Stripe checkout sessions via Supabase Edge Functions.
class StripeService {
  final SupabaseClient _supabase;

  StripeService(this._supabase);

  /// Creates a Stripe Checkout Session and returns the URL to redirect to.
  ///
  /// [priceId] — Stripe Price ID (e.g. `price_xxx` for monthly/yearly plan).
  /// [userId]  — Supabase auth user ID.
  Future<String> createCheckoutSession({
    required String priceId,
    required String userId,
  }) async {
    final response = await _supabase.functions.invoke(
      'stripe-checkout',
      body: {
        'price_id': priceId,
        'user_id': userId,
      },
    );

    if (response.status != 200) {
      final error = response.data?['error'] ?? 'Unknown error';
      throw Exception('Checkout session failed: $error');
    }

    final url = response.data['url'] as String?;
    if (url == null || url.isEmpty) {
      throw Exception('No checkout URL returned');
    }

    return url;
  }

  /// Opens the Stripe Checkout page in the device browser.
  Future<void> openCheckout({
    required String priceId,
    required String userId,
  }) async {
    final url = await createCheckoutSession(
      priceId: priceId,
      userId: userId,
    );

    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not launch Stripe checkout');
    }
  }

  /// Refreshes the user profile from Supabase to check updated subscription.
  /// Call this after returning from checkout (e.g. on app resume).
  Future<bool> checkSubscriptionStatus(String userId) async {
    try {
      final {data, error} = await _supabase
          .from('users')
          .select('subscription_type')
          .eq('id', userId)
          .single();

      if (error != null) return false;
      return data['subscription_type'] == 'premium';
    } catch (_) {
      return false;
    }
  }
}

/// Well-known Stripe Price IDs for VideoSpot plans.
///
/// These MUST match the prices created in your Stripe Dashboard.
/// Replace the placeholder values with your actual Price IDs.
class StripePrices {
  StripePrices._();

  static const String monthly = 'price_MONTHLY_PLACEHOLDER';
  static const String yearly = 'price_YEARLY_PLACEHOLDER';
}
