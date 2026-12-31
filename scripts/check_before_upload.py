#!/usr/bin/env python3
"""Check that the current folder has the exact structure GitHub Actions expects.

Run from inside the Hakeem folder on Windows:
    python scripts\\check_before_upload.py
"""

import os
import sys

REQUIRED = [
    "Hakeem.xcodeproj/project.pbxproj",
    "Hakeem.xcodeproj/xcshareddata/xcschemes/Hakeem.xcscheme",
    "Hakeem/HakeemApp.swift",
    "Hakeem/ContentView.swift",
    "Hakeem/Info.plist",
    "Hakeem/Resources/quran_uthmani.json",
    "Hakeem/Resources/hafs.18.ttf",
    "Hakeem/Assets.xcassets/AppIcon.appiconset/Icon-1024.png",
    ".github/workflows/build-unsigned-ipa.yml",
]


def main() -> int:
    missing = [p for p in REQUIRED if not os.path.isfile(p)]
    if missing:
        print("الهيكل غير مكتمل. الملفات الناقصة في جذر المجلد الحالي:")
        for m in missing:
            print("  -", m)
        print("\nتأكد أنك داخل مجلد Hakeem وأنك ترفع المحتويات مباشرة إلى جذر المستودع.")
        return 1
    print("OK: الهيكل صحيح وجاهز للرفع إلى GitHub.")
    print("ارفع محتويات هذا المجلد (وليس المجلد نفسه) إلى جذر المستودع.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
