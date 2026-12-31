# TankGo: قائمة خطوات الاختبار المغلق (كُتبت 31.12.2026)

ابدأ من أول بند غير مؤشَّر، خطوة واحدة في كل رد. أسماء قوائم Play Console بالألمانية تقريبية، وشروط Google تتغير: تحقّق منها في الواجهة.

## الوضع الآن
- حالة التاجر في Play معتمدة (Gewerbeschein). D-U-N-S منتظر (حساب مؤسسة).
- الإصدار في `pubspec.yaml`: `1.0.0+2`. معرّف التطبيق: `com.yarnazlabs.tankgo`.
- الكود فيه 4 منتجات. `flutter test` نجح (37) على جهاز نشوان بعد آخر تعديل للكود.
- `v1/config.json` (فرع `data`): `premiumFree = true`.
- لا شيء مرفوع إلى Play بعد، ولا منتجات مُنشأة (حسب آخر ما قاله نشوان).

## قبل الرفع
- [ ] `android/keystore.properties` موجود على جهاز نشوان (بدونه يُوقَّع البناء بمفتاح debug ويرفضه Play). المفتاح لا يُقرأ ولا يُرفع.
- [ ] نسخة احتياطية من ملف المفتاح وكلمات سره خارج الجهاز.
- [ ] `git pull` ثم `flutter test` ثم `flutter build appbundle --release`. ارفع `versionCode` إن كان 2 مستعملًا.
- [ ] تحديد سعر `tankgo_monthly` (قرار نشوان)، ثم إضافته إلى `store/listing.md` (جدول المنتجات وأوصاف en/de/ar، وهي لا تذكر الشهري).

## Play Console
- [ ] التحقق من نوع الحساب (persönlich / Organisation) وهل يُشترط عدد مختبرين ومدة قبل الإنتاج.
- [ ] إنشاء التطبيق (إن لم يوجد) وتفعيل Play App Signing.
- [ ] App-Inhalte: Datenschutzerklärung (`https://tankgo.nashwanadil.com/privacy.html`)، Datensicherheit، Anzeigen، Zielgruppe، Einstufung des Inhalts، App-Zugriff (الإجابات المقترحة في `store/listing.md`، راجعها قبل اعتمادها).
- [ ] Store-Eintrag: النصوص من `store/listing.md`، الأيقونة والـFeature graphic من `store/graphics`، واللقطات من `store/screenshots` (تأكد أنها تطابق الواجهة الحالية).
- [ ] Testen → Geschlossener Test: رفع AAB، قائمة المختبرين، الدول، ثم الإرسال للمراجعة.

## المنتجات (بعد رفع أول بناء، المعرّفات حرفيًا)
| المعرّف | النوع | السعر المقترح |
|---|---|---|
| `tankgo_monthly` | Abo، تجديد شهري | غير محدد |
| `tankgo_yearly` | Abo، تجديد سنوي | 3.99 € |
| `tankgo_trip_1m` | Abo، خطة Prepaid لشهر | 1.99 € |
| `tankgo_lifetime` | Einmaliges Produkt | 9.99 € |

- [ ] إنشاؤها وتفعيلها.
- [ ] إضافة حساب نشوان في Lizenztester.

## اختبار الشراء
- [ ] إيقاف `premiumFree` **بإذن صريح من نشوان** (يسحب Premium المجاني من كل المستخدمين والمختبرين).
- [ ] شراء كل منتج من الأربعة على جهاز حقيقي. Prepaid خصوصًا: تفعيله يعتمد على API داخلي في `in_app_purchase_android` (`lib/premium.dart`)، فلا ترفع إصدار الحزمة دون اختبار.
- [ ] الاستعادة بعد حذف التطبيق وإعادة تثبيته.
- [ ] الإلغاء: الاشتراك يبقى مفتوحًا 7 أيام على الأكثر بعد آخر تأكيد من Play.

## خارج الاختبار المغلق (مفتوح)
- MTS-K: الطلب أُرسل 07.12.2026 من `tankgo@yarnazlabs.app`، بلا رد حتى 31.12. التذكير لم يُنشأ كمسودة ولم يُرسل.
- قبل ألمانيا: منع عرض الأسعار القديمة (`scripts/stations.py` يعيد نشر الملف السابق عند فشل المصدر)، وE5/E10/Diesel، وتأكيد وتيرة التحديث مع MTS-K.
- النطاق: الموقع ما زال `tankgo.nashwanadil.com`.
