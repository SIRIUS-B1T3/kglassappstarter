# KGlass App Starter

KDE Plasma 6 için modern, buzlu cam (glassmorphism) tasarımlı, tam akıcı animasyonlu ve standart KDE Plasma başlatıcı özellikleriyle uyumlu uygulama başlatıcısı (Plasmoid).

## Özellikler

- **Buzlu Cam Tasarım ve Hareket Sistemi**:
  - Çerçevesiz `PlasmaCore.Dialog`, canlı duvar kağıdı bulanıklığı (`GlassBackground`), 5 katmanlı dış gölge, 1 px iç parlaklık ve `4x MSAA` yuvarlatılmış maskeler.
  - Karanlık / Aydınlık / Otomatik tema desteği ve her iki tema için ayrı özelleştirilebilir arka plan rengi (`ColorDialog`).
  - KDE sistem animasyon hızı (*Reduced Motion*) ile tam uyumlu merkezi hareket sistemi.
  - 1:1 tam kare, özel hover efektsiz yerel Plasma panel başlatıcı butonu.
- **Akıllı Hibrit Arama ve Web Araması**:
  - `AppsModel` tabanlı anlık, Türkçe karakter (`İ/i`, `I/ı`, `ğ/ş/ü/ö/ç`), baş harf (`vsc`, `sa`) ve bulanık (*fuzzy*) eşleşmeli uygulama araması.
  - `Milou.ResultsModel` (KRunner) ile dosyalar, hesap makinesi, sistem ayarları, yer imleri ve komutlar.
  - Hesap makinesi/KRunner sonuçlarında tek tık veya `Ctrl+C` ile panoya kopyalama + 2 saniyelik buzlu cam bildirim (`GlassToast`).
  - Her sorguda güvenli `encodeURIComponent` ile çalışan doğrudan **"Web'de ara"** satırı (Google, DuckDuckGo, Brave Search, Bing, Yandex veya `%s` özel URL şablonu).
- **Ana Ekran Hiyerarşisi ve 2B Sürükle-Bırak Klasörleme**:
  - **Uygulamalar**: Sabitlenmiş uygulamalar, tüm satır ve sütunlar arası akıcı animasyonlu 2B sürükle-bırak klasör oluşturma, 2×2 canlı mini simge önizlemesi, 6 renkli klasör vurgusu, klasör içi sürükleyerek sıralama, dışarı sürükleyip çıkarma, satır içi yeniden adlandırma ve tek tıkla dağıtma.
  - **Önerilenler**: Bağlamsal önerilen uygulamalar bölümü.
  - **Son / Sık Kullanılanlar**: Özgün dosya geçmişi, konum kopyalama, klasörde gösterme ve geçmişten kaldırma.
  - **Hızlı Yerler Çubuğu**: Ayarlardan tek tek özelleştirilebilen *Ev, İndirilenler, Belgeler, Masaüstü, Terminal, Dosya Yöneticisi* kısayolları.
- **Kategorili Tüm Uygulamalar**:
  - Her kategori başlığının altında doğrudan çalıştırılabilir uygulamalar, üst kategori filtre şeridi, ızgara/liste geçişi, Türkçe alfabe uyumlu (`#`, `A–Z`) tıklama ve sürükleme destekli hızlı atlama şeridi ve yeni kurulan uygulamalar için **"Yeni"** rozeti.
- **Konumlandırma, Boyutlandırma ve Yaşam Döngüsü**:
  - `kglasscontrol` uyumlu panel hizalama, ortalama, sabit ekran konumu ve 4 panel kenarı desteği.
  - Kenar ve köşelerden 8 yönlü dinamik yeniden boyutlandırma (`380×460` minimum boyut korumalı) ve *Kompakt / Dengeli / Geniş* ızgara yoğunluğu profilleri.
  - Görsel sistem simge seçicisi (`IconDialog`), atomik şema doğrulamalı JSON ayar/klasör yedekleme ve geri yükleme (`FileDialog`), isteğe bağlı yıkıcı güç eylemi onay şeridi ve yalnızca kullanıcı onayıyla çalışan GitHub sürüm güncelleyici.
- **Klavye Kısayolları**: `Meta`/`Alt+F1` aç/kapa, herhangi bir tuşla arama (*type-to-search*), `Ctrl+1..9` hızlı başlatma, `Ctrl+C` arama sonucunu kopyalama, katmanlı `Escape`, `Home`/`End`/`PageUp`/`PageDown` ve `Menu`/`Shift+F10`.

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
- Qt 6 (`QtQuick`, `QtQuick.Effects`, `QtQuick.Dialogs`, `org.kde.iconthemes`, `org.kde.milou`, `org.kde.plasma.private.kicker`)
- `kpackagetool6`
