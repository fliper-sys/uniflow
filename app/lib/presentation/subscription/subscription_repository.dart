import 'package:supabase_flutter/supabase_flutter.dart';

class Access {
  const Access({required this.hasAccess, this.trialEndsAt, this.paidUntil});

  final bool hasAccess;
  final DateTime? trialEndsAt;
  final DateTime? paidUntil;
}

abstract interface class SubscriptionRepository {
  Future<Access> access();

  /// Returns the payment page for a 1, 6 or 12 month plan.
  Future<Uri> checkout(int months);
}

class SupabaseSubscriptionRepository implements SubscriptionRepository {
  SupabaseSubscriptionRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Access> access() async {
    final rows = await _client.rpc<List<dynamic>>('my_access');
    final row = rows.first as Map<String, dynamic>;
    DateTime? date(String key) =>
        DateTime.tryParse(row[key] as String? ?? '')?.toLocal();
    return Access(
      hasAccess: row['has_access'] as bool,
      trialEndsAt: date('trial_ends_at'),
      paidUntil: date('paid_until'),
    );
  }

  @override
  Future<Uri> checkout(int months) async {
    final response = await _client.functions.invoke(
      'paystack-checkout',
      body: {'months': months},
    );
    return Uri.parse((response.data as Map<String, dynamic>)['url'] as String);
  }
}
