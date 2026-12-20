Grameen Health AI - JWT Auth integration (Django / Android emulator)

1. In VS Code PowerShell, run:
   cd D:\grameen_health_ai_mobile
   flutter pub add 'flutter_secure_storage:9.2.4'
   flutter pub get

   Required: dio was already installed previously. If needed: flutter pub add dio
   Keep Flutter SDK / NDK 30 installation as currently configured.

2. Backup:
   Copy-Item .\lib .\lib_backup_before_auth -Recurse -Force
   Copy-Item .\test\widget_test.dart .\test\widget_test.dart.bak -ErrorAction SilentlyContinue

3. Extract this ZIP directly into D:\grameen_health_ai_mobile, keeping 'lib' and 'test' paths.
   Do not extract it inside lib by mistake.

4. In android/app/src/main/AndroidManifest.xml ensure <uses-permission android:name="android.permission.INTERNET"/> is under <manifest>.
   In android/app/src/debug/AndroidManifest.xml, add android:usesCleartextTraffic="true" to the debug-only <application> element.
   Do not overwrite the whole AndroidManifest.xml files.

5. Run:
   flutter analyze
   flutter test
   flutter run -d emulator-5554

6. Make sure Django server is running:
   cd D:\grameen_health_ai_backend
   .\.venv\Scripts\python.exe manage.py runserver 0.0.0.0:8000

7. Login using a real account from your Django DB, or Register as Patient.
   CHW registration needs admin approval. Doctor/Admin are not public-registration roles.

IMPORTANT: Authentication is real; all previous dashboard patient data, risk scores, notes and referrals remain DEMO / SAMPLE data. They are not posted to Django or saved. Don't use this UI as clinical software.

Security: This ZIP contains no secrets. JWT is stored with flutter_secure_storage 9.2.4 for Android, and HTTP cleartext is debug-only. Production requires HTTPS and security review. Logout tries backend logout, then clears local credentials; server-side revocation may not be available if token blacklist is not configured.
