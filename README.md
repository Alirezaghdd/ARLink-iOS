# ARLink for iPhone

نسخه آیفون ARLink. با Apple ID رایگان و بدون مک نصب می‌شود.

## ساخت فایل IPA (یک‌بار، روی GitHub)
1. در github.com یک حساب بسازید و یک Repository جدید و **Public** با نام ARLink بسازید.
2. همه فایل‌های همین پوشه را داخل ریپو آپلود کنید (Add file > Upload files). پوشه مخفی `.github` هم باید آپلود شود.
   اگر `.github` آپلود نشد: Add file > Create new file، اسم فایل را `.github/workflows/build.yml` بنویسید و محتوای همان فایل را کپی کنید.
3. تب **Actions** > **Build IPA** > **Run workflow**. حدود ۵ دقیقه صبر کنید.
4. وارد اجرای تمام‌شده شوید و پایین صفحه، در **Artifacts**، فایل `ARLink-unsigned-ipa` را دانلود کنید و از حالت زیپ دربیاورید (`ARLink.ipa`).

## نصب روی آیفون (با ویندوز)
1. iTunes و iCloud را از سایت Apple نصب کنید (نسخه Microsoft Store کار نمی‌کند). سپس Sideloadly را نصب کنید.
2. آیفون را با کابل وصل کنید و `ARLink.ipa` را داخل Sideloadly بکشید.
3. Apple ID خود را بزنید و Start را بزنید.
4. روی آیفون: Settings > Privacy & Security > Developer Mode را روشن کنید (و ریستارت). بعد Settings > General > VPN & Device Management > اپل‌آیدی خودتان > Trust.
5. با Apple ID رایگان، برنامه بعد از ۷ روز منقضی می‌شود. دوباره با Sideloadly نصبش کنید (یا Auto Refresh را در Sideloadly فعال کنید).

## استفاده
1. IP و Port پروکسی، نام Wi-Fi (و رمزش، اگر لازم است) را وارد کنید.
2. روی دایره بزنید، ادامه را بزنید. Safari: Allow. سپس Settings > Profile Downloaded > Install.
3. وقتی پروکسی فعال شد دایره سبز می‌شود.
4. قطع اتصال: Settings > General > VPN & Device Management > ARLink > Remove Profile.
