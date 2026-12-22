#!/usr/bin/env bash
# يسوّي صفحات المصحف المطبوع (604 صفحة) من ملف مجمع الملك فهد الرسمي.
# المصدر: https://qurancomplex.gov.sa/mushaf-printing
# (مسموح استعماله مجاناً بالبرامج الحاسوبية ومواقع الإنترنت داخل المملكة وخارجها).
# الملف ما يتغيّر: نتأكد من بصمته (SHA-256 المنشورة بنفس الصفحة) قبل أي شي،
# وكل صفحة تنرسم مثل ما هي بدون أي تعديل.
#
# الاستعمال: tool/mushaf_pages.sh [مجلد الإخراج] [ملف zip إذا نازل قبل]
# إذا صار أي خطأ: يمسح الصفحات الناقصة ويطلع بدون ما يوقف البناء
# (التطبيق ما يعرض المصحف المطبوع إلا إذا info.json موجود والصفحات 604).
set -u
OUT="${1:-android/mushaf_pages/src/main/assets/mushaf}"
ZIP="${2:-}"
URL="https://qurancomplex.gov.sa/files/downloads/1441-mushaf-hafs-ai.zip"
SHA="c2fa8d93a7c4f689b58eb32756e1ae56cd1b7ce4826f63e09723be8b092224fb"
DPI=200
WORK="$(mktemp -d)"
mkdir -p "$OUT"

fail() {
  echo "تنبيه: صفحات المصحف المطبوع ما تسوّت ($1). التطبيق يكمل بدونها."
  rm -f "$OUT"/*.webp "$OUT/info.json"
  rm -rf "$WORK"
  exit 0
}

sha256() {
  if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

if [ -z "$ZIP" ]; then
  ZIP="$WORK/mushaf.zip"
  ok=0
  for i in 1 2 3 4; do
    if curl -fsSL -A "AljoodiAppBuild/1.0" -o "$ZIP" "$URL"; then ok=1; break; fi
    sleep $((i * 10))
  done
  [ "$ok" = 1 ] || fail "ما نزل الملف"
fi
[ "$(sha256 "$ZIP")" = "$SHA" ] || fail "بصمة الملف ما تطابق بصمة المجمع"

unzip -q "$ZIP" -d "$WORK" || fail "ما انفتح الملف"
DIR="$WORK/1441-mushaf-hafs-ai"
command -v pdftoppm >/dev/null || fail "pdftoppm مو موجود"

for p in $(seq 1 604); do
  n=$(printf "%03d" "$p")
  src="$DIR/${n}___Hafs39__DM.ai"
  [ -f "$src" ] || fail "الصفحة $n ناقصة"
  pdftoppm -r "$DPI" -png -singlefile "$src" "$WORK/p$n" || fail "الصفحة $n ما انرسمت"
  if command -v cwebp >/dev/null; then
    cwebp -quiet -lossless -z 6 "$WORK/p$n.png" -o "$OUT/p$n.webp" || fail "الصفحة $n"
  else
    python3 -I -c "import sys;from PIL import Image;Image.open(sys.argv[1]).convert('RGB').save(sys.argv[2],'WEBP',lossless=True,method=4)" \
      "$WORK/p$n.png" "$OUT/p$n.webp" || fail "الصفحة $n"
  fi
  rm -f "$WORK/p$n.png"
done

count=$(ls "$OUT"/p*.webp | wc -l | tr -d ' ')
[ "$count" = 604 ] || fail "عدد الصفحات $count"
cat > "$OUT/info.json" <<JSON
{"pages":604,"source":"KFGQPC Madinah Mushaf (Hafs) 1441","sha256":"$SHA","dpi":$DPI}
JSON
echo "صفحات المصحف المطبوع جاهزة: $count صفحة، $(du -sh "$OUT" | cut -f1)"
rm -rf "$WORK"
