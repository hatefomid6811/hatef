"""Ensure android.permission.INTERNET is declared in the main manifest."""
import os
import re

MANIFEST = 'android/app/src/main/AndroidManifest.xml'
PERM = '<uses-permission android:name="android.permission.INTERNET"/>'

if not os.path.exists(MANIFEST):
    raise SystemExit('manifest not found: ' + MANIFEST)

with open(MANIFEST, encoding='utf-8') as fh:
    s = fh.read()

if 'android.permission.INTERNET' not in s:
    s = re.sub(r'(<manifest[^>]*>)', r'\1\n    ' + PERM, s, count=1)
    with open(MANIFEST, 'w', encoding='utf-8') as fh:
        fh.write(s)
    print('INTERNET permission added')
else:
    print('INTERNET permission already present')
import re as _re
_p = "android/app/src/main/AndroidManifest.xml"
_s = open(_p, encoding="utf-8").read()
if "usesCleartextTraffic" not in _s:
    _s = _s.replace("<application", "<application android:usesCleartextTraffic=\"true\"", 1)
    open(_p, "w", encoding="utf-8").write(_s)
    print("cleartext allowed")
