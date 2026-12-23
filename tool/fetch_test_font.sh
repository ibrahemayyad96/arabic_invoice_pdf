#!/usr/bin/env sh
# Downloads Noto Naskh Arabic (SIL Open Font License) from Google Fonts into
# test/fonts for the PDF tests and the example. The font is not shipped in
# this package or repository.
set -e
dir="$(dirname "$0")/../test/fonts"
mkdir -p "$dir"
css=$(curl -s -A "Mozilla/4.0" "https://fonts.googleapis.com/css2?family=Noto+Naskh+Arabic:wght@400;700")
regular=$(echo "$css" | grep -o 'https://[^)]*\.ttf' | sed -n 1p)
bold=$(echo "$css" | grep -o 'https://[^)]*\.ttf' | sed -n 2p)
curl -s -o "$dir/NotoNaskhArabic-Regular.ttf" "$regular"
curl -s -o "$dir/NotoNaskhArabic-Bold.ttf" "$bold"
echo "Fonts saved in $dir"
