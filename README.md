# Ān (Flutter)

## الطريقة 1: عندك Flutter على الكمبيوتر
    bash setup.sh
    flutter run                      # تجربة على هاتف/محاكي
    flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk

## الطريقة 2: بلا تثبيت (GitHub Actions)
1. دير repo جديد على GitHub وارفع هاد المجلد كامل (بما فيه .github).
2. من تبويب Actions شغل "Build APK" (كيتشغل بوحدو مع كل push).
3. حمل ملف An-apk من Artifacts، فيه app-release.apk.

## iOS (اختياري)
من بعد setup: `flutter create --platforms=ios .` وزيد فـ ios/Runner/Info.plist:
    <key>GADApplicationIdentifier</key>
    <string>ca-app-pub-3940256099942544~1458002511</string>
(هادا معرف تجريبي. بدله بالحقيقي.) والبناء على iOS كيحتاج Mac.

## قبل النشر
بدل معرفات AdMob التجريبية فـ lib/main.dart و android_patch/AndroidManifest.xml.
