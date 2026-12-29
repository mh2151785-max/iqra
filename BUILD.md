# بناء نسختين: التطبيق ونسخة المقارنة

الكود واحد، والفرق في الـflavour.

```
flutter build apk --flavor prod    --release   # app.iqra.iqra          · الاسم على اللانشر: iqra
flutter build apk --flavor compare --release   # app.iqra.iqra.compare  · الاسم على اللانشر: iqra — مقارنة
```

- **معرّف مختلف** (`applicationIdSuffix = ".compare"`): أندرويد بيعتبره تطبيق تاني، فله مجلد بيانات
  مستقل (preferences، داتابيز، إشعارات، صلاحيات) ومش بيستبدل تطبيق محمد ولا يتستبدل بيه.
- **الاسم الظاهر** من `manifestPlaceholders["appLabel"]` (AndroidManifest.xml:4 = `${appLabel}`).
- **الإصدار**: `versionNameSuffix = "-compare"` عشان يبان في «عن التطبيق» أنهي نسخة.
- **release مش debug**: الـflavour بيورث إعداد `release` (minify مقفول، shrink مقفول).

## التوقيع — ناقص

`android/app/build.gradle.kts` بيقرأ المفتاح من `keys/key.properties` (أو `IQRA_KEYSTORE_PROPS`).
الملف ده **مش موجود** في الشجرة: موجود `keys/iqra-release.jks` بس من غير كلمات السر.
ولما الملف مش موجود، `hasReleaseKey` بيبقى false والـrelease بيتوقّع بمفتاح **debug** —
يعني APK ميقدرش يحدّث تطبيق محمد الأصلي.

المطلوب قبل أي تسليم: `keys/key.properties` فيه `storeFile` و`storePassword` و`keyAlias` و`keyPassword`.
