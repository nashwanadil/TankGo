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

- Heavy work (multi-file implementation, large refactors, test suites, long debugging or reviews) goes to Codex via `codex:rescue`. Small edits (one file, a few lines) are done directly.
- Brief Codex with the task, boundaries and acceptance criteria. Review its changes and run the required tests before reporting.
- Opus decides and does not delegate: architecture, security, auth, permissions, data storage, migrations, payments, deployment config, secrets, unclear multi-system changes. Opus sets boundaries before any safe part goes to Codex.
- Before a Codex task, check `codex:setup` for `ready: true`. If not ready, stop and tell Nashwan before doing any of that task. Never do it silently instead.
- Report "Codex completed the task" only if Codex ran and Claude checked the changes and tests. If Codex was not used, say so.
- When delegating, remind Nashwan occasionally that `/codex:status` shows progress and `/codex:result` shows the result. Not in every reply.
- Follow this repo's Git, coordination, review and deployment rules.
