# القرآن الكريم — Quran Kareem (SwiftUI iOS / iPadOS)

تطبيق قارئ قرآن كريم بسيط وسريع بتصميم **مصحف المدينة المنورة الكبير بالإطار الأزرق**، مبني بالكامل بلغة **SwiftUI** ليعمل بكامل الشاشة (Edge-to-Edge) على أجهزة iPad و iPhone (بما في ذلك **iPad Air 13-inch** بوضعَي العمودي والأفقي دون أي حواف سوداء).

---

## المزايا

- **اسم التطبيق (`CFBundleDisplayName`)**: `القرآن الكريم`
- **واجهة قراءة كاملة الشاشة (Edge-to-Edge)**:
  - `.ignoresSafeArea()` على خلفية القراءة وإطار المصحف.
  - `UIRequiresFullScreen = false` ودعم جميع الاتجاهات (Portrait / Upside Down / Landscape Left & Right).
  - في الوضع الأفقي على iPad يُعرض المصحف كـ **صفحتين متقابلتين (مصحف مفتوح من اليمين إلى اليسار)** لملء شاشة iPad Air 13-inch بالكامل، وفي الوضع العمودي أو iPhone تُعرض صفحة واحدة كاملة الشاشة.
- **طراز مصحف المدينة المنورة الأزرق (Large-Print)**:
  - إطار هندسي إسلامي مزدوج باللون الأزرق الداكن (`#0B2545`) والأزرق الفيروزي/السماوي (`#5FA8D3`) مع زخارف الزوايا.
  - شريط علوي داخل الإطار يعرض **اسم السورة** و**الجزء**.
  - علامة **الحزب / الربع / النصف / ثلاثة أرباع** على الهامش الخارجي للصفحة.
  - رقم الصفحة بالأرقام العربية الهندية (`١`–`٦٠٤`) أسفل الإطار.
  - معالجة خاصة للصفحتين الأولى والثانية (الفاتحة وبداية البقرة) داخل إطار افتتاحي مزخرف.
- **الميزات فقط**:
  1. **فهرس السور (`فهرس السور`)**: قائمة RTL بجميع السور الـ 114 مع البحث بالاسم أو الرقم والانتقال المباشر لصفحة بداية السورة.
  2. **التقليب والتنقل RTL**: تقليب الصفحات من اليمين إلى اليسار + شريط تمرير سريع + نافذة **الانتقال السريع** برقم الصفحة (`١`–`٦٠٤`) أو الجزء (`١`–`٣٠`).
  3. **علامة مرجعية واحدة دائمة (`علامة مرجعية`)**: تُحفظ في `UserDefaults` مع شريط حريري ظاهر على الصفحة المحفوظة، ويفتح التطبيق مباشرة عليها عند إعادة التشغيل.

---

## الأيقونة (`AppIcon.appiconset` — 1024×1024)

- خلفية زرقاء داكنة (`#0B2545`) مع زخرفة هندسية إسلامية خفيفة وإطار ذهبي/أزرق سماوي.
- عبارة **«قرآن كريم»** متمركزة بخط **الثلث** (`Diwan Thuluth`) بتدرّج أزرق فاتح وذهبي.
- يحتوي المستودع على أيقونة مبدئية صالحة `1024×1024` RGB في:
  `QuranKareem/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png`
- أثناء بناء GitHub Actions على `macos-latest` يُشغَّل السكربت [`scripts/generate_icon.swift`](scripts/generate_icon.swift) باستخدام **CoreText + AppKit** وخط macOS الأصلي **`Diwan Thuluth`** (`/System/Library/Fonts/Supplemental/Diwan Thuluth.ttf`) لإعادة توليد الأيقونة بتشكيل عربي أصلي ودقيق بدون قناة ألفا (opaque PNG).
- يمكنك وضع أي ملف خط ثلث خاص بك في `scripts/fonts/Thuluth.ttf` وسيستخدمه السكربت تلقائياً.

---

## مصدر صور صفحات المصحف (604 صفحات)

يستخدم التطبيق [`QuranKareem/Services/MushafPageLoader.swift`](QuranKareem/Services/MushafPageLoader.swift) لعرض صفحات مصحف المدينة عالية الدقة (`2600×4206` PNG بخلفية شفافة، بدون إطارات مدمجة) عبر ترتيب التحميل التالي:

1. **الذاكرة المؤقتة (Memory Cache)** — `NSCache` مع تحجيم ذكي (Downsampling عبر `ImageIO`) لأداء سلس ودقة Retina عالية.
2. **حزمة محلية مدمجة داخل التطبيق (اختياري للعمل دون إنترنت من أول لحظة)**:
   - المجلد: `QuranKareem/MushafPages/`
   - أسماء الملفات: `001.png` حتى `604.png`
3. **التخزين المحلي الدائم على الجهاز (Disk Cache)** — `Caches/MushafPages/001.png` … `604.png`، بحيث تعمل كل صفحة يتم فتحها **دون اتصال بالإنترنت** بعد ذلك.
4. **التحميل المباشر من CDN عام موثّق مع مصدر احتياطي**:
   - الأساسي: `https://cdn.jsdelivr.net/gh/GovarJabbar/Quran-PNG@master/{001..604}.png`
   - الاحتياطي: `https://raw.githubusercontent.com/GovarJabbar/Quran-PNG/master/{001..604}.png`

> **ملاحظة لإضافة حزمة الصور محلياً (Offline Pack اختياري):**
> المستودع لا يضمّن ملفات الصور الـ 604 (~90 MB) لإبقاء حجم المستودع وملف `.ipa` خفيفاً. إذا رغبت ببناء نسخة تعمل 100% أوفلاين من أول فتح، ضع ملفات `001.png` إلى `604.png` داخل مجلد `QuranKareem/MushafPages/` ثم أعد البناء؛ سيلتقطها XcodeGen والتطبيق تلقائياً.

البيانات المرجعية للـ 114 سورة و30 جزءاً و240 ربع حزب و604 صفحات مدمجة محلياً داخل [`QuranKareem/Resources/QuranMeta.json`](QuranKareem/Resources/QuranMeta.json) ولا تتطلب اتصالاً بالإنترنت.

---

## الألوان

| الاستخدام | اللون |
| --- | --- |
| اللون الأساسي (Dark Blue) | `#0B2545` |
| اللون الثانوي/التأكيد (Light Blue) | `#5FA8D3` |
| ورق المصحف | `#F7FAFD` |
| الزخارف الذهبية الخفيفة | `#C9A45C` |

---

## التوافق والتوقيع (`SideStore` & `.p12 + .mobileprovision`)

- **Bundle Identifier**: `com.almutawkil.qurankareem`
- **iOS Deployment Target**: `16.0` (يدعم iPhone و iPad)
- **بدون أي Entitlements مدفوعة** (لا Push Notifications، لا App Groups، لا iCloud).
- البناء غير موقّع (`CODE_SIGNING_ALLOWED=NO`)، ما يسمح بإعادة توقيع ملف `QuranKareem.ipa` مباشرة باستخدام **SideStore** أو بشهادة مطوّر مدفوعة (`.p12` + `.mobileprovision`).

---

## البناء التلقائي عبر GitHub Actions (XcodeGen)

- ملف التوليد: [`project.yml`](project.yml)
- مسار العمل: [`.github/workflows/build-ipa.yml`](.github/workflows/build-ipa.yml)

عند كل `push` على فرع `main` (أو تشغيل يدوي من تبويب **Actions**):
1. يُثبَّت `xcodegen` عبر Homebrew.
2. تُولَّد أيقونة `AppIcon.png` (`1024×1024`) بخط **Diwan Thuluth**.
3. يُولَّد مشروع `QuranKareem.xcodeproj`.
4. يُبنى التطبيق بصيغة Release غير موقّعة (`CODE_SIGNING_ALLOWED=NO`).
5. يُضغط `Payload/QuranKareem.app` داخل `QuranKareem.ipa`.
6. يُرفع `QuranKareem.ipa` كـ **Artifact** باسم `QuranKareem-IPA` (مع رفع الأيقونة باسم `AppIcon-PNG` للمعاينة).