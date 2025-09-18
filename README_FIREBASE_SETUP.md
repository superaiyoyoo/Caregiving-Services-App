# Firebase Setup for Profile Management

This document outlines the Firebase setup required for the profile management functionality of the app.

## Prerequisites

1. A Firebase project created in the [Firebase Console](https://console.firebase.google.com/)
2. Flutter project configured with Firebase using the FlutterFire CLI

## Setup Steps

### 1. Firebase Authentication

Authentication is already set up using Firebase Auth with Email provider.

### 2. Firestore Database

1. Create a Firestore database in the Firebase Console
2. Deploy the Firestore security rules provided in `firestore.rules`
3. The app will automatically create the necessary Firestore collections:
   - `users` collection with documents identified by the user's UID

### 3. Firebase Storage

1. Create a Firebase Storage bucket in the Firebase Console
2. Deploy the Storage security rules provided in `storage.rules`
3. The app will automatically create the necessary Storage structure:
   - `profile_images/` directory to store user profile images

### 4. Dependencies

The following dependencies are required in `pubspec.yaml`:

```yaml
dependencies:
  firebase_core: ^3.13.0
  firebase_auth: ^5.5.3
  cloud_firestore: ^5.6.7
  firebase_storage: ^12.6.0
```

## Database Structure

### Firestore

```
/users/{user_id}/
  - fullName: String
  - dateOfBirth: String
  - gender: String
  - email: String
  - phone: String
  - location: String
  - profileImageUrl: String (optional)
  - updatedAt: Timestamp
```

### Storage

```
/profile_images/{user_id}.jpg
```

## Testing

To test the profile management functionality:
1. Create a user account or sign in
2. Navigate to the Edit Profile screen
3. Fill in the profile details and upload an image
4. Save the profile and verify it appears in the Firebase Console

## Troubleshooting

- If images fail to upload, check the Storage rules and permissions
- If profile data isn't saved, check the Firestore rules and database structure
- Ensure the Firebase project has the required services enabled 