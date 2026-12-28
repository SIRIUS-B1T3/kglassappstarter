# KGlass App Starter

KDE Plasma 6 için modern, buzlu cam (glassmorphism) tasarımlı ve standart KDE Plasma başlatıcı özellikleriyle tam uyumlu uygulama başlatıcısı (Plasmoid).

## Özellikler

- **Buzlu Cam Tasarım**: Çerçevesiz `PlasmaCore.Dialog`, canlı duvar kağıdı bulanıklığı (`GlassBackground`), 5 katmanlı dış gölge, 1 px iç parlaklık ve `4x MSAA` yuvarlatılmış maskeler (Açık / Koyu / Otomatik Plasma teması).
- **Hibrit Canlı Arama ve Web Araması**:
  - `AppsModel` tabanlı anlık, Türkçe karakter (`İ/i`, `I/ı`, `ğ/ş/ü/ö/ç`) uyumlu yerel uygulama araması.
  - `Milou.ResultsModel` (KRunner) ile dosyalar, hesap makinesi, sistem ayarları, yer imleri ve komutlar.
  - Her sorguda güvenli `encodeURIComponent` ile çalışan doğrudan **"Web'de ara"** satırı (Google, DuckDuckGo, Brave Search, Bing, Yandex veya özel URL şablonu).
- **Önerilenler (Sabitlenenler)**: 4×3 ızgara düzeni, sürükle-bırak ile yeniden sıralama, sağ tık cam bağlam menüsü (`.desktop` alt eylemleri, ayrık GPU, panele/masaüstüne ekleme dahil).
- **Tüm Uygulamalar ve Kategoriler**: Sistem `.menu` yapısından dinamik kategori filtreleme şeridi, ızgara/liste görünüm geçişi ve menü düzenleyici kısayolu.
- **Son / Sık Kullanılanlar**: Son veya sık açılan dosyalar, konum kopyalama, klasörde gösterme ve geçmişten kaldırma.
- **Alt Çubuk ve Güç/Oturum Menüsü**: `4x MSAA` yuvarlak kullanıcı avatarı, Sistem Ayarları kısayolu ve sistemin desteklediği tüm oturum eylemleri (Kilitle, Kullanıcı Değiştir, Uyku, Hazırda Beklet, Oturumu Kapat, Yeniden Başlat, Kapat).
- **Tam Klavye ve Erişilebilirlik Desteği**: `Meta` / `Alt+F1` aç/kapa, herhangi bir tuşla arama (*type-to-search*), 4 yönlü ok tuşları, `Home`/`End`, `Enter`, katmanlı `Escape`, `Menu`/`Shift+F10` bağlam menüsü ve `Accessible` tanımları.

## Kurulum

### Tek Komutla Kurulum

```bash
curl -fsSL https://raw.githubusercontent.com/SIRIUS-B1T3/kglassappstarter/main/install.sh | bash
```

### Manuel Kurulum

```bash
git clone https://github.com/SIRIUS-B1T3/kglassappstarter.git
cd kglassappstarter
chmod +x install.sh uninstall.sh
./install.sh
```

Kurulumdan sonra KDE panelinize sağ tıklayıp **Widget Ekle** menüsünden **KGlass Uygulama Başlatıcı** widget'ını ekleyebilirsiniz.

### Hızlı Önizleme (Plasmoid Viewer)

```bash
plasmoidviewer -a com.github.sirius.kglassappstarter
```

## Kaldırma

```bash
./uninstall.sh
```

## Gereksinimler

- KDE Plasma 6.0+
- Qt 6 (`QtQuick`, `QtQuick.Effects`, `org.kde.milou`, `org.kde.plasma.private.kicker`)
- `kpackagetool6`
