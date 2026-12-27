#!/usr/bin/env bash
set -euo pipefail

PLUGIN_ID="com.github.sirius.kglassappstarter"

if ! command -v kpackagetool6 >/dev/null 2>&1; then
    echo "Hata: kpackagetool6 bulunamadı." >&2
    exit 1
fi

kpackagetool6 --type Plasma/Applet --remove "$PLUGIN_ID"
echo "KGlass Uygulama Başlatıcı kaldırıldı."
