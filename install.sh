#!/usr/bin/env bash
# KGlass Uygulama Başlatıcı — eski sürümü temizleyip kurar/günceller ve Plasma'yı yeniler (sudo gerekmez).
set -euo pipefail

REPO_URL="https://github.com/SIRIUS-B1T3/kglassappstarter"
TARBALL_URL="https://github.com/SIRIUS-B1T3/kglassappstarter/archive/refs/heads/main.tar.gz"
PLUGIN_ID="com.github.sirius.kglassappstarter"
TMP_DIR=""

cleanup() {
    if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
        rm -rf "$TMP_DIR"
    fi
}
trap cleanup EXIT

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Hata: kpackagetool6 bulunamadı. KDE Plasma 6 kurulu olduğundan emin olun." >&2
    exit 1
fi

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
PKG_DIR=""

if [[ -n "$SCRIPT_PATH" && -f "$SCRIPT_PATH" ]]; then
    SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
    if [[ -f "$SCRIPT_DIR/package/metadata.json" ]]; then
        PKG_DIR="$SCRIPT_DIR/package"
    fi
fi

# Tek komutla (curl | bash) çalıştırıldığında depoyu geçici dizine indir
if [[ -z "$PKG_DIR" ]]; then
    TMP_DIR="$(mktemp -d)"
    echo "KGlass Uygulama Başlatıcı indiriliyor..."
    if command -v git >/dev/null 2>&1; then
        git clone --depth=1 "$REPO_URL.git" "$TMP_DIR/repo" >/dev/null 2>&1
        PKG_DIR="$TMP_DIR/repo/package"
    elif command -v curl >/dev/null 2>&1 && command -v tar >/dev/null 2>&1; then
        curl -fsSL "$TARBALL_URL" | tar -xz -C "$TMP_DIR"
        PKG_DIR="$TMP_DIR/kglassappstarter-main/package"
    else
        echo "Hata: İndirmek için git veya curl+tar gerekli." >&2
        exit 1
    fi
fi

# kglasscontrol yöntemi: önce yükseltmeyi dene, hata olursa eski paketi temizleyip sıfırdan kur
kpackagetool6 -t Plasma/Applet -u "$PKG_DIR" >/dev/null 2>&1 || {
    kpackagetool6 -t Plasma/Applet -r "$PLUGIN_ID" >/dev/null 2>&1 || true
    rm -rf "$HOME/.local/share/plasma/plasmoids/$PLUGIN_ID"
    kpackagetool6 -t Plasma/Applet -i "$PKG_DIR"
}

# Yerel KWin canlı yuvarlatılmış bulanıklık eklentisini (KWindowEffects) önbellekli derleyip kur
BLUR_SRC="$(dirname "$PKG_DIR")/blur"
INSTALLED_DIR="$HOME/.local/share/plasma/plasmoids/$PLUGIN_ID"
BLUR_CACHE_DIR="$HOME/.cache/kglassappstarter/blur"

if [[ -f "$BLUR_SRC/CMakeLists.txt" ]]; then
    QT_VER="$(qmake6 -query QT_VERSION 2>/dev/null || echo 'unknown')"
    SRC_HASH="$(
        {
            printf 'qt=%s\n' "$QT_VER"
            for f in CMakeLists.txt kglassblur.h kglassblur.cpp qmldir; do
                if [[ -f "$BLUR_SRC/$f" ]]; then
                    sha256sum "$BLUR_SRC/$f" | awk '{print $1}'
                fi
            done
        } | sha256sum | awk '{print $1}'
    )"

    mkdir -p "$INSTALLED_DIR/contents/ui/blur"
    rm -f "$INSTALLED_DIR/contents/ui/blur/libkglassblur.so"

    if [[ -f "$BLUR_CACHE_DIR/libkglassappstarterblur.so" && -f "$BLUR_CACHE_DIR/.build_hash" ]] \
       && [[ "$(cat "$BLUR_CACHE_DIR/.build_hash" 2>/dev/null || true)" == "$SRC_HASH" ]]; then
        cp -f "$BLUR_CACHE_DIR/libkglassappstarterblur.so" "$BLUR_SRC/qmldir" "$INSTALLED_DIR/contents/ui/blur/"
        echo "Canlı KWin bulanıklık eklentisi önbellekten yüklendi (yeniden derleme gerekmedi)."
    elif command -v cmake >/dev/null 2>&1; then
        BLUR_BUILD="$(mktemp -d)"
        CMAKE_GEN=()
        if command -v ninja >/dev/null 2>&1; then
            CMAKE_GEN=(-G Ninja)
        fi
        echo "Canlı KWin bulanıklık eklentisi derleniyor..."
        if cmake -S "$BLUR_SRC" -B "$BLUR_BUILD" "${CMAKE_GEN[@]}" -DCMAKE_BUILD_TYPE=Release >/dev/null 2>"$BLUR_BUILD/err.log" \
           && cmake --build "$BLUR_BUILD" --parallel >/dev/null 2>>"$BLUR_BUILD/err.log"; then
            mkdir -p "$BLUR_CACHE_DIR"
            cp -f "$BLUR_BUILD/libkglassappstarterblur.so" "$BLUR_CACHE_DIR/libkglassappstarterblur.so"
            printf '%s\n' "$SRC_HASH" > "$BLUR_CACHE_DIR/.build_hash"
            cp -f "$BLUR_BUILD/libkglassappstarterblur.so" "$BLUR_SRC/qmldir" "$INSTALLED_DIR/contents/ui/blur/"
            echo "Canlı KWin bulanıklık eklentisi derlendi ve önbelleğe alındı."
        else
            echo "Uyarı: KWin bulanıklık eklentisi derlenemedi."
            tail -n 5 "$BLUR_BUILD/err.log" 2>/dev/null || true
            echo "  Arch/CachyOS: sudo pacman -S cmake gcc ninja"
            echo "  Fedora:       sudo dnf install cmake gcc-c++ ninja-build kf6-kwindowsystem-devel qt6-qtdeclarative-devel"
            echo "  Ubuntu/Deb:   sudo apt install cmake g++ ninja-build libkf6windowsystem-dev qt6-declarative-dev"
        fi
        rm -rf "$BLUR_BUILD"
    else
        echo "Uyarı: Canlı KWin bulanıklığı için 'cmake' ve C++ derleyicisi gerekli (kurulu değil)."
        echo "  Arch/CachyOS: sudo pacman -S cmake gcc ninja"
        echo "  Fedora:       sudo dnf install cmake gcc-c++ ninja-build kf6-kwindowsystem-devel qt6-qtdeclarative-devel"
        echo "  Ubuntu/Deb:   sudo apt install cmake g++ ninja-build libkf6windowsystem-dev qt6-declarative-dev"
    fi
fi

VER=$(grep -o '"Version"[[:space:]]*:[[:space:]]*"[^"]*"' "$PKG_DIR/metadata.json" 2>/dev/null | head -1 | cut -d'"' -f4 || true)
echo "Kuruldu (v${VER:-son sürüm}). Plasma yenileniyor..."

if systemctl --user is-active --quiet plasma-plasmashell 2>/dev/null; then
    systemctl --user restart plasma-plasmashell
else
    kquitapp6 plasmashell >/dev/null 2>&1 || true
    sleep 1
    nohup plasmashell --no-respawn >/dev/null 2>&1 </dev/null &
fi

echo "Widget panelde/masaüstünde değilse ekleyin: Panel > Sağ Tık > Widget Ekle → 'KGlass Uygulama Başlatıcı'"
