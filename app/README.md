# uni+flow Flutter app

This Flutter application targets Android, iOS and web. It contains the responsive uni+flow shell and student dashboard; Supabase client configuration is passed at build or launch time using `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` Dart defines.

From the `uniflow` directory, run:

```sh
cd app
flutter pub get
```

From the repository root, copy `dart_defines.example.json` to `dart_defines.json` and enter the Supabase project URL and public publishable key. The local file is Git-ignored. Then, from `app/`, run:

```sh
flutter run -d chrome --web-port=3000 --dart-define-from-file=../dart_defines.json
```

`/oauth/consent` handles Supabase email-confirmation and password-recovery callbacks; the recovery flow lets users choose a new password. Add `http://localhost:3000/oauth/consent` to Supabase Authentication → URL Configuration → Redirect URLs. Set `SUPABASE_AUTH_REDIRECT_URL` in `dart_defines.json` to the correct HTTPS callback URL for deployment. Native builds need an app-link or custom-scheme callback URL configured in Supabase.

Use the same option with `flutter build` or when running on Android/iOS, with a platform-appropriate redirect URL. Client apps must never receive service-role/secret keys or other provider secrets; enforce access with Supabase Row Level Security and policies.

Apply all root `supabase/migrations` before testing registration. Signup writes a profile and account-registration consent using the auth trigger in migration `202612280003_auth_and_device_tokens.sql`; email confirmation and password-reset redirect URLs must be set in Supabase Auth.

Firebase is optional and used only for Android/iOS push. Add a uni+flow Firebase app, install its native config files, then run `flutterfire configure`. Only then launch with `--dart-define=FIREBASE_MESSAGING_ENABLED=true`. Web push still needs web Firebase options and a VAPID key.
