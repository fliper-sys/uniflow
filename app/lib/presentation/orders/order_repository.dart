import 'package:supabase_flutter/supabase_flutter.dart';

class DeliveryZone {
  const DeliveryZone({
    required this.id,
    required this.name,
    required this.fee,
    required this.etaHours,
  });

  final String id;
  final String name;
  final int fee;
  final int etaHours;
}

class OrderLine {
  const OrderLine(this.name, this.unitPrice, this.quantity, [this.productId]);

  final String name;
  final int unitPrice;
  final int quantity;

  /// Null once the vendor has removed the product.
  final String? productId;
}

class Order {
  const Order({
    required this.id,
    required this.vendorName,
    required this.zoneName,
    required this.etaHours,
    required this.deliveryFee,
    required this.itemsTotal,
    required this.address,
    required this.phone,
    required this.status,
    required this.placedAt,
    required this.lines,
    this.vendorWhatsapp,
    this.acceptedAt,
    this.sentAt,
    this.closedAt,
    this.payBefore = false,
    this.payDetails,
    this.buyerPaidAt,
    this.paymentConfirmedAt,
  });

  final String id;
  final String vendorName;
  final String zoneName;
  final int etaHours;
  final int deliveryFee;
  final int itemsTotal;
  final String address;
  final String phone;
  final String status;
  final DateTime placedAt;
  final List<OrderLine> lines;
  final String? vendorWhatsapp;
  final DateTime? acceptedAt;
  final DateTime? sentAt;
  final DateTime? closedAt;
  final bool payBefore;
  final String? payDetails;
  final DateTime? buyerPaidAt;
  final DateTime? paymentConfirmedAt;

  int get total => itemsTotal + deliveryFee;

  /// Counted from acceptance, or from placing until the vendor accepts.
  DateTime get expectedBy =>
      (acceptedAt ?? placedAt).add(Duration(hours: etaHours));
}

abstract interface class OrderRepository {
  Future<List<DeliveryZone>> zones(String vendorId);
  Future<void> addZone(String vendorId, String name, int fee, int etaHours);
  Future<void> deleteZone(String zoneId);
  Future<void> place({
    required String zoneId,
    required Map<String, int> quantities,
    required String address,
    required String phone,
    bool payBefore = false,
  });

  /// The mode is on_delivery, before or both. Details come back to the owner only.
  Future<(String, String?)> paymentSettings(String vendorId);
  Future<void> setPayment(String mode, String details);
  Future<void> markPaid(String orderId);
  Future<void> confirmPayment(String orderId);

  /// The student's purchases, or one shop's sales when [shopId] is given.
  Future<List<Order>> orders({String? shopId, int limit = 100});
  Future<void> setStatus(String orderId, String status);

  /// Reports the other side of an order to the institution's admins.
  Future<void> report(String orderId, String reason, String details);

  /// Orders this user has already reported.
  Future<Set<String>> reportedOrders();
}

class SupabaseOrderRepository implements OrderRepository {
  SupabaseOrderRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  @override
  Future<List<DeliveryZone>> zones(String vendorId) async {
    final rows = await _client
        .from('delivery_zones')
        .select('id, name, fee_naira, eta_hours')
        .eq('vendor_id', vendorId)
        .order('fee_naira', ascending: true);
    return [
      for (final row in rows)
        DeliveryZone(
          id: row['id'] as String,
          name: row['name'] as String,
          fee: row['fee_naira'] as int,
          etaHours: row['eta_hours'] as int,
        ),
    ];
  }

  @override
  Future<void> addZone(
    String vendorId,
    String name,
    int fee,
    int etaHours,
  ) async {
    await _client.from('delivery_zones').insert({
      'vendor_id': vendorId,
      'name': name,
      'fee_naira': fee,
      'eta_hours': etaHours,
    });
  }

  @override
  Future<void> deleteZone(String zoneId) async {
    await _client.from('delivery_zones').delete().eq('id', zoneId);
  }

  @override
  Future<void> place({
    required String zoneId,
    required Map<String, int> quantities,
    required String address,
    required String phone,
    bool payBefore = false,
  }) async {
    await _client.rpc<dynamic>(
      'place_order',
      params: {
        'zone': zoneId,
        'items': [
          for (final entry in quantities.entries)
            {'product_id': entry.key, 'quantity': entry.value},
        ],
        'delivery_address': address,
        'contact_phone': phone,
        'method': payBefore ? 'before' : 'on_delivery',
      },
    );
  }

  @override
  Future<List<Order>> orders({String? shopId, int limit = 100}) async {
    final rows = await _client
        .from('orders')
        .select('*, order_items(product_id, name, unit_price, quantity)')
        .eq(shopId == null ? 'buyer_id' : 'vendor_id', shopId ?? _userId)
        .order('placed_at', ascending: false)
        .limit(limit);
    DateTime? date(Object? value) =>
        DateTime.tryParse(value as String? ?? '')?.toLocal();
    return [
      for (final row in rows)
        Order(
          id: row['id'] as String,
          vendorName: row['vendor_name'] as String,
          vendorWhatsapp: row['vendor_whatsapp'] as String?,
          zoneName: row['zone_name'] as String,
          etaHours: row['eta_hours'] as int,
          deliveryFee: row['delivery_fee'] as int,
          itemsTotal: row['items_total'] as int,
          address: row['address'] as String,
          phone: row['phone'] as String,
          status: row['status'] as String,
          placedAt: date(row['placed_at'])!,
          acceptedAt: date(row['accepted_at']),
          sentAt: date(row['sent_at']),
          closedAt: date(row['closed_at']),
          payBefore: row['payment_method'] == 'before',
          payDetails: row['pay_details'] as String?,
          buyerPaidAt: date(row['buyer_paid_at']),
          paymentConfirmedAt: date(row['payment_confirmed_at']),
          lines: [
            for (final item in row['order_items'] as List<dynamic>)
              OrderLine(
                (item as Map<String, dynamic>)['name'] as String,
                item['unit_price'] as int,
                item['quantity'] as int,
                item['product_id'] as String?,
              ),
          ],
        ),
    ];
  }

  @override
  Future<(String, String?)> paymentSettings(String vendorId) async {
    final shop = await _client
        .from('vendors')
        .select('payment_mode')
        .eq('id', vendorId)
        .single();
    final pay = await _client
        .from('vendor_pay_details')
        .select('details')
        .eq('vendor_id', vendorId)
        .maybeSingle();
    return (shop['payment_mode'] as String, pay?['details'] as String?);
  }

  @override
  Future<void> setPayment(String mode, String details) async {
    await _client.rpc<void>(
      'set_payment_options',
      params: {'mode': mode, 'pay_to': details},
    );
  }

  @override
  Future<void> markPaid(String orderId) async {
    await _client.rpc<void>('mark_order_paid', params: {'target': orderId});
  }

  @override
  Future<void> confirmPayment(String orderId) async {
    await _client.rpc<void>(
      'confirm_order_payment',
      params: {'target': orderId},
    );
  }

  @override
  Future<void> setStatus(String orderId, String status) async {
    await _client.rpc<void>(
      'set_order_status',
      params: {'target': orderId, 'new_status': status},
    );
  }

  @override
  Future<void> report(String orderId, String reason, String details) async {
    await _client.rpc<void>(
      'report_order',
      params: {'target': orderId, 'reason': reason, 'details': details},
    );
  }

  @override
  Future<Set<String>> reportedOrders() async {
    final rows = await _client
        .from('reports')
        .select('order_id')
        .eq('reporter_id', _userId);
    return {for (final row in rows) row['order_id'] as String};
  }
}
