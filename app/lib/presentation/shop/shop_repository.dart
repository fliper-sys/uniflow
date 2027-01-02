import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../enrolment/enrolment_repository.dart';
import '../profile/avatar_storage.dart';

/// The school details a student gives before they can sell.
class Applicant {
  const Applicant({
    required this.fullName,
    required this.studentNumber,
    required this.department,
    required this.level,
    this.idCardUrl,
  });

  final String fullName;
  final String studentNumber;
  final String department;
  final String level;

  /// A short-lived link; ID cards are private.
  final String? idCardUrl;
}

/// A complaint about one side of an order, for admins to look into.
class Report {
  const Report({
    required this.id,
    required this.orderId,
    required this.aboutVendor,
    required this.reason,
    required this.createdAt,
    required this.vendorName,
    this.details,
    this.buyerName,
    this.buyerPhone,
    this.reporterName,
  });

  final String id;
  final String orderId;
  final bool aboutVendor;
  final String reason;
  final DateTime createdAt;
  final String vendorName;
  final String? details;
  final String? buyerName;
  final String? buyerPhone;
  final String? reporterName;
}

class Shop {
  const Shop({
    required this.id,
    required this.name,
    required this.status,
    this.bio,
    this.whatsapp,
    this.trialEndsAt,
    this.paidUntil,
    this.live = false,
    this.photoUrl,
    this.applicant,
    this.needsDetails = false,
  });

  final String id;
  final String name;
  final String status;
  final String? bio;
  final String? whatsapp;
  final DateTime? trialEndsAt;
  final DateTime? paidUntil;
  final bool live;
  final String? photoUrl;
  final Applicant? applicant;

  /// Still waiting for review, with no student details sent yet.
  final bool needsDetails;
}

class ShopProduct {
  const ShopProduct({
    this.id,
    required this.name,
    required this.category,
    required this.price,
    this.description,
    this.imageUrl,
    this.published = true,
    this.discount = 0,
    this.stock,
    this.inMarket = true,
    this.stockEdited = false,
    this.marketEdited = false,
    this.isService = false,
    this.duration,
    this.serviceEdited = false,
  });

  /// A service customers book, taking [duration] minutes.
  final bool isService;
  final int? duration;
  final bool serviceEdited;

  final String? id;
  final String name;
  final String category;
  final int price;
  final String? description;
  final String? imageUrl;
  final bool published;
  final int discount;

  /// Units left, or null when the vendor does not count them.
  final int? stock;

  /// Whether it appears on the market screen, or only on the shop page.
  final bool inMarket;

  /// Set when saving should change [stock] or [inMarket].
  final bool stockEdited;
  final bool marketEdited;
}

class Photo {
  const Photo(this.bytes, this.extension);

  final Uint8List bytes;

  /// jpg, png or webp.
  final String extension;
}

abstract interface class ShopRepository {
  Future<Shop?> myShop();
  Future<List<Option>> institutions();
  /// Sends or resends an application. [idCard] may be null to keep the one
  /// already sent.
  Future<void> apply(
    String? institutionId,
    String name,
    String bio,
    String whatsapp,
    Applicant details,
    Photo? idCard,
  );
  Future<void> setShopPhoto(Photo photo);
  Future<void> updateShop(String name, String bio, String whatsapp);
  Future<void> adjustStock(String productId, int change);
  Future<List<ShopProduct>> products(String shopId);
  Future<void> saveProduct(String shopId, ShopProduct product, Photo? photo);
  Future<void> deleteProduct(String productId);
  Future<Uri> checkout(int months);

  Future<bool> isAdmin();
  Future<List<Shop>> pendingShops();
  Future<void> review(String shopId, {required bool approve});
  Future<List<Report>> openReports();
  Future<void> closeReport(String reportId, {required bool dismissed});
}

class SupabaseShopRepository implements ShopRepository {
  SupabaseShopRepository(this._client, this._userId);

  final SupabaseClient _client;
  final String _userId;

  DateTime? _date(Object? value) =>
      DateTime.tryParse(value as String? ?? '')?.toLocal();

  @override
  Future<Shop?> myShop() async {
    final row = await _client
        .from('vendors')
        .select('id, name, bio, whatsapp, status')
        .eq('owner_id', _userId)
        .maybeSingle();
    if (row == null) return null;
    final billing = await _client.rpc<List<dynamic>>('my_shop_billing');
    final bill = billing.first as Map<String, dynamic>;
    final photo = await _shopPhotoPath();
    Applicant? applicant;
    var needsDetails = false;
    final status = row['status'] as String;
    if (status == 'pending' || status == 'rejected') {
      try {
        final id = row['id'] as String;
        applicant = (await _applicants([id]))[id];
        needsDetails = status == 'pending' && applicant == null;
      } catch (_) {
        // The database may not hold student details yet.
      }
    }
    return Shop(
      applicant: applicant,
      needsDetails: needsDetails,
      photoUrl: photo == null ? null : avatarUrl(_client, photo),
      id: row['id'] as String,
      name: row['name'] as String,
      status: row['status'] as String,
      bio: row['bio'] as String?,
      whatsapp: row['whatsapp'] as String?,
      trialEndsAt: _date(bill['trial_ends_at']),
      paidUntil: _date(bill['paid_until']),
      live: bill['live'] as bool? ?? false,
    );
  }

  Future<String?> _shopPhotoPath() async {
    try {
      final row = await _client
          .from('vendors')
          .select('photo_path')
          .eq('owner_id', _userId)
          .maybeSingle();
      return row?['photo_path'] as String?;
    } catch (_) {
      // The database may not have shop photos yet.
      return null;
    }
  }

  @override
  Future<void> setShopPhoto(Photo photo) async {
    final old = await _shopPhotoPath();
    final path = await uploadAvatar(_client, _userId, 'shop', photo);
    await _client.rpc<void>('set_my_shop_photo', params: {'photo': path});
    await removeAvatar(_client, old);
  }

  @override
  Future<List<Option>> institutions() async {
    final rows = await _client
        .from('institutions')
        .select('id, name')
        .inFilter('status', ['pilot', 'active'])
        .order('name', ascending: true);
    return [
      for (final row in rows)
        Option(row['id'] as String, row['name'] as String),
    ];
  }

  @override
  Future<void> apply(
    String? institutionId,
    String name,
    String bio,
    String whatsapp,
    Applicant details,
    Photo? idCard,
  ) async {
    final cards = _client.storage.from('student-ids');
    String? path;
    String? old;
    if (idCard != null) {
      final row = await _client
          .from('vendor_applicants')
          .select('id_card_path, vendors!inner(owner_id)')
          .eq('vendors.owner_id', _userId)
          .maybeSingle();
      old = row?['id_card_path'] as String?;
      path =
          '$_userId/id-${DateTime.now().microsecondsSinceEpoch}.${idCard.extension}';
      await cards.uploadBinary(
        path,
        idCard.bytes,
        fileOptions: FileOptions(
          contentType: idCard.extension == 'jpg'
              ? 'image/jpeg'
              : 'image/${idCard.extension}',
        ),
      );
    }
    await _client.rpc<void>(
      'apply_for_shop',
      params: {
        'institution': institutionId,
        'shop_name': name,
        'shop_bio': bio,
        'shop_whatsapp': whatsapp,
        'full_name': details.fullName,
        'student_number': details.studentNumber,
        'department': details.department,
        'level': details.level,
        'id_card': path,
      },
    );
    if (old != null) {
      try {
        await cards.remove([old]);
      } catch (_) {}
    }
  }

  /// Applicant details by shop, each with a link to view the ID card.
  Future<Map<String, Applicant>> _applicants(List<String> shopIds) async {
    final rows = await _client
        .from('vendor_applicants')
        .select()
        .inFilter('vendor_id', shopIds);
    final result = <String, Applicant>{};
    for (final row in rows) {
      String? url;
      try {
        url = await _client.storage
            .from('student-ids')
            .createSignedUrl(row['id_card_path'] as String, 3600);
      } catch (_) {}
      result[row['vendor_id'] as String] = Applicant(
        fullName: row['full_name'] as String,
        studentNumber: row['student_number'] as String,
        department: row['department'] as String,
        level: row['level'] as String,
        idCardUrl: url,
      );
    }
    return result;
  }

  @override
  Future<void> updateShop(String name, String bio, String whatsapp) async {
    await _client.rpc<void>(
      'update_my_shop',
      params: {'shop_name': name, 'shop_bio': bio, 'shop_whatsapp': whatsapp},
    );
  }

  @override
  Future<void> adjustStock(String productId, int change) async {
    await _client.rpc<void>(
      'adjust_stock',
      params: {'target': productId, 'change': change},
    );
  }

  /// Asked for separately, so products still load on a database without these.
  Future<Map<String, Map<String, dynamic>>> _extras(String shopId) async {
    for (final columns in const [
      'id, stock, in_market, is_service, duration_minutes',
      'id, stock, in_market',
    ]) {
      try {
        final rows = await _client
            .from('products')
            .select(columns)
            .eq('vendor_id', shopId);
        return {for (final row in rows) row['id'] as String: row};
      } catch (_) {
        // Try the older set of columns.
      }
    }
    return const {};
  }

  @override
  Future<List<ShopProduct>> products(String shopId) async {
    final extras = await _extras(shopId);
    final rows = await _client
        .from('products')
        .select('id, name, category, price_naira, description, image_url, status, discount_percent')
        .eq('vendor_id', shopId)
        .order('created_at', ascending: false);
    return [
      for (final row in rows)
        ShopProduct(
          id: row['id'] as String,
          name: row['name'] as String,
          category: row['category'] as String,
          price: row['price_naira'] as int,
          description: row['description'] as String?,
          imageUrl: row['image_url'] as String?,
          published: row['status'] == 'active',
          discount: row['discount_percent'] as int? ?? 0,
          stock: extras[row['id']]?['stock'] as int?,
          inMarket: extras[row['id']]?['in_market'] as bool? ?? true,
          isService: extras[row['id']]?['is_service'] as bool? ?? false,
          duration: extras[row['id']]?['duration_minutes'] as int?,
        ),
    ];
  }

  @override
  Future<void> saveProduct(
    String shopId,
    ShopProduct product,
    Photo? photo,
  ) async {
    var imageUrl = product.imageUrl;
    if (photo != null) {
      final path =
          '$_userId/${DateTime.now().microsecondsSinceEpoch}.${photo.extension}';
      final bucket = _client.storage.from('product-photos');
      await bucket.uploadBinary(
        path,
        photo.bytes,
        fileOptions: FileOptions(
          contentType: photo.extension == 'jpg'
              ? 'image/jpeg'
              : 'image/${photo.extension}',
        ),
      );
      imageUrl = bucket.getPublicUrl(path);
    }
    final values = {
      'vendor_id': shopId,
      'name': product.name,
      'category': product.category,
      'price_naira': product.price,
      'discount_percent': product.discount,
      'description': product.description,
      'image_url': imageUrl,
      'status': product.published ? 'active' : 'draft',
      if (product.stockEdited) 'stock': product.stock,
      if (product.marketEdited) 'in_market': product.inMarket,
      if (product.serviceEdited) ...{
        'is_service': product.isService,
        'duration_minutes': product.isService ? product.duration : null,
      },
    };
    final id = product.id;
    if (id == null) {
      await _client.from('products').insert(values);
    } else {
      await _client
          .from('products')
          .update(values)
          .eq('id', id)
          .select('id')
          .single();
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _client.from('products').delete().eq('id', productId);
  }

  @override
  Future<Uri> checkout(int months) async {
    final response = await _client.functions.invoke(
      'paystack-checkout',
      body: {'kind': 'shop', 'months': months},
    );
    return Uri.parse((response.data as Map<String, dynamic>)['url'] as String);
  }

  @override
  Future<bool> isAdmin() async {
    final rows = await _client
        .from('institution_memberships')
        .select('id')
        .eq('user_id', _userId)
        .eq('status', 'approved')
        .inFilter('role', ['institution_admin', 'platform_admin'])
        .limit(1);
    return rows.isNotEmpty;
  }

  @override
  Future<List<Shop>> pendingShops() async {
    final rows = await _client
        .from('vendors')
        .select('id, name, bio, whatsapp, status')
        .eq('status', 'pending')
        .order('created_at', ascending: true);
    final applicants = await _applicants([
      for (final row in rows) row['id'] as String,
    ]);
    return [
      for (final row in rows)
        Shop(
          id: row['id'] as String,
          name: row['name'] as String,
          status: row['status'] as String,
          bio: row['bio'] as String?,
          whatsapp: row['whatsapp'] as String?,
          applicant: applicants[row['id']],
        ),
    ];
  }

  @override
  Future<void> review(String shopId, {required bool approve}) async {
    await _client
        .from('vendors')
        .update({'status': approve ? 'approved' : 'rejected'})
        .eq('id', shopId)
        .eq('status', 'pending')
        .select('id')
        .single();
  }

  @override
  Future<List<Report>> openReports() async {
    final rows = await _client.rpc<List<dynamic>>('pending_reports');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        Report(
          id: row['id'] as String,
          orderId: row['order_id'] as String,
          aboutVendor: row['about'] == 'vendor',
          reason: row['reason'] as String,
          createdAt: _date(row['created_at'])!,
          vendorName: row['vendor_name'] as String,
          details: row['details'] as String?,
          buyerName: row['buyer_name'] as String?,
          buyerPhone: row['buyer_phone'] as String?,
          reporterName: row['reporter_name'] as String?,
        ),
    ];
  }

  @override
  Future<void> closeReport(String reportId, {required bool dismissed}) async {
    await _client.rpc<void>(
      'close_report',
      params: {
        'target': reportId,
        'outcome': dismissed ? 'dismissed' : 'resolved',
      },
    );
  }
}
