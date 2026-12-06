# Student Wallet AI — Version 1.2.0

## Included features

- Student income and expense records
- Add, edit and delete transactions
- Categories and payment methods
- Dashboard and balance calculation
- Monthly budget
- Savings target
- Local data storage
- Firebase email/password login
- Signup
- Forgot password
- Phone OTP screen
- Voice-to-text transaction entry
- ₹99/month Premium purchase flow
- Android APK build workflow

## Firebase setup

To enable real login and OTP:

1. Create a Firebase project.
2. Register the Android application.
3. Add google-services.json.
4. Configure the Android Google Services plugin.
5. Enable Email/Password authentication.
6. Enable Phone authentication.
7. Add SHA fingerprints.
8. Test OTP on a real device.

## Premium setup

Create a subscription in Google Play Console.

Product ID:

premium_monthly_99

Price:

₹99 per month

A secure backend must verify purchase tokens
before granting Premium access.

## AI limitation

The current category suggestion is keyword-based.
It is not a connected generative AI service.

## Voice limitation

Voice recognition depends on the phone's
speech recognition service and permissions.
Always review the recognized amount before saving.

## Build commands

flutter pub get

flutter analyze

flutter test

flutter build apk --release

## Important

This source has not been successfully built
or tested on a Flutter SDK in this session.

Do not publish until the build, authentication,
OTP and subscription flows have been tested.
