# PG App (Paying Guest App)

A Flutter mobile app to find and manage Paying Guest (PG) accommodations, built with Firebase.

## Features

- User authentication (Firebase Auth)
- Add and browse PG listings (Cloud Firestore)
- Image upload for PG listings (Cloudinary)
- Location and map view (Google Maps)
- Push notification when a new PG is added (Firebase Cloud Messaging, demo setup)

## Tech Stack

- Flutter and Dart
- Firebase: Auth, Firestore, FCM
- Provider (state management)
- Google Maps API
- Cloudinary (image hosting)

## Getting Started

### 1. Clone the repository

```bash
git clone https://github.com/Divya-123-web/pg_app.git
cd pg_app
```

### 2. Install packages

```bash
flutter pub get
```

### 3. Add the secret files (not included in this repo)

These files are kept out of GitHub for security. Add them yourself:

- `assets/service_account.json`: Firebase service account key, used by the demo push notification sender
- `android/app/google-services.json`: Firebase Android config (if not already present)

### 4. Run the app

```bash
flutter run
```

## Notes

- The push notification sender uses a service account key inside the app. This is for demo purposes only. In a real project, send notifications from a secure backend such as Cloud Functions.

## Author

Divya Dharshini J
- Email: divya.jo2004@gmail.com
- GitHub: [Divya-123-web](https://github.com/Divya-123-web)
