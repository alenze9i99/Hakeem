#!/usr/bin/env python3
"""Pack an already-compiled Hakeem.app bundle into an unsigned .ipa file.

Usage:
    python package_ipa.py path/to/Hakeem.app [output.ipa]

The .app must be produced by Xcode on macOS (compiled for iphoneos).
This script only packages files; it does not compile or sign anything.
"""

import os
import stat
import sys
import zipfile


def package(app_path: str, output_path: str) -> None:
    app_path = os.path.abspath(app_path)
    app_name = os.path.basename(app_path)
    if not app_name.endswith(".app") or not os.path.isdir(app_path):
        raise SystemExit(f"Expected a .app directory: {app_path}")

    info_plist = os.path.join(app_path, "Info.plist")
    if not os.path.isfile(info_plist):
        raise SystemExit(f"Missing Info.plist inside {app_path} — is this a compiled app bundle?")

    output_path = os.path.abspath(output_path)
    os.makedirs(os.path.dirname(output_path), exist_ok=True)

    with zipfile.ZipFile(output_path, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for root, dirs, files in os.walk(app_path):
            dirs[:] = sorted(d for d in dirs if d != "__MACOSX")
            for name in sorted(files):
                if name == ".DS_Store":
                    continue
                full = os.path.join(root, name)
                rel = os.path.relpath(full, app_path).replace(os.sep, "/")
                arcname = f"Payload/{app_name}/{rel}"
                zi = zipfile.ZipInfo(arcname)
                st = os.stat(full)
                # Preserve Unix permissions (executable bit of the Mach-O binary matters).
                zi.external_attr = (stat.S_IMODE(st.st_mode) & 0xFFFF) << 16
                zi.compress_type = zipfile.ZIP_DEFLATED
                zi.date_time = (2000, 1, 1, 0, 0, 0)
                with open(full, "rb") as fh, zf.open(zi, "w") as out:
                    out.write(fh.read())

    with zipfile.ZipFile(output_path, "r") as zf:
        names = zf.namelist()
        expected = f"Payload/{app_name}/Info.plist"
        if expected not in names:
            raise SystemExit(f"Verification failed: {expected} missing from {output_path}")
        print(f"OK: {output_path} ({os.path.getsize(output_path):,} bytes, {len(names)} files)")
        print(f"Root entry: Payload/{app_name}/")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    app = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.getcwd(), "Hakeem-unsigned.ipa")
    package(app, out)
