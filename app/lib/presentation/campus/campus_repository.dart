import 'package:supabase_flutter/supabase_flutter.dart';

import '../shop/shop_repository.dart' show Photo;

const jobKinds = ['Part-time', 'Internship', 'Full-time', 'Gig', 'Volunteer'];

DateTime? _time(Object? value) =>
    value == null ? null : DateTime.parse(value as String).toLocal();

class Job {
  const Job({
    required this.title,
    required this.organisation,
    required this.kind,
    required this.location,
    required this.description,
    required this.deadline,
    this.id = '',
    this.institutionId = '',
    this.posterId = '',
    this.pay,
    this.requirements,
    this.status = 'pending',
  });

  final String id;
  final String institutionId;
  final String posterId;
  final String title;
  final String organisation;
  final String kind;
  final String location;
  final String? pay;
  final String description;
  final String? requirements;
  final DateTime deadline;

  /// pending, approved, rejected or closed.
  final String status;

  /// Applications are taken until the end of the deadline day.
  bool isOpen(DateTime now) =>
      status == 'approved' &&
      !DateTime(now.year, now.month, now.day).isAfter(deadline);
}

class JobApplication {
  const JobApplication({
    required this.fullName,
    required this.phone,
    required this.email,
    required this.course,
    required this.level,
    required this.about,
    this.id = '',
    this.jobId = '',
    this.experience,
    this.link,
    this.status = 'submitted',
    this.jobTitle,
  });

  final String id;
  final String jobId;
  final String fullName;
  final String phone;
  final String email;
  final String course;
  final String level;
  final String about;
  final String? experience;
  final String? link;

  /// submitted, shortlisted, accepted or declined.
  final String status;
  final String? jobTitle;
}

class Booking {
  const Booking({
    required this.id,
    required this.serviceName,
    required this.vendorName,
    required this.price,
    required this.startsAt,
    required this.endsAt,
    required this.phone,
    required this.status,
    this.note,
  });

  final String id;
  final String serviceName;
  final String vendorName;
  final int price;
  final DateTime startsAt;
  final DateTime endsAt;
  final String phone;
  final String? note;

  /// requested, confirmed, declined, cancelled or completed.
  final String status;
}

class Hours {
  const Hours({
    this.days = const [1, 2, 3, 4, 5, 6],
    this.opens = 540,
    this.closes = 1080,
  });

  /// 1 is Monday.
  final List<int> days;

  /// Minutes after midnight.
  final int opens;
  final int closes;

  /// Start times on [day] that are still ahead, fit before closing and do not
  /// clash with anything in [busy].
  List<DateTime> slots(
    DateTime day,
    int minutes,
    List<(DateTime, DateTime)> busy,
    DateTime now,
  ) {
    if (!days.contains(day.weekday)) return const [];
    final step = minutes < 60 ? minutes : 60;
    return [
      for (var at = opens; at + minutes <= closes; at += step)
        DateTime(day.year, day.month, day.day, at ~/ 60, at % 60),
    ].where((start) {
      final end = start.add(Duration(minutes: minutes));
      return start.isAfter(now) &&
          !busy.any((b) => b.$1.isBefore(end) && b.$2.isAfter(start));
    }).toList();
  }
}

/// A student registered to carry orders.
class Deliverer {
  const Deliverer({
    required this.fullName,
    required this.phone,
    required this.studentNumber,
    required this.department,
    required this.level,
    required this.fee,
    required this.areas,
    this.userId = '',
    this.available = true,
    this.status = 'pending',
    this.idCardUrl,
    this.pickup,
  });

  final String userId;
  final String fullName;
  final String phone;
  final String studentNumber;
  final String department;
  final String level;
  final int fee;
  final String areas;
  final bool available;
  final String status;
  final String? idCardUrl;

  /// The vendor's usual collection point, when choosing for an order.
  final String? pickup;
}

/// A delivery as the person carrying it sees it: no prices, no payments.
class DeliveryJob {
  const DeliveryJob({
    required this.id,
    required this.status,
    required this.fee,
    required this.pickup,
    required this.dropoff,
    required this.vendorName,
    required this.items,
    this.vendorPhone,
    this.buyerPhone,
  });

  final String id;
  final String status;
  final int fee;
  final String pickup;
  final String dropoff;
  final String vendorName;
  final String items;

  /// Only while the job is accepted or collected.
  final String? vendorPhone;
  final String? buyerPhone;
}

/// The delivery of an order, as its buyer or vendor sees it.
class OrderDelivery {
  const OrderDelivery({
    required this.id,
    required this.orderId,
    required this.status,
    required this.fee,
    required this.delivererName,
    required this.mine,
    this.delivererPhone,
  });

  final String id;
  final String orderId;
  final String status;
  final int fee;
  final String delivererName;
  final String? delivererPhone;

  /// Whether the signed-in user asked for it, and so pays the fee.
  final bool mine;

  bool get active =>
      status == 'requested' || status == 'accepted' || status == 'collected';
}

/// How many things need the user.
class Attention {
  const Attention({
    this.shop = 0,
    this.purchases = 0,
    this.deliveries = 0,
    this.career = 0,
  });

  final int shop;
  final int purchases;
  final int deliveries;
  final int career;

  int get market => shop + purchases + deliveries;
}

/// Jobs, bookings and deliveries.
abstract interface class CampusRepository {
  String get userId;
  Future<bool> isAdmin();
  Future<List<(String, String)>> institutions();

  Future<List<Job>> jobs();
  Future<void> postJob(Job job);
  Future<void> closeJob(String jobId);
  Future<void> reviewJob(String jobId, {required bool approve});

  /// The signed-in user's applications.
  Future<List<JobApplication>> myApplications();
  Future<List<JobApplication>> applicants(String jobId);
  Future<void> apply(String jobId, JobApplication application);
  Future<void> answerApplication(String applicationId, String answer);

  Future<Hours> hours(String vendorId);
  Future<void> setHours(Hours hours);

  /// Where deliverers usually collect from this vendor.
  Future<void> setPickupSpot(String spot);
  Future<List<(DateTime, DateTime)>> busyTimes(String vendorId, DateTime day);
  Future<void> book(
    String productId,
    DateTime start,
    String phone,
    String note,
  );

  /// Bookings made by this user, or received by [vendorId].
  Future<List<Booking>> bookings({String? vendorId});
  Future<void> setBookingStatus(String bookingId, String status);

  Future<Deliverer?> myDeliverer();
  Future<void> applyAsDeliverer(
    String institutionId,
    Deliverer details,
    Photo idCard,
  );
  Future<void> updateDeliverer(int fee, String areas, bool available);
  Future<List<Deliverer>> pendingDeliverers();
  Future<void> reviewDeliverer(String userId, {required bool approve});
  Future<List<Deliverer>> availableDeliverers(String orderId);
  Future<void> requestDelivery(String orderId, String userId, String pickup);
  Future<List<DeliveryJob>> deliveryJobs();
  Future<List<OrderDelivery>> orderDeliveries();
  Future<void> setDeliveryStatus(String deliveryId, String status);

  Future<Attention> attention(DateTime ordersSeen, DateTime careerSeen);
}

class SupabaseCampusRepository implements CampusRepository {
  SupabaseCampusRepository(this._client);

  final SupabaseClient _client;

  @override
  String get userId => _client.auth.currentUser!.id;

  @override
  Future<bool> isAdmin() async =>
      await _client.rpc<bool>('is_any_admin');

  @override
  Future<List<(String, String)>> institutions() async {
    final rows = await _client
        .from('institutions')
        .select('id, name')
        .order('name', ascending: true);
    return [for (final r in rows) (r['id'] as String, r['name'] as String)];
  }

  @override
  Future<List<Job>> jobs() async {
    final rows = await _client
        .from('jobs')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return [
      for (final row in rows)
        Job(
          id: row['id'] as String,
          institutionId: row['institution_id'] as String,
          posterId: row['poster_id'] as String,
          title: row['title'] as String,
          organisation: row['organisation'] as String,
          kind: row['kind'] as String,
          location: row['location'] as String,
          pay: row['pay'] as String?,
          description: row['description'] as String,
          requirements: row['requirements'] as String?,
          deadline: DateTime.parse(row['deadline'] as String),
          status: row['status'] as String,
        ),
    ];
  }

  @override
  Future<void> postJob(Job job) async {
    final day = job.deadline;
    await _client.from('jobs').insert({
      'institution_id': job.institutionId,
      'title': job.title,
      'organisation': job.organisation,
      'kind': job.kind,
      'location': job.location,
      'pay': job.pay,
      'description': job.description,
      'requirements': job.requirements,
      'deadline':
          '${day.year}-${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}',
    });
  }

  @override
  Future<void> closeJob(String jobId) async {
    await _client.rpc<void>('close_job', params: {'target': jobId});
  }

  @override
  Future<void> reviewJob(String jobId, {required bool approve}) async {
    await _client
        .from('jobs')
        .update({'status': approve ? 'approved' : 'rejected'})
        .eq('id', jobId);
  }

  JobApplication _application(Map<String, dynamic> row) => JobApplication(
    id: row['id'] as String,
    jobId: row['job_id'] as String,
    fullName: row['full_name'] as String,
    phone: row['phone'] as String,
    email: row['email'] as String,
    course: row['course'] as String,
    level: row['level'] as String,
    about: row['about'] as String,
    experience: row['experience'] as String?,
    link: row['link'] as String?,
    status: row['status'] as String,
    jobTitle: (row['jobs'] as Map<String, dynamic>?)?['title'] as String?,
  );

  @override
  Future<List<JobApplication>> myApplications() async {
    final rows = await _client
        .from('job_applications')
        .select('*, jobs(title)')
        .eq('applicant_id', userId)
        .order('created_at', ascending: false);
    return rows.map(_application).toList();
  }

  @override
  Future<List<JobApplication>> applicants(String jobId) async {
    final rows = await _client
        .from('job_applications')
        .select()
        .eq('job_id', jobId)
        .order('created_at', ascending: true);
    return rows.map(_application).toList();
  }

  @override
  Future<void> apply(String jobId, JobApplication application) async {
    await _client.from('job_applications').insert({
      'job_id': jobId,
      'full_name': application.fullName,
      'phone': application.phone,
      'email': application.email,
      'course': application.course,
      'level': application.level,
      'about': application.about,
      'experience': application.experience,
      'link': application.link,
    });
  }

  @override
  Future<void> answerApplication(String applicationId, String answer) async {
    await _client.rpc<void>(
      'answer_application',
      params: {'target': applicationId, 'answer': answer},
    );
  }

  @override
  Future<Hours> hours(String vendorId) async {
    final row = await _client
        .from('vendors')
        .select('work_days, opens_at, closes_at')
        .eq('id', vendorId)
        .single();
    return Hours(
      days: (row['work_days'] as List).cast<int>(),
      opens: row['opens_at'] as int,
      closes: row['closes_at'] as int,
    );
  }

  @override
  Future<void> setHours(Hours hours) async {
    await _client.rpc<void>(
      'set_shop_hours',
      params: {
        'days': hours.days,
        'opens': hours.opens,
        'closes': hours.closes,
      },
    );
  }

  @override
  Future<void> setPickupSpot(String spot) async {
    await _client.rpc<void>('set_pickup_spot', params: {'spot': spot});
  }

  @override
  Future<List<(DateTime, DateTime)>> busyTimes(
    String vendorId,
    DateTime day,
  ) async {
    final rows = await _client.rpc<List<dynamic>>(
      'busy_times',
      params: {
        'shop': vendorId,
        'day': DateTime(day.year, day.month, day.day)
            .toIso8601String()
            .substring(0, 10),
      },
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        (_time(row['starts_at'])!, _time(row['ends_at'])!),
    ];
  }

  @override
  Future<void> book(
    String productId,
    DateTime start,
    String phone,
    String note,
  ) async {
    await _client.rpc<dynamic>(
      'book_service',
      params: {
        'service': productId,
        'start_time': start.toUtc().toIso8601String(),
        'contact_phone': phone,
        'note': note,
      },
    );
  }

  @override
  Future<List<Booking>> bookings({String? vendorId}) async {
    var query = _client.from('bookings').select();
    query = vendorId == null
        ? query.eq('customer_id', userId)
        : query.eq('vendor_id', vendorId);
    final rows = await query.order('starts_at', ascending: false).limit(100);
    return [
      for (final row in rows)
        Booking(
          id: row['id'] as String,
          serviceName: row['service_name'] as String,
          vendorName: row['vendor_name'] as String,
          price: row['price'] as int,
          startsAt: _time(row['starts_at'])!,
          endsAt: _time(row['ends_at'])!,
          phone: row['phone'] as String,
          note: row['note'] as String?,
          status: row['status'] as String,
        ),
    ];
  }

  @override
  Future<void> setBookingStatus(String bookingId, String status) async {
    await _client.rpc<void>(
      'set_booking_status',
      params: {'target': bookingId, 'new_status': status},
    );
  }

  Deliverer _deliverer(Map<String, dynamic> row, {String? idCardUrl}) =>
      Deliverer(
        userId: row['user_id'] as String,
        fullName: row['full_name'] as String,
        phone: row['phone'] as String,
        studentNumber: row['student_number'] as String,
        department: row['department'] as String,
        level: row['level'] as String,
        fee: row['fee'] as int,
        areas: row['areas'] as String,
        available: row['available'] as bool,
        status: row['status'] as String,
        idCardUrl: idCardUrl,
      );

  @override
  Future<Deliverer?> myDeliverer() async {
    final row = await _client
        .from('deliverers')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return row == null ? null : _deliverer(row);
  }

  @override
  Future<void> applyAsDeliverer(
    String institutionId,
    Deliverer details,
    Photo idCard,
  ) async {
    final path =
        '$userId/rider-${DateTime.now().microsecondsSinceEpoch}.'
        '${idCard.extension}';
    final cards = _client.storage.from('student-ids');
    await cards.uploadBinary(
      path,
      idCard.bytes,
      fileOptions: FileOptions(
        contentType: idCard.extension == 'jpg'
            ? 'image/jpeg'
            : 'image/${idCard.extension}',
      ),
    );
    await _client.rpc<void>(
      'apply_as_deliverer',
      params: {
        'institution': institutionId,
        'full_name': details.fullName,
        'phone': details.phone,
        'student_number': details.studentNumber,
        'department': details.department,
        'level': details.level,
        'fee': details.fee,
        'areas': details.areas,
        'id_card': path,
      },
    );
  }

  @override
  Future<void> updateDeliverer(int fee, String areas, bool available) async {
    await _client.rpc<void>(
      'update_delivery_profile',
      params: {'new_fee': fee, 'new_areas': areas, 'is_available': available},
    );
  }

  @override
  Future<List<Deliverer>> pendingDeliverers() async {
    final rows = await _client
        .from('deliverers')
        .select()
        .eq('status', 'pending')
        .neq('user_id', userId)
        .order('created_at', ascending: true);
    final result = <Deliverer>[];
    for (final row in rows) {
      String? url;
      try {
        url = await _client.storage
            .from('student-ids')
            .createSignedUrl(row['id_card_path'] as String, 3600);
      } catch (_) {}
      result.add(_deliverer(row, idCardUrl: url));
    }
    return result;
  }

  @override
  Future<void> reviewDeliverer(String userId, {required bool approve}) async {
    await _client
        .from('deliverers')
        .update({'status': approve ? 'approved' : 'rejected'})
        .eq('user_id', userId);
  }

  @override
  Future<List<Deliverer>> availableDeliverers(String orderId) async {
    final rows = await _client.rpc<List<dynamic>>(
      'available_deliverers',
      params: {'target': orderId},
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        Deliverer(
          userId: row['user_id'] as String,
          fullName: row['full_name'] as String,
          fee: row['fee'] as int,
          areas: row['areas'] as String,
          pickup: row['pickup'] as String?,
          phone: '',
          studentNumber: '',
          department: '',
          level: '',
        ),
    ];
  }

  @override
  Future<void> requestDelivery(
    String orderId,
    String userId,
    String pickup,
  ) async {
    await _client.rpc<void>(
      'request_delivery',
      params: {'target': orderId, 'deliverer': userId, 'pickup': pickup},
    );
  }

  @override
  Future<List<DeliveryJob>> deliveryJobs() async {
    final rows = await _client.rpc<List<dynamic>>('my_deliveries');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        DeliveryJob(
          id: row['id'] as String,
          status: row['status'] as String,
          fee: row['fee'] as int,
          pickup: row['pickup'] as String,
          dropoff: row['dropoff'] as String,
          vendorName: row['vendor_name'] as String,
          items: row['items'] as String? ?? '',
          vendorPhone: row['vendor_phone'] as String?,
          buyerPhone: row['buyer_phone'] as String?,
        ),
    ];
  }

  @override
  Future<List<OrderDelivery>> orderDeliveries() async {
    final rows = await _client.rpc<List<dynamic>>('order_deliveries');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        OrderDelivery(
          id: row['id'] as String,
          orderId: row['order_id'] as String,
          status: row['status'] as String,
          fee: row['fee'] as int,
          delivererName: row['deliverer_name'] as String,
          delivererPhone: row['deliverer_phone'] as String?,
          mine: row['mine'] as bool,
        ),
    ];
  }

  @override
  Future<void> setDeliveryStatus(String deliveryId, String status) async {
    await _client.rpc<void>(
      'set_delivery_status',
      params: {'target': deliveryId, 'new_status': status},
    );
  }

  @override
  Future<Attention> attention(
    DateTime ordersSeen,
    DateTime careerSeen,
  ) async {
    final rows = await _client.rpc<List<dynamic>>(
      'my_attention',
      params: {
        'orders_seen': ordersSeen.toUtc().toIso8601String(),
        'career_seen': careerSeen.toUtc().toIso8601String(),
      },
    );
    final row = rows.first as Map<String, dynamic>;
    return Attention(
      shop: row['shop'] as int,
      purchases: row['purchases'] as int,
      deliveries: row['deliveries'] as int,
      career: row['career'] as int,
    );
  }
}
