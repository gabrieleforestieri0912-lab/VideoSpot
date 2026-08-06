/// Domain user (extends Supabase auth.users + custom profile fields).
class AppUser {
  final String id;
  final String email;
  final String name;
  final String? avatarUrl;
  final String role; // 'free' | 'premium'
  final DateTime? subscriptionExpiry;
  final String? stripeCustomerId;
  final String? stripeSubscriptionId;
  final DateTime? currentPeriodEnd;

  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    this.avatarUrl,
    this.role = 'free',
    this.subscriptionExpiry,
    this.stripeCustomerId,
    this.stripeSubscriptionId,
    this.currentPeriodEnd,
  });

  bool get isPremium => role == 'premium';

  Map<String, dynamic> toRow() => {
        'id': id,
        'email': email,
        'name': name,
        'avatar': avatarUrl,
        'subscription_type': role,
        'subscription_expiry': subscriptionExpiry?.toIso8601String(),
        'stripe_customer_id': stripeCustomerId,
        'stripe_subscription_id': stripeSubscriptionId,
        'current_period_end': currentPeriodEnd?.toIso8601String(),
      };

  factory AppUser.fromRow(Map<String, dynamic> row) => AppUser(
        id: row['id'] as String,
        email: row['email'] as String,
        name: (row['name'] as String?) ?? 'User',
        avatarUrl: row['avatar'] as String?,
        role: (row['subscription_type'] as String?) ?? 'free',
        subscriptionExpiry: row['subscription_expiry'] != null
            ? DateTime.tryParse(row['subscription_expiry'] as String)
            : null,
        stripeCustomerId: row['stripe_customer_id'] as String?,
        stripeSubscriptionId: row['stripe_subscription_id'] as String?,
        currentPeriodEnd: row['current_period_end'] != null
            ? DateTime.tryParse(row['current_period_end'] as String)
            : null,
      );

  AppUser copyWith({
    String? email,
    String? name,
    String? avatarUrl,
    String? role,
    DateTime? subscriptionExpiry,
    String? stripeCustomerId,
    String? stripeSubscriptionId,
    DateTime? currentPeriodEnd,
  }) =>
      AppUser(
        id: id,
        email: email ?? this.email,
        name: name ?? this.name,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        role: role ?? this.role,
        subscriptionExpiry: subscriptionExpiry ?? this.subscriptionExpiry,
        stripeCustomerId: stripeCustomerId ?? this.stripeCustomerId,
        stripeSubscriptionId: stripeSubscriptionId ?? this.stripeSubscriptionId,
        currentPeriodEnd: currentPeriodEnd ?? this.currentPeriodEnd,
      );
}
