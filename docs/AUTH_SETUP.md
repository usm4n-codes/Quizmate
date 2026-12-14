# Email registration and Google authentication

Supabase remains the account provider. The Flask API still verifies each Supabase session and enforces ownership; Railway deployment is not required for authentication.

## Current state

Read-only verification on 2026-12-14 found email authentication and new registrations enabled, email confirmation required, and Google disabled. Google Cloud credentials have not been created or configured by this change. The app implements both flows, but Google cannot complete until the following setup is done.

## 1. Allow the mobile callback in Supabase

Open the [QuizMate Supabase project](https://supabase.com/dashboard/project/fuzgzsfjzjxfsnkwzirg), then Authentication → URL Configuration. Add this exact Redirect URL:

```text
com.quizmate.app://auth/callback
```

Keep existing URLs that other clients use. This callback handles Google authentication and email confirmation. Android and iOS register the same scheme; Supabase's app-links integration handles the PKCE exchange. Do not add this custom scheme as a Google web-client redirect URI.

## 2. Create a Google OAuth web client

1. Open [Google Cloud Console](https://console.cloud.google.com/) and create or select a project for QuizMate.
2. Open Google Auth Platform (or APIs & Services → OAuth consent screen). Configure the app name `QuizMate`, your support email and developer contact email. Choose the audience appropriate for your school; use External when accounts outside your own organization need access.
3. While the consent screen is in Testing, add the Google accounts you and your teacher will use as test users. Request only the basic identity scopes (`openid`, email and profile); this app does not request Google Drive access.
4. Under Clients (or APIs & Services → Credentials), create an OAuth client ID with application type **Web application**. This app uses browser-based Supabase OAuth, so an Android native client or signing SHA fingerprint is not required for this flow.
5. Set the Authorized redirect URI to exactly:

```text
https://fuzgzsfjzjxfsnkwzirg.supabase.co/auth/v1/callback
```

6. Copy the client ID and client secret directly into Supabase in the next step. Keep the secret out of chat, Flutter, Git and local client configuration.

## 3. Enable Google in Supabase

In Authentication → Sign In / Providers → Google, enable the provider and enter the Web client ID and secret. Check that the callback displayed there matches the Google authorized redirect URI above, then save. Keep nonce and email-verification protections at their defaults.

The same **Continue with Google** button handles both first-time registration and returning users. Completing Google consent is what creates/opens the Supabase session; opening the browser alone is not authentication. Google identity linking is governed by Supabase's existing identity policies; the app never merges accounts or copies ownership itself.

## 4. Email confirmation delivery

Email sign-up asks for an email, a password of at least eight characters, and matching confirmation. Existing password sign-in still accepts the password already associated with the account. The server may enforce additional password requirements.

When Supabase requires confirmation, the app shows an inbox message and keeps the user signed out until a real session exists. Open the confirmation link on the device that initiated registration, so the stored PKCE verifier is available. After confirming elsewhere, return to the app and sign in with email/password instead.

If you currently use Supabase's default SMTP service, configure a custom SMTP provider in the email settings before classmates or your teacher register. Supabase's default SMTP service restricts delivery to project team addresses. This change does not disable email confirmation or alter SMTP settings. Do not disable verification to work around delivery problems.

## Verification before the demonstration

- Register an email account, open its confirmation email, then sign in and sign out.
- Choose Continue with Google with a new test Google account; finish consent and verify the app opens Home.
- Sign out and repeat with the same Google account; verify its existing subjects remain.
- Cancel browser sign-in and verify the app stays signed out and retry remains available.
- Reopen the app and verify the session is retained. Test each user sees only their own subjects/files/quizzes.

No signup email, real account creation or Google consent is performed by automated unit/widget tests. Android callback routing can be tested with a harmless URL without authenticating a user. iOS requires a separate macOS/device build.

## References

- [Supabase Google authentication](https://supabase.com/docs/guides/auth/social-sign-in/auth-google)
- [Supabase Flutter sign-up](https://supabase.com/docs/reference/dart/auth-signup)
- [Mobile callback configuration](https://supabase.com/docs/guides/auth/native-mobile-deep-linking)
- [Custom SMTP and default delivery restrictions](https://supabase.com/docs/guides/auth/auth-smtp)
