# Category Workspace Professional — Screen Documentation

**Version:** 3.0.0 · **Platform shown:** Android · **Scope:** Week 6 & Week 7

[Back to project README](../README.md)

## دليل الواجهات | Screen guide

يوثّق هذا الملف خمس لقطات فعلية من التطبيق على الهاتف. تم إخفاء البريد الإلكتروني في لقطتي مساحة العمل وتأكيد الخروج قبل نشر الصور في المستودع العام؛ لم تُعدّل بقية عناصر الواجهات. أرقام الأقسام وحالة المزامنة في الصور تخص لحظة الالتقاط، وليست قيمًا ثابتة.

## 01 — Sign in | تسجيل الدخول

<img src="screenshots/01-login-dark-en.jpg" alt="English sign-in screen in dark mode" width="300">

**الغرض:** تمكين المستخدم من الوصول إلى مساحة العمل بحساب مصادق عليه.

- حقل البريد الإلكتروني وكلمة المرور، وزر إظهار/إخفاء كلمة المرور.
- زر **Sign in** ورابط إنشاء حساب جديد.
- زر الإعدادات المتاح قبل تسجيل الدخول.
- تحذير واضح بأن اتصال HTTP غير مشفر؛ الحسابات التجريبية فقط.
- المظهر الداكن واللغة الإنجليزية (LTR).

**الارتباط بالواجب:** AuthRepository، AuthController، Dio، AuthInterceptor، GetStorage، ومسارات المصادقة.

**English:** Sign-in form with password visibility, registration navigation, pre-login settings, and a classroom HTTP warning. First-time authentication requires a reachable server.

## 02 — Settings | الإعدادات

<img src="screenshots/02-settings-dark-ar.jpg" alt="Arabic settings screen in dark mode" width="300">

**الغرض:** تخصيص واجهة التطبيق وتشخيص الاتصال.

- اختيار العربية أو الإنجليزية، مع اتجاه RTL أو LTR حسب اللغة.
- اختيار المظهر الداكن أو الفاتح أو حسب النظام، وحفظ التفضيلات محليًا.
- عرض محرك التخزين الحالي **Drift / SQLite**.
- عرض عنوان الخادم وحالة الوصول إليه وزر فحص الاتصال.
- معلومات التطبيق والتحذير من استخدام HTTP غير المشفر.

**الارتباط بالواجب:** NetworkService وفحص HTTP HEAD، مع ميزات إضافية للتخصيص. عرض Drift في هذه الصورة لا يثبت تجربة Hive؛ يتم التبديل بين المحركين في `lib/main.dart`.

**English:** Localized settings for language, theme and connection diagnostics. The active engine is displayed, not switched from this screen.

## 03 — Workspace | مساحة العمل

<img src="screenshots/03-workspace-light-ar.jpg" alt="Arabic categories workspace in light mode" width="300">

**الغرض:** إدارة الأقسام ومراقبة حالة البيانات والمزامنة.

| العنصر | الوظيفة |
| --- | --- |
| Drift / SQLite | محرك التخزين المحلي النشط |
| الخادم متاح | استجابة فحص إمكانية الوصول إلى الخادم |
| الأقسام الظاهرة | عدد السجلات الظاهرة بحسب الحالة العامة للقائمة |
| متزامن | عدد الأقسام المتزامنة |
| معلّق | عمليات لم تُستكمل مزامنتها |
| قيد الحذف | طلبات حذف نهائي معلقة |
| زامن الآن | بدء دورة المزامنة يدويًا |
| آخر جلب | وقت آخر جلب ناجح للبيانات |
| البحث والتصفية | البحث وتصفية الأقسام حسب حالة المزامنة |
| قسم جديد | فتح واجهة إضافة قسم |

تعرض اللقطة ثلاثة أقسام ظاهرة ومتزامنة، وصفر عمليات معلقة أو قيد الحذف. الصفحة تستخدم المظهر الفاتح والعربية.

**الارتباط بالواجب:** CategoryController، Obx، CategoryRepository، SyncStatus، وإحصائيات المزامنة.

**English:** Category dashboard showing the active engine, server reachability, counters, manual sync, search, filters and category creation. The snapshot shows three synchronized records.

## 04 — Sign-out confirmation | تأكيد تسجيل الخروج

<img src="screenshots/04-logout-confirmation-ar.jpg" alt="Arabic confirmation dialog for signing out" width="300">

**الغرض:** تفادي الخروج غير المقصود وتوضيح مصير البيانات.

- **إلغاء:** البقاء في مساحة العمل.
- **تسجيل الخروج:** تأكيد إنهاء الجلسة.
- تنص رسالة النافذة على بقاء البيانات المحلية معزولة للحساب نفسه. هذا عزل على مستوى التطبيق، وليس تشفيرًا للبيانات.

**الارتباط بالواجب:** إدارة الجلسة وحماية المسارات؛ وتخزين البيانات المرتبطة بالحساب.

**English:** Confirmation dialog explains that ending the session retains account-scoped local data. This is not an assertion of encryption or server-side tenant isolation.

## 05 — Dual deletion | الحذف المزدوج

<img src="screenshots/05-dual-delete-ar.jpg" alt="Arabic category deletion dialog with two choices" width="300">

**الغرض:** الفصل بين حذف النسخة المحلية وحذف السجل على الخادم.

| الخيار | السلوك المقصود |
| --- | --- |
| إزالة من هذا الجهاز فقط | إزالة النسخة المحلية دون إرسال DELETE. يمكن أن تعود نسخة الخادم عند المزامنة. |
| حذف نهائي | إخفاء السجل محليًا وإرسال طلب DELETE عند توفر الاتصال، مع الاحتفاظ بحالة `pendingDelete` حتى المعالجة بالنسبة للسجلات المتزامنة سابقًا. |
| إلغاء | إغلاق النافذة دون تنفيذ الحذف. |

قد يُلغى سجل لم يُرسل إلى الخادم محليًا دون طلب DELETE. لا تحذف سجلات الآخرين على خادم الواجب المشترك؛ اقتصر على السجلات التجريبية الخاصة بك.

**الارتباط بالواجب:** CategoryLocalSource، Offline-First Sync، SyncStatus، ونافذة الحذف المزدوج.

**English:** The dialog distinguishes local-only removal (no server DELETE) from permanent removal (queued server deletion when necessary). Use only your disposable test records.

## مصفوفة الإثبات | Evidence and verification

| الوظيفة | ما يثبته التوثيق |
| --- | --- |
| واجهة المصادقة | شاشة تسجيل الدخول ظاهرة بالفعل؛ لا تعرض اللقطة استجابة تسجيل الدخول نفسها. |
| الترجمة والمظهر | وجود واجهات عربية وإنجليزية، ولقطات في المظهرين الفاتح والداكن. |
| مراقبة الاتصال | عرض حالة الخادم متاح وعنوان API وزر إعادة الفحص. |
| إحصائيات المزامنة | ظهور ثلاثة سجلات متزامنة في لقطة مساحة العمل. |
| Drift | يظهر بصفته المحرك الحالي. |
| الحذف المزدوج | ظهور الخيارين وشرح الفرق بينهما. |
| تسجيل الخروج | ظهور نافذة التأكيد. |
| Hive، المزامنة بعد انقطاع الشبكة، Rollback | تتطلب اختبارات تشغيل إضافية؛ الصور الحالية لا تثبت نتائجها. |

### اختبار عملي مقترح

1. سجّل الدخول بحساب تجريبي، وأضف قسمًا خاصًا بالاختبار.
2. أوقف الاتصال، ثم أضف أو عدّل قسمًا وتحقق من شارات العمليات المعلقة.
3. أعد فتح التطبيق بدون اتصال للتحقق من بقاء التغييرات محليًا.
4. أعد الاتصال وراقب المزامنة التلقائية، ثم تحقق من بيانات الخادم.
5. اختبر الإزالة المحلية والحذف النهائي على سجلاتك التجريبية.
6. بعد تسوية العمليات المعلقة، غيّر `useHiveStorage` إلى `true` في `lib/main.dart` وأعد تشغيل التطبيق وكرر الاختبارات.
7. تحقق من تغيير اللغة والمظهر واستمرار التفضيلات بعد إعادة التشغيل.

## حدود الاستخدام | Security and scope

الخادم التعليمي الحالي يستخدم HTTP في إعدادات النسخة المعروضة. لا تستخدم بيانات حقيقية أو كلمات مرور معاد استخدامها. يلزم HTTPS وتخزين آمن للتوكنات وضوابط صلاحيات على الخادم واختبارات شاملة قبل الاستخدام التجاري.

للمزيد: [تقرير التنفيذ](../IMPLEMENTATION_REPORT.md) · [تقرير الأسبوع السادس](../WEEK6_IMPLEMENTATION_REPORT.md) · [تقرير الأسبوع السابع](../WEEK7_IMPLEMENTATION_REPORT.md).
