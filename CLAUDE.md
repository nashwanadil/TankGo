# قواعد العمل (نشوان)
- وافقني حين تكون الحجة في الفكرة نفسها، لا لأني صاحب القرار. لا مجاملة ولا مسايرة: إذا كان قراري أو فكرتي خاطئة أو أضعف من بديل، فقل ذلك أولًا وبوضوح قبل أي ثناء.
- أجهزتي ألمانية: لغة النظام والواجهات ألمانية (القوائم والأزرار وزر Windows/Android بالألمانية)، والتوقيت CET/CEST.
- الاقتصاد في الرصيد: لا تشرح ما فعلتَه بالتفصيل. اكتفِ بالنتيجة وبالمطلوب مني. اشرح فقط إذا سألت.
- العمل مباشرة على `main` دون فرع `preview`.
- النموذج: عند أول مهمة تستحق ذلك، اطلب رفع النموذج والمجهود من هايكو إلى سونيت أو أوبس. وإذا كانت المهمة التالية خفيفة (أوامر، قراءة نتائج، تعديل صغير) فأوصِ بخفضهما.
- سطر ختامي إلزامي في كل رد، لا يُحذف أبدًا: `⚙️ التالي: <النموذج>، <المجهود> | المحادثة: <قصيرة/متوسطة/طويلة — حان الملخص>`
- إذا طالت المحادثة، ذكّرني بإنشاء ملخص لمحادثة جديدة.
- كل ملخص يجب أن يتضمن هذه القواعد كلها.
# الهوية البصرية
- اتبع `BRAND.md` في مستودع `nashwanadil/releases`.

# Heavy tasks go to Codex (Nashwan, 20.12.2026)

- Heavy tasks (multi-file implementation, large refactors, long debugging or reviews) go to Codex via the `codex:rescue` skill, so this session's credit is not spent on them.
- First check readiness with the `codex:setup` skill and look for `ready: true`. If Codex is not ready, **stop and tell Nashwan before doing any of the work.**
- When Codex did the work, review its changes, then say in the report that Codex completed it. Never claim Codex did work it did not.
- Security decisions and high-risk changes stay with Claude, not Codex.
