import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../services/push_notification_service.dart';
import '../campus/campus_repository.dart';
import '../enrolment/catalogue_repository.dart';
import '../enrolment/enrolment_repository.dart';
import '../enrolment/review_repository.dart';
import '../market/market_repository.dart';
import '../navigation/uniflow_shell.dart';
import '../orders/order_repository.dart';
import '../papers/papers_repository.dart';
import '../profile/profile_repository.dart';
import '../shop/shop_repository.dart';
import '../subscription/subscription_repository.dart';
import '../unibot/unibot_repository.dart';
import 'auth_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.supabaseInitialized) {
      return const AuthScreen(backendReady: false);
    }

    final client = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? client.auth.currentSession;
        if (session == null) return const AuthScreen(backendReady: true);

        final userId = session.user.id;
        return UniFlowShell(
          key: ValueKey(userId),
          orders: SupabaseOrderRepository(client, userId),
          shops: SupabaseShopRepository(client, userId),
          unibot: SupabaseUniBotRepository(client),
          papers: SupabasePapersRepository(client),
          profile: SupabaseProfileRepository(client, userId),
          email: session.user.email,
          campus: SupabaseCampusRepository(client),
          market: SupabaseMarketRepository(client, userId),
          subscriptions: SupabaseSubscriptionRepository(client),
          enrolments: SupabaseEnrolmentRepository(client, userId),
          reviews: SupabaseReviewRepository(client, userId),
          catalogue: SupabaseCatalogueRepository(client, userId),
          onSignOut: () async {
            try {
              await PushNotificationService.instance.unregisterUser(userId);
            } catch (_) {
              // Sign-out must still complete if notification cleanup is unavailable.
            }
            await client.auth.signOut();
          },
          onEnableNotifications: () =>
              PushNotificationService.instance.enableForUser(userId),
        );
      },
    );
  }
}
