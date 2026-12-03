<div dir="rtl">

<p align="center">
  <img src="branding/logo.svg" width="96" alt="شعار Nakhla Boost">
</p>

<h1 align="center">Nakhla Boost</h1>

<p align="center">
  أداة ويندوز عربية للقيمرز: تثبيت البرامج، تحسين الأداء، وإعدادات الألعاب من واجهة وحدة.<br>
  كانت تسمى Blazma Boost سابقاً.
</p>

<p align="center">
  <a href="https://github.com/mr-kateba/Blazma-Boost/releases/latest"><img src="https://img.shields.io/github/v/release/mr-kateba/Blazma-Boost?label=%D8%A7%D9%84%D8%A5%D8%B5%D8%AF%D8%A7%D8%B1&color=F5C518" alt="الإصدار"></a>
  <a href="LICENSE"><img src="https://img.shields.io/github/license/mr-kateba/Blazma-Boost?label=%D8%A7%D9%84%D8%AA%D8%B1%D8%AE%D9%8A%D8%B5" alt="الترخيص"></a>
</p>

---

## التشغيل

افتح **PowerShell كمسؤول** (كليك يمين على زر ابدأ ← **Terminal (Admin)**) والصق:

```powershell
irm mr-kateba.github.io/boost | iex
```

لو ما اشتغل الرابط القصير:

```powershell
irm https://github.com/mr-kateba/Blazma-Boost/releases/latest/download/winutil.ps1 | iex
```

**أو حمّله:** نزّل [**NakhlaBoost.zip**](https://github.com/mr-kateba/Blazma-Boost/releases/latest/download/NakhlaBoost.zip)، فك الضغط، وشغّل **Start-NakhlaBoost.bat** (لو طلع «Windows protected your PC» اضغط **More info** ← **Run anyway**). أو ثبّته من [مشغّل Nakhla](https://github.com/mr-kateba/blazma-launcher-releases/releases/latest).

تحسينات الألعاب مباشرة بدون واجهة:

```powershell
& ([ScriptBlock]::Create((irm mr-kateba.github.io/boost))) -Preset Gaming
```

## وش فيه؟

- **واجهة عربية** من اليمين لليسار، ودليل عربي لكل تحسين ([دليل التحسينات](docs-ar/tweaks.md)). وفيه إنجليزي من الإعدادات.
- **مواصفاتي:** المعالج وكرت الشاشة والرامات والتخزين، ويتحقق إذا تعريف كرت الشاشة يحتاج تحديث.
- **الحرارة:** حرارة الكرت والمعالج، وصحة الهارد وSSD، واختبار سرعة القرص.
- **الألعاب:** تعطيل التسجيل في الخلفية، جدولة كرت الشاشة، تقليل البنق.
- **أكثر من 200 برنامج** بضغطة عن طريق WinGet أو Chocolatey.
- **تحسينات ويندوز** قابلة للتراجع، وإدارة التحديثات، وإصلاح مشاكل النظام.
- يتحدّث لحاله: يعطيك تنبيه لما ينزل إصدار جديد.

## لقطات

| التثبيت | التحسينات |
| --- | --- |
| ![التثبيت](docs-ar/screenshots/install_ar.png) | ![التحسينات](docs-ar/screenshots/tweaks_ar.png) |
| **الإعدادات والميزات** | **التحديثات** |
| ![الإعدادات والميزات](docs-ar/screenshots/features_ar.png) | ![التحديثات](docs-ar/screenshots/updates_ar.png) |

## الخصوصية

البرنامج ما يرسل أي بيانات عنك. يتصل بالإنترنت فقط عشان: يشيّك على آخر إصدار من GitHub، وينزّل البرامج اللي تختارها، ويتحقق من تعريف كرت الشاشة لما تطلب.

## البناء من المصدر

```powershell
git clone https://github.com/mr-kateba/Blazma-Boost.git
cd Blazma-Boost
.\Compile.ps1          # يبني winutil.ps1
Invoke-Pester pester   # الاختبارات (Pester 5)
```

| الملف | المحتوى |
|-------|---------|
| `xaml/inputXML.xaml` | تصميم الواجهة ونصوصها العربية |
| `config/themes.json` | ألوان الوضع الداكن والفاتح |
| `config/translations.json` | ترجمة التحسينات والبرامج والفئات |
| `config/tweaks.json` | التحسينات (الألعاب فئتها `Gaming`) |

- **نشر إصدار:** من **Actions** شغّل **Release Nakhla Boost**. يبني `winutil.ps1` و`NakhlaBoost.zip` وينشرهم برقم تاريخ اليوم (`yy.MM.dd`).
- **تحديثات WinUtil:** إجراء **Sync with WinUtil** يفتح كل يوم اثنين Pull Request بآخر تحديثات المشروع الأصلي، ويشيل ملفات WinUtil اللي ما تخص هذا المشروع (قائمة `DROP` في `.github/workflows/upstream-sync.yaml`).
- **دليل التحسينات:** بعد أي تعديل شغّل `.\tools\Build-ArabicGuide.ps1` عشان يتحدث `docs-ar/tweaks.md`.

## الترخيص والشكر

MIT — راجع [LICENSE](LICENSE). تطوير **kateba** ([@mr-kateba](https://github.com/mr-kateba)).
مبني على [WinUtil](https://github.com/ChrisTitusTech/winutil) من **Chris Titus Tech** والمساهمين فيه، وغير تابع له رسمياً.

</div>

---

**English:** Nakhla Boost (formerly Blazma Boost) is an Arabic-first Windows toolbox for gamers, based on [WinUtil](https://github.com/ChrisTitusTech/winutil) by Chris Titus Tech (MIT). Run `irm mr-kateba.github.io/boost | iex` in an administrator PowerShell, or download `NakhlaBoost.zip` from the [latest release](https://github.com/mr-kateba/Blazma-Boost/releases/latest). Build with `./Compile.ps1`, test with `Invoke-Pester pester`.
