# سلام بروكسي — تطبيق Flutter لفتح تيليجرام عبر MTProto

## خطوات التشغيل والبناء على جهازك:
1. أنشئ مشروع Flutter فارغاً أو افتح هذا المجلد في VS Code:
   ```bash
   flutter create .
   flutter pub get
   ```
   *(ملاحظة: تأكد من إبقاء `android/app/src/main/AndroidManifest.xml` وملفات `lib/` كما هي).*

2. **ربط Firebase Firestore:**
   - من Firebase Console أضف تطبيق Android وضع ملف `google-services.json` داخل `android/app/`.
   - أنشئ Collection باسم **`proxies`** في Firestore وأضف المستندات بالحقول التالية:
     - `name` (String): اسم السيرفر (مثال: `سيرفر ألمانيا 1`)
     - `host` (String): عنوان IP أو الدومين
     - `port` (Number / int): المنفذ (مثال: `443`)
     - `secret` (String): كود السيكرت الخاص بـ MTProto
     - `isActive` (Boolean): `true`

3. **بناء ملف APK للأندرويد:**
   ```bash
   flutter build apk --release
   ```
