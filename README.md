# KGlass App Starter

KDE Plasma 6 için modern, buzlu cam (glassmorphism) tasarımlı uygulama başlatıcısı (Plasmoid).

## Özellikler

- **Buzlu Cam Tasarım**: Açık Buzlu Cam, Koyu Buzlu Cam veya Plasma temasına göre otomatik uyarlanan modern yuvarlatılmış kart.
- **Canlı Arama (KRunner)**: Üstteki arama çubuğu ile uygulamalar, dosyalar, hesap makinesi ve web kısayollarında anında arama.
- **Önerilenler (Sabitlenenler)**: 4×3 ızgara düzeninde sık kullanılan / sabitlenen uygulamalar (sağ tık ile sabitleme/kaldırma destekli).
- **Tüm Uygulamalar**: Tek tıkla tüm yüklü uygulamalara alfabetik ve kaydırılabilir ızgara görünümünde erişim.
- **Son Kullanılanlar**: Son açılan belgelerinize (`.docx`, `.png`, `.xlsx` vb.) hızlı erişim.
- **Alt Çubuk**: Yuvarlak kullanıcı profil fotoğrafı ve kullanıcı adı, Güç seçenekleri menüsü (Kilitle, Uyku, Oturumu Kapat, Yeniden Başlat, Kapat) ve Sistem Ayarları kısayolu.
- **Özelleştirilebilir Ayarlar**: Cam teması, saydamlık oranı, köşe yuvarlaklığı, panel simgesi ve gösterilecek öğe sayıları widget ayarlarından değiştirilebilir.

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
- Qt 6 (`QtQuick`, `QtQuick.Effects`)
- `kpackagetool6`
