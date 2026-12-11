#!/usr/bin/env python3
"""يعدّل مشروع أندرويد المولّد من flutter create: الاسم العربي + توقيع الإصدار."""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"


def fail(msg):
    print("ERROR:", msg)
    sys.exit(1)


# ---------------------------------------------------------------------------
# 1) اسم التطبيق الظاهر
# ---------------------------------------------------------------------------
manifest = ANDROID / "app/src/main/AndroidManifest.xml"
if not manifest.exists():
    fail("AndroidManifest.xml not found")
text = manifest.read_text(encoding="utf-8")
new_text = re.sub(r'android:label="[^"]*"', 'android:label="سيارتي"', text, count=1)
if new_text == text and 'android:label="سيارتي"' not in text:
    fail("could not patch android:label")
manifest.write_text(new_text, encoding="utf-8")
print("label patched")

# ---------------------------------------------------------------------------
# 2) إعدادات التوقيع
# ---------------------------------------------------------------------------
kts = ANDROID / "app/build.gradle.kts"
groovy = ANDROID / "app/build.gradle"

SIGNING_KTS = """
    signingConfigs {
        create("release") {
            storeFile = file(System.getenv("KEYSTORE_PATH") ?: "keystore.p12")
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = System.getenv("KEY_ALIAS")
            keyPassword = System.getenv("KEY_PASSWORD")
            storeType = "PKCS12"
        }
    }
"""

SIGNING_GROOVY = """
    signingConfigs {
        release {
            storeFile file(System.getenv("KEYSTORE_PATH") ?: "keystore.p12")
            storePassword System.getenv("KEYSTORE_PASSWORD")
            keyAlias System.getenv("KEY_ALIAS")
            keyPassword System.getenv("KEY_PASSWORD")
            storeType "PKCS12"
        }
    }
"""


def patch(path: pathlib.Path, signing_block: str, debug_line_pattern: str, replacement: str):
    text = path.read_text(encoding="utf-8")
    if "signingConfigs" in text:
        print("signing config already present in", path.name)
        return
    if "buildTypes {" not in text:
        fail(f"buildTypes block not found in {path.name}")
    # أدخل إعدادات التوقيع قبل buildTypes
    idx = text.index("buildTypes {")
    text = text[:idx] + signing_block.strip("\n") + "\n\n" + text[idx:]
    # استبدل توقيع الديباج بتوقيع الإصدار
    new_text, n = re.subn(debug_line_pattern, replacement, text)
    if n == 0:
        fail(f"debug signing line not found in {path.name}")
    path.write_text(new_text, encoding="utf-8")
    print("signing patched in", path.name)


if kts.exists():
    patch(
        kts,
        SIGNING_KTS,
        r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)',
        'signingConfig = signingConfigs.getByName("release")',
    )
elif groovy.exists():
    patch(
        groovy,
        SIGNING_GROOVY,
        r"signingConfig\s+signingConfigs\.debug",
        "signingConfig signingConfigs.release",
    )
else:
    fail("no build.gradle(.kts) found")

# ---------------------------------------------------------------------------
# 3) تأكيد عدم وجود إذن الإنترنت (خصوصية: التطبيق لا يرسل شيئاً)
# ---------------------------------------------------------------------------
m = manifest.read_text(encoding="utf-8")
if "android.permission.INTERNET" in m:
    print("WARNING: INTERNET permission present")
else:
    print("no INTERNET permission (good)")
print("android patch done")
