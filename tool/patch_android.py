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


def strip_block(text, marker):
    """يحذف كتلة تبدأ بـ marker وتنتهي بالقوس المطابق."""
    idx = text.find(marker)
    if idx < 0:
        return text, False
    start = text.index("{", idx)
    depth = 0
    i = start
    while i < len(text):
        c = text[i]
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return text[:idx] + text[i + 1 :], True
        i += 1
    fail("unbalanced braces while removing " + marker)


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
# 2) إعدادات التوقيع — نستبدل أي كتلة signingConfigs موجودة في القالب
# ---------------------------------------------------------------------------
kts = ANDROID / "app/build.gradle.kts"
groovy = ANDROID / "app/build.gradle"

SIGNING_KTS = """    signingConfigs {
        create("release") {
            storeFile = file(System.getenv("KEYSTORE_PATH") ?: "keystore.p12")
            storePassword = System.getenv("KEYSTORE_PASSWORD")
            keyAlias = System.getenv("KEY_ALIAS")
            keyPassword = System.getenv("KEY_PASSWORD")
            storeType = "PKCS12"
        }
    }
"""

SIGNING_GROOVY = """    signingConfigs {
        release {
            storeFile file(System.getenv("KEYSTORE_PATH") ?: "keystore.p12")
            storePassword System.getenv("KEYSTORE_PASSWORD")
            keyAlias System.getenv("KEY_ALIAS")
            keyPassword System.getenv("KEY_PASSWORD")
            storeType "PKCS12"
        }
    }
"""


def patch(path: pathlib.Path, signing_block: str, debug_pattern: str, release_line: str):
    text = path.read_text(encoding="utf-8")

    # احذف أي كتلة signingConfigs من القالب (Flutter الحديث يضيف واحدة)
    text, had = strip_block(text, "signingConfigs {")
    if had:
        print("removed template signingConfigs block")

    if "android {" not in text:
        fail("android block not found")
    anchor = text.index("android {") + len("android {")
    text = text[:anchor] + "\n" + signing_block + text[anchor:]

    # وجّه buildType الإصدار إلى مفتاح الإصدار
    text, n = re.subn(debug_pattern, release_line, text)
    if n == 0:
        bt = text.find("buildTypes {")
        if bt < 0:
            fail("buildTypes block not found")
        rel = text.find("release {", bt)
        if rel < 0:
            fail("release buildType not found")
        brace = text.index("{", rel) + 1
        text = (
            text[:brace]
            + "\n            signingConfig = signingConfigs.getByName(\"release\")"
            + text[brace:]
        )
    else:
        print(f"replaced debug signing line ({n})")

    path.write_text(text, encoding="utf-8")
    print("---- build.gradle ----")
    print(text)
    print("---- end ----")

    if "signingConfigs.getByName(\"release\")" not in text and "signingConfigs.release" not in text:
        fail("release signing reference missing")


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
