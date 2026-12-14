# QuizMate branding

The original logo is `assets/branding/quizmate_logo.png`: an open book and checkmark inside a Q-shaped mark, using forest and sage greens. It is reused by the login screen, Home header, startup screen and generated native launcher/splash assets. Native backgrounds match the light app canvas (`#F8F9F5`). The app display name is QuizMate.

The transparent PNG was created with the built-in image-generation tool. The source image is retained in the repository; no runtime image generation or additional runtime image library is required.

## Generation prompt

Use case: logo-brand. Create a polished original logo SYMBOL ONLY for QuizMate, an educational app that turns uploaded study notes into quizzes. Compact bold distinctive monogram combining an open book with a subtle Q-shaped outline and a single simple checkmark formed in the negative space. Flat vector-like geometric design with beautifully balanced proportions, thick shapes legible as a small app launcher icon. Sage and deep forest green palette matching a premium light study app (#426B50 and #203C2A), small warm cream accent only if needed. Centered single mark with generous transparent margins, square canvas, genuinely transparent background. No text, no letters spelled out, no gradients, no shadows, no mockup, no watermark, no surrounding badge or border. One coherent refined logo, not multiple alternatives. Intended to be reused unchanged on the sign-in page, splash screen and launcher icon.

## Regenerate platform assets

From the active project root:

```powershell
flutter pub get
./tool/generate_branding.ps1
```

Both generators are development dependencies. Commit their generated platform resources and the lockfile. Android 12+ uses the adaptive launcher icon with a safe inset; earlier Android versions and iOS use the generated native launch images. Native launch branding appears before Flutter draws; the Flutter startup screen remains only while Supabase initializes. There is no artificial startup delay. Initialization failures show a retry action.

Google's button logo is the unchanged [official Google G asset](https://developers.google.com/static/identity/images/g-logo.png), displayed on white with the label Continue with Google. It is separate from the QuizMate brand mark. See [Google's button guidelines](https://developers.google.com/identity/branding-guidelines).
