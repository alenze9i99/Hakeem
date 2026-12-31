#!/usr/bin/env bash
# تجميع تطبيق حَكِيم بصيغة IPA بدون توقيع أو شهادة (يتطلب Xcode على Mac)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

BUILD_DIR="$ROOT/build"
DERIVED="$BUILD_DIR/DerivedData"
APP="$DERIVED/Build/Products/Release-iphoneos/Hakeem.app"
PAYLOAD="$BUILD_DIR/Payload"
IPA="$ROOT/Hakeem-unsigned.ipa"

echo "==> تنظيف المخرجات السابقة"
rm -rf "$PAYLOAD" "$IPA"
mkdir -p "$PAYLOAD"

echo "==> بناء Hakeem.app بدون توقيع"
xcodebuild clean build \
  -project "$ROOT/Hakeem.xcodeproj" \
  -scheme Hakeem \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath "$DERIVED" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  PROVISIONING_PROFILE_SPECIFIER="" \
  SKIP_INSTALL=NO

if [ ! -d "$APP" ]; then
  echo "خطأ: لم يتم العثور على $APP" >&2
  exit 1
fi

echo "==> تجميع IPA (Payload/Hakeem.app)"
cp -R "$APP" "$PAYLOAD/Hakeem.app"
(cd "$BUILD_DIR" && zip -qry "$IPA" Payload -x "*.DS_Store")

echo "==> التحقق من البنية"
unzip -l "$IPA" | head -20
echo
echo "تم إنشاء: $IPA"
echo "حالة التوقيع:"
codesign -dv "$APP" 2>&1 || echo "غير موقّع (كما هو مطلوب)"
