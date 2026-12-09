#!/usr/bin/env python3
"""Patches android/app/build.gradle(.kts) for flutter_local_notifications + google_mobile_ads."""
import os, re, sys

base = os.path.join("android", "app")
kts = os.path.join(base, "build.gradle.kts")
groovy = os.path.join(base, "build.gradle")

if os.path.exists(kts):
    path, is_kts = kts, True
elif os.path.exists(groovy):
    path, is_kts = groovy, False
else:
    sys.exit("android/app/build.gradle(.kts) not found")

s = open(path, encoding="utf-8").read()

if "isCoreLibraryDesugaringEnabled" in s or "coreLibraryDesugaringEnabled" in s:
    print("already patched")
    sys.exit(0)

# 1) core library desugaring flag inside compileOptions
flag = "isCoreLibraryDesugaringEnabled = true" if is_kts else "coreLibraryDesugaringEnabled true"
s, n = re.subn(r"(compileOptions\s*\{)", r"\1\n        " + flag, s, count=1)
if n == 0:
    sys.exit("compileOptions block not found - add the desugaring flag manually")

# 2) minSdk 23 (google_mobile_ads)
s = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 23", s)
s = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 23", s)

# 3) desugar dependency
dep = ('\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
       if is_kts else
       "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n")
s += dep

open(path, "w", encoding="utf-8").write(s)
print("patched", path)
