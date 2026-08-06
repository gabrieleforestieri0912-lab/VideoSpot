class SubscriptionPlan {
  final String id;
  final String name;
  final double price;
  final String currency;
  final String interval; // 'month', 'year'
  final List<String> features;
  final bool highlight;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.price,
    required this.currency,
    required this.interval,
    required this.features,
    this.highlight = false,
  });

  factory SubscriptionPlan.fromRow(Map<String, dynamic> row) {
    final name = row['name'] as String? ?? 'Plan';
    return SubscriptionPlan(
      id: row['id'] as String,
      name: name,
      price: (row['price'] as num?)?.toDouble() ?? 0,
      currency: (row['currency'] as String?) ?? 'EUR',
      interval: (row['interval'] as String?) ?? 'month',
      features:
          ((row['features'] as List?) ?? const []).map((e) => e.toString()).toList(),
      highlight: name.toLowerCase().contains('premium'),
    );
  }

  String get displayPrice {
    if (price == 0) return 'Free';
    final symbol = switch (currency.toUpperCase()) {
      'EUR' => '€',
      'USD' => r'$',
      'GBP' => '£',
      _ => '$currency ',
    };
    final fixed = price.toStringAsFixed(2);
    return '$symbol$fixed / $interval';
  }
}
