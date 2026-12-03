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
