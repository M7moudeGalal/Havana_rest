**Havana Mobile App — Project Documentation**

- **Project path:** root of workspace
- **Main language / platform:** Flutter (Dart)
- **Purpose:** Mobile app for Havana Cafe & Restaurant — ordering, profile, offers, and user account management using a custom MongoDB backend.

**Quick Summary**
- The app uses Flutter for UI. Authentication and user data are handled by a custom backend via direct MongoDB access from the app using `mongo_dart` and helper services in `lib/services/`.
- Key services:
  - `MongoDBService` (`lib/services/mongodb_service.dart`) — Singleton that opens a connection to MongoDB Atlas via `MONGO_URL`, exposes `users` collection helpers (connect, getUserByEmail, userExists, createUser, updateUser, updatePassword, verifyUser).
  - `AuthAPIService` (`lib/services/auth_api_service.dart`) — Higher-level auth helpers (register, login, verify, send OTP via email) built on top of `MongoDBService`.

**Important files / structure**
- App entry: `lib/main.dart`
- Screens: `lib/Screens/` (profile_screen.dart, personal_info_screen.dart, profile_edit_screen.dart, home.dart, login_screen.dart, signup_screen.dart, verification_screen.dart, etc.)
- Services: `lib/services/` (mongodb_service.dart, auth_api_service.dart)
- Assets: `assets/` (images, banners, avatars — some avatar assets are present but UI now uses an icon placeholder instead of fixed images)
- pubspec: `pubspec.yaml` (project dependencies)

**Data & Auth Flow (summary)**
- Login / Signup screens call `AuthAPIService` which calls `MongoDBService` to read/write users in the `users` collection.
- On successful login the app saves the logged-in email to `SharedPreferences` under the key `user_email`.
- Screens that need user info (Profile, Personal Info, Home header) read `user_email` from `SharedPreferences` and call `AuthAPIService().getUserByEmail(user_email)` to fetch the user document from MongoDB. This document typically contains fields like `fullName` (or `full_name`), `email`, `phone`, `isVerified`.
- Profile edit saves changes to the DB using `MongoDBService.updateUser(email, updates)` and also updates `SharedPreferences` keys (`profile_name`, `profile_email`, `profile_phone`) as a local cache/fallback.

**How to configure MongoDB**
1. Edit the connection string in `lib/services/mongodb_service.dart` -> `MONGO_URL`.
   - For Atlas: use the `mongodb+srv://...` connection string.
   - For local testing: use `mongodb://localhost:27017/<db>`.
2. Make sure device/emulator network allows connecting to MongoDB Atlas (IP access list, TLS, etc.).
3. If using Atlas, do NOT commit credentials to source control; load them from environment variables or a secure config instead.

**Dependencies**
- Main runtime deps seen in `pubspec.yaml`: Flutter SDK, `mongo_dart`, `shared_preferences`, `mailer`, and other UI libs. (Firebase packages were removed in earlier changes.)

**Run / Build (developer steps)**
1. Ensure Flutter SDK installed and set up.
2. From project root:

```bash
flutter pub get
flutter run
```

3. Ensure MongoDB config is correct before running (see 'How to configure MongoDB').

**Notes about recent changes**
- The app previously included Firebase but was migrated to use the existing MongoDB-based auth and user storage (see `AuthAPIService` / `MongoDBService`).
- Profile and Home header were updated to remove fixed avatar images and instead use icon placeholders and load the user's `fullName` at runtime via the `user_email` saved on login.
- `MongoDBService` now includes `updateUser(email, updates)` for saving profile edits.

**Security & production notes**
- Passwords are stored in MongoDB currently in plain text (see `createUser` and `loginUser`). THIS IS NOT SAFE for production — add hashing (bcrypt/argon2) and never store plain passwords.
- Email-sending uses SMTP credentials in `AuthAPIService`. Move credentials to environment variables or secrets management.
- Avoid embedding database connection strings and credentials in source code. Use secure config for production builds.

**Developer tips & next steps**
- Add input validation on profile edit (non-empty name, valid email format, phone validation).
- Add a mechanism to refresh UI after profile edit (e.g., return a result from `ProfileEditScreen` and call `setState()` in `ProfileScreen` / `Home` to re-fetch user data).
- Consider introducing a lightweight app-level user provider/state (e.g., `Provider` or `Riverpod`) that holds current user info and notifies UI on changes rather than having many FutureBuilders.
- Implement password hashing and replace plain-text password logic.

**Where to look for code to change**
- `lib/services/mongodb_service.dart` — connection details and DB helpers.
- `lib/services/auth_api_service.dart` — auth flows and email OTP sending.
- `lib/Screens/profile_edit_screen.dart`, `lib/Screens/personal_info_screen.dart`, `lib/Screens/profile_screen.dart`, `lib/Screens/home.dart` — user-profile UI and read/write logic.

**Contact / support**
If you want, I can:
- Add a `README.md` with a shorter quickstart and environment variable examples.
- Implement safe password hashing and migrate user passwords.
- Replace `SharedPreferences` usage with a centralized app user state provider and automatic refresh after edits.

---
Generated on: 2025-12-20

Challenges encountered
----------------------
- Mixed backend approaches: The project initially contained Firebase usage mixed with an existing MongoDB-based auth. Removing Firebase references and restoring consistent MongoDB logic required:
  - Replacing Firebase imports/usages in multiple screens with the in-project `AuthAPIService` and `MongoDBService`.
  - Updating `pubspec.yaml` to remove Firebase packages and ensuring `mongo_dart` remains available.

- Profile/avatar handling: Original UI used fixed avatar image assets. The user requested removing fixed images and keeping an icon placeholder while reading live user data from the `users` collection. Changes included:
  - Removing image-picking, storage, and display logic in `profile_edit_screen.dart`.
  - Displaying an icon placeholder in `home.dart`, `profile_screen.dart`, and `personal_info_screen.dart`.

- Data source and auth flow: Several screens were originally using Firebase auth/Firestore. The app's working auth system uses `AuthAPIService` + `MongoDBService` with `SharedPreferences` storing `user_email`. Challenges:
  - Ensuring every screen that needs current user data reads `user_email` from `SharedPreferences` and calls `AuthAPIService.getUserByEmail()`.
  - Adding `MongoDBService.updateUser()` and wiring profile edits to call that method.
  - Avoiding repeated expensive MongoDB connections: I used `MongoDBService.connect()` where needed and kept `MongoDBService` as a singleton, but consider centralizing connection initialization.

- Runtime errors and broken widgets: While editing, `home.dart` and other screens had broken widget trees (unmatched parentheses/Scaffold body misplacement). Fixes applied:
  - Restored the `Scaffold` body structure in `home.dart` (SafeArea + SingleChildScrollView + Column) and fixed missing imports.
  - Replaced stream-based Firebase logic with FutureBuilders that use the existing Mongo auth service.

- Dependency & build issues: Adding and later removing Firebase deps required careful `pubspec.yaml` edits and running `flutter pub get`. Developer should run `flutter pub get` after changes.

- Security and best-practice concerns encountered during edits:
  - Passwords are stored in plaintext in MongoDB (see `createUser` and `loginUser`) — this is insecure. Action: documented recommendation to implement password hashing (bcrypt/argon2) and migrate users.
  - SMTP credentials and MongoDB connection string are hard-coded in source — move to environment variables/secrets for production.
  - Direct DB connections from mobile apps can expose credentials and create network/security challenges; a secure server/API layer is recommended for production instead of direct DB access.

- UI refresh after updates: Edits saved via `MongoDBService.updateUser()` do not automatically refresh all UI places. I suggested (in documentation) adding a centralized user provider (Provider/Riverpod) or returning results via Navigator to trigger refreshes.

- Testing & environment differences: Running on emulator/device requires network access to MongoDB Atlas and correct IP whitelist / network rules — this caused local runtime connection issues for some setups.

If you want, I can add a short "How we fixed it" subsection per challenge with file references and exact code snippets used to fix each point.
