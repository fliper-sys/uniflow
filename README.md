# uni+flow

**Your Campus. Your World.**

uni+flow is an independent, multi-institution student platform. The first planned pilot is Federal College of Animal Health and Production Technology, Vom (FCAHPT Vom). uni+flow is not an official institutional portal and must not imply institutional endorsement without an agreement.

## Active client

`app/` is the Flutter application for Android, iOS and web. It uses Material 3, a responsive student dashboard, and the Supabase Flutter client.

## Requirements and start

- Flutter 3.38 or later with Dart 3.10+
- A Supabase project for authentication and database-backed flows

```sh
cd app
flutter pub get
```

Copy `dart_defines.example.json` to `dart_defines.json` in the repository root and replace the placeholders with the project URL and publishable key from Supabase Project Settings → API. `dart_defines.json` is ignored by Git. Run Flutter from `app/`:

```sh
flutter run -d chrome --web-port=3000 --dart-define-from-file=../dart_defines.json
```

Email confirmation and password recovery return to `/oauth/consent`; the app handles the Supabase callback and lets users set a new password after recovery. Add `http://localhost:3000/oauth/consent` to Supabase Authentication → URL Configuration → Redirect URLs. Set `SUPABASE_AUTH_REDIRECT_URL` to the matching HTTPS callback URL for deployments. For native builds, configure an app-link or custom-scheme URL and allow it in Supabase as well.

Run Android/iOS using a configured emulator or device with the same `--dart-define-from-file` option and an appropriate `SUPABASE_AUTH_REDIRECT_URL`. The URL and publishable key are client configuration, not secrets; never put a service-role/secret key, OpenAI key, or payment-provider secret in this file or pass it through Dart defines. Protect data with Supabase Row Level Security and policies.

### Web release

The web release workflow builds with the Supabase project URL and publishable key in `dart_defines.example.json` and deploys `main` to the Vercel project. In the GitHub repository, add `VERCEL_TOKEN`, `VERCEL_ORG_ID`, and `VERCEL_PROJECT_ID` under Settings → Secrets and variables → Actions → Secrets. In Supabase Authentication → URL Configuration, allow `https://uniflow-app-amber.vercel.app/oauth/consent` as a Redirect URL and set the Site URL to `https://uniflow-app-amber.vercel.app`. The Vercel rewrite serves Flutter routes such as `/oauth/consent` on refresh.

For Android/iOS push, create a separate Firebase project/app for uni+flow, add its native Firebase configuration, then run `flutterfire configure`. Do not enable `FIREBASE_MESSAGING_ENABLED=true` until those files are installed. Web push additionally needs Firebase web options and a VAPID key; it remains disabled in this scaffold. Firebase is not used for sign-in.

## Database setup

Apply SQL files in `supabase/migrations` to a new Supabase project using the Supabase CLI or SQL editor. Then run `supabase/seed/001_fca_hpt_categories.sql`. The seed intentionally includes only the institution and agreed programme category names; the official programme and department catalogue, durations, affiliate-degree details, and academic sessions remain unseeded until verified.

## Current scope

The Flutter app includes email/password sign-in, account creation with email confirmation, password-reset email requests, an auth gate, an auth-user-to-profile database trigger, and private device-token storage policies. Firebase is not an authentication provider: it is an optional push transport, disabled until a uni+flow-specific Firebase app is configured. The institution/programme selection, catalogue CRUD, student verification review, module workflows, UniBot server-side integration, and administration remain to be built. Apply migration `202612280003_auth_and_device_tokens.sql` along with the earlier migrations. See `docs/architecture/decisions.md` for product guardrails.

## Membership payments (Paystack)

Students get 14 days free, then pay NGN 260 for one month, NGN 1,200 for 6 months or NGN 2,400 for 12.

```sh
supabase secrets set PAYSTACK_SECRET_KEY=your_test_key
supabase functions deploy paystack-checkout
supabase functions deploy paystack-webhook --no-verify-jwt
```

Set the Paystack webhook URL to `https://<project-ref>.supabase.co/functions/v1/paystack-webhook`. Test with a test key before using a live one.

## Adding vendors and products

For now, add them in the Supabase table editor: set a vendor's `status` to `approved` and a product's `status` to `active`. `whatsapp` takes digits with country code, such as `2348012345678`.

## UniBot

```sh
supabase secrets set OPENAI_API_KEY=your_key OPENAI_MODEL=your_model
supabase functions deploy unibot
```

Each student gets 30 questions a day.

## Past question papers

Upload files to the private `past-papers` storage bucket, then add a row in `past_papers` with the same `file_path` and `status` set to `published`. Paste the paper's text into `text_content` so UniBot can answer questions about it.

## Airtime and data

The screens exist, but purchases are disabled until a top-up provider is connected.

## Vendor shops

Students apply under Profile, My shop. Admins approve under Profile, Shop applications. Approved shops are free for 14 days, then NGN 300 a month (paid for 1, 6 or 12 months). Unpaid shops are hidden from the market. Redeploy `paystack-checkout` and `paystack-webhook` after this change.

## Cart and orders

Vendors set delivery areas, transport cost and delivery time under My shop, and can give each product a discount. Students order one vendor at a time and pay the vendor directly. Order status moves from placed to accepted, on the way and delivered.

All order payments happen outside the app, as cash or a direct transfer. The student taps "I have paid" and the vendor checks and confirms the sale. For pay on delivery this opens once the order is on the way.

Under Payment options, each vendor picks pay on delivery, pay before service, or lets the student choose. Pay before service is a direct transfer to the vendor: the app holds no money and cannot verify it. The student taps "I have paid" and the vendor confirms it in their bank before accepting. A student cannot cancel after paying, so refunds are settled between the two.

## Student details and reports

Apply `202701020010_reports_applicants_monthly.sql`, redeploy `paystack-checkout` and release the app together: the older app cannot send shop applications once the migration is in. Applicants give their name, student ID number, department, level and a photo of their ID card, which only they and their institution's admins can see. Buyers and vendors can report each other from an order; admins read and close reports under Profile, Reports.

## Stock, pins and statistics

Apply `202701020011_stock_and_shop_marks.sql`. Vendors can track a quantity per product (orders take from it, and cancelled or declined orders give it back) and keep a product off the market screen while it stays on the shop page. Customers can pin and favorite shops. The statistics tab counts money only once the vendor has confirmed a payment.

## Sharing shops

A shop page and My shop offer a link of the form `<app>/?shop=<id>`. It opens in the web app and shows that shop after sign-in. Android and iOS builds use `https://uniflow-app-amber.vercel.app` in links unless `--dart-define=APP_URL=...` is set; they do not yet open links themselves.

## Jobs, bookings and deliveries

Run `supabase/migrations/202701020012_careers_bookings_delivery.sql` in the
Supabase SQL editor before this reaches `main`, because pushing to `main`
deploys the web app.

- **UniCareer:** students post jobs; an admin approves each one (UniCareer →
  Review). Students apply with a form and the poster shortlists or accepts.
- **Services:** in a shop, turn on "This is a booked service" on a product.
  Customers pick a day and time inside the shop's opening hours.
- **Deliveries:** a student registers with a photo of their ID and an admin
  approves them (Deliveries → Approve deliverers). The buyer or vendor can ask
  for one once the order is accepted and pays the fee directly.
- **Badges:** counts appear inside the app while it is open; there are no push
  notifications for these yet.
