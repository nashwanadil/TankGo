# TankGo: خطوات النشر في Google Play (آخر تحديث 01.01.2027)

ابدأ من «الخطوة الحالية»، خطوة واحدة في كل رد. أسماء قوائم Play Console بالألمانية تقريبية، وشروط Google تتغير: تحقّق منها في الواجهة.

## الخطوة الحالية
الإصدار `4 (1.0.0)` منشور في **Interner Test** منذ 01.01.2027 23:46. المنتجات الثلاثة مفعّلة، وحساب نشوان مضاف في Lizenztests وInterner Test (هو المختبر الوحيد)، و`premiumFree` أُوقف بإذنه. شراء التذكرة نجح في الإصدار 4، ثم ظهر خلل «Der Store ist auf diesem Gerät nicht verfügbar» (سباق عند الاتصال بـ Play) وأُصلح في `1.0.0+5`. الآن: بناء الإصدار 5 ورفعه، ثم اختبار التذكرة من جديد، ثم السنوي مع الاستعادة، ثم الدائم أخيرًا (تُمسح بيانات التطبيق بين كل شراء وآخر).
**انتبه:** في Play Console تطبيقان باسم TankGo. الصحيح `com.yarnazlabs.tankgo`، والقديم `com.nashwanadil.fuelprices` لا يُعمل عليه.
ثم: بنود App-Inhalte ← الإنتاج.

## الوضع الآن
- الحساب حساب مؤسسة (D-U-N-S اكتمل)، وحالة التاجر معتمدة. لا يُشترط اختبار 12 مختبرًا/14 يومًا.
- مجلد العمل على جهازه: `C:\Users\nashw\Documents\GitHub\TankGo` (المجلد القديم `C:\Users\nashw\TankGo` لا يُستعمل).
- AAB بُني بعد حذف الشهري، والاختبارات نجحت (على جهازه): `build\app\outputs\bundle\release\app-release.aab`. بناء سابق بالمفتاح نفسه فُحص توقيعه: مفتاح الإصدار (Yarnaz Lab)، لا debug.
- المفتاح: `android\fuelprices-release.jks` مع `keystore.properties` (خارج Git). النسخة الاحتياطية طُلبت ولم يؤكدها.
- الإصدار `1.0.0+5` (الرمزان 2 و3 في مكتبة Play منذ 22.11.2026، قديمان فلا يُنشران؛ وله نسخة في الاختبار المغلق)، المعرّف `com.yarnazlabs.tankgo`.
- 3 منتجات فقط؛ الشهري حُذف بقراره. الأسعار بقراره: 4.99 / 1.99 / 12.99 €، والتطبيق يقرأها من Play.
- `v1/config.json` (فرع `data`): `premiumFree = false` (منذ 01.01.2027).
- قرار: البقاء على Flutter، لا غلاف WebView.

## قبل الرفع
- [x] `android/keystore.properties` موجود على جهاز نشوان (بدونه يُوقَّع البناء بمفتاح debug ويرفضه Play). المفتاح لا يُقرأ ولا يُرفع.
- [ ] نسخة احتياطية من ملف المفتاح وكلمات سره خارج الجهاز.
- [x] `git pull` ثم `flutter test` ثم `flutter build appbundle --release`. ارفع `versionCode` إن كان 2 مستعملًا.

## Play Console
- [x] التحقق من نوع الحساب (persönlich / Organisation) وهل يُشترط عدد مختبرين ومدة قبل الإنتاج.
- [x] إنشاء التطبيق (إن لم يوجد) وتفعيل Play App Signing.
- [ ] App-Inhalte: Datenschutzerklärung (`https://tankgo.nashwanadil.com/privacy.html`)، Datensicherheit، Anzeigen، Zielgruppe، Einstufung des Inhalts، App-Zugriff (الإجابات المقترحة في `store/listing.md`، راجعها قبل اعتمادها).
- [ ] Store-Eintrag: النصوص من `store/listing.md`، الأيقونة والـFeature graphic من `store/graphics`، واللقطات من `store/screenshots` (تأكد أنها تطابق الواجهة الحالية).
- [x] Testen → Interner Test: رفع AAB (الإصدار 4).
- [x] إضافة حساب نشوان مختبرًا في Interner Test (لاختبار الشراء قبل الإنتاج).

## المنتجات (بعد رفع أول بناء، المعرّفات حرفيًا)
| المعرّف | النوع | السعر المقترح |
|---|---|---|
| `tankgo_yearly` | Abo، تجديد سنوي | 4.99 € |
| `tankgo_trip_1m` | Abo، خطة Prepaid لشهر | 1.99 € |
| `tankgo_lifetime` | Einmaliges Produkt | 12.99 € |

- [x] إنشاؤها وتفعيلها (01.01.2027): `buy`، `yearly`، `trip-1m` (Prepaid، دون تمديد).
- [x] إضافة حساب نشوان في Lizenztester.

## اختبار الشراء
- [x] إيقاف `premiumFree` **بإذن صريح من نشوان** (يسحب Premium المجاني من كل المستخدمين والمختبرين).
- [ ] شراء كل منتج من الثلاثة على جهاز حقيقي. Prepaid خصوصًا: تفعيله يعتمد على أجزاء من `in_app_purchase_android` مخصّصة للاختبارات (`lib/premium.dart`)، فلا ترفع إصدار الحزمة دون اختبار.
- [ ] الاستعادة بعد حذف التطبيق وإعادة تثبيته.
- [ ] الإلغاء: الاشتراك يبقى مفتوحًا 7 أيام على الأكثر بعد آخر تأكيد من Play.

## خارج الاختبار المغلق (مفتوح)
- MTS-K: الطلب أُرسل 07.12.2026 من `tankgo@yarnazlabs.app`، بلا رد حتى 31.12. التذكير لم يُنشأ كمسودة ولم يُرسل.
- قبل ألمانيا: منع عرض الأسعار القديمة (`scripts/stations.py` يعيد نشر الملف السابق عند فشل المصدر)، وE5/E10/Diesel، وتأكيد وتيرة التحديث مع MTS-K.
- النطاق: الموقع ما زال `tankgo.nashwanadil.com`.
- **إسبانيا (يجب حلّه قبل الإنتاج):** أسعار محطاتها متوقفة منذ 02.12.2026. العنوان القديم يعيد 503، والجديد `energia.serviciosmin.gob.es` لا يستجيب لخوادم GitHub (تأكد 01.01.2027). المطلوب: جلبها من مكان آخر في أوروبا، أو إخفاء إسبانيا مؤقتًا. القرار لنشوان.
