import 'package:uniflow/presentation/campus/campus_repository.dart';

/// Sample jobs, bookings and deliveries for tests.
class FakeCampus implements CampusRepository {
  FakeCampus({this.deliverer = 'approved', this.waiting = const Attention()});

  final String? deliverer;
  final Attention waiting;
  JobApplication? sent;

  @override
  String get userId => 'me';

  @override
  Future<bool> isAdmin() async => false;

  @override
  Future<List<(String, String)>> institutions() async => const [
    ('i1', 'Demo institution'),
  ];

  @override
  Future<List<Job>> jobs() async => [
    Job(
      id: 'j1',
      posterId: 'someone',
      title: 'Shop assistant',
      organisation: 'Demo Stores',
      kind: 'Part-time',
      location: 'Main gate',
      pay: '₦15,000 monthly',
      description: 'Help customers at the counter after lectures.',
      deadline: DateTime(2099),
      status: 'approved',
    ),
    Job(
      id: 'j2',
      posterId: 'me',
      title: 'Poster design',
      organisation: 'Demo Student',
      kind: 'Gig',
      location: 'Remote',
      description: 'Design a poster for a small event on campus.',
      deadline: DateTime(2099),
      status: 'approved',
    ),
  ];

  @override
  Future<List<JobApplication>> myApplications() async => const [];

  @override
  Future<void> apply(String jobId, JobApplication application) async =>
      sent = application;

  @override
  Future<Hours> hours(String vendorId) async =>
      const Hours(days: [1, 2, 3, 4, 5, 6, 7]);

  @override
  Future<List<(DateTime, DateTime)>> busyTimes(
    String vendorId,
    DateTime day,
  ) async => const [];

  @override
  Future<List<Booking>> bookings({String? vendorId}) async => [
    Booking(
      id: 'b1',
      serviceName: 'Gel nails',
      vendorName: 'Demo Nails',
      price: 4000,
      startsAt: DateTime(2027, 1, 4, 10),
      endsAt: DateTime(2027, 1, 4, 11),
      phone: '08000000000',
      status: 'requested',
    ),
  ];

  @override
  Future<Deliverer?> myDeliverer() async => deliverer == null
      ? null
      : Deliverer(
          userId: 'me',
          fullName: 'Demo Rider',
          phone: '08000000000',
          studentNumber: 'DEMO/002',
          department: 'Demo department',
          level: 'ND1',
          fee: 200,
          areas: 'Hostels',
          status: deliverer!,
        );

  @override
  Future<List<DeliveryJob>> deliveryJobs() async => const [
    DeliveryJob(
      id: 'd1',
      status: 'requested',
      fee: 200,
      pickup: 'Block A',
      dropoff: 'Hostel B',
      vendorName: 'Demo Kitchen',
      items: '2 × Zobo',
    ),
  ];

  @override
  Future<List<OrderDelivery>> orderDeliveries() async => const [];

  @override
  Future<Attention> attention(
    DateTime ordersSeen,
    DateTime careerSeen,
  ) async => waiting;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
