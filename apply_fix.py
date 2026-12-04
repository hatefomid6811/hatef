# -*- coding: utf-8 -*-
"""جایگزینی لندینگ با نسخه تصویری (بدون وابستگی به shamsi_date) + ثبت assets در pubspec."""
import os, shutil, sys

ROOT = os.path.dirname(os.path.abspath(__file__))
PUB = os.path.join(ROOT, 'pubspec.yaml')

if not os.path.isfile(PUB):
    print('ERROR: pubspec.yaml پیدا نشد. این اسکریپت را داخل پوشه hatef_mobile اجرا کنید.')
    sys.exit(1)

# 1) کپی فایل‌ها
for rel in ['lib/screens/landing_screen.dart', 'assets/images/landing_bg.webp']:
    src = os.path.join(ROOT, rel)
    if not os.path.isfile(src):
        print('ERROR: missing', rel)
        sys.exit(1)
    print('OK', rel, os.path.getsize(src), 'bytes')

# 2) pubspec: اطمینان از وجود assets/images/landing_bg.webp و logo.webp
txt = open(PUB, encoding='utf-8').read()
lines = txt.split('\n')
out = []
i = 0
found = False
while i < len(lines):
    ln = lines[i]
    out.append(ln)
    if ln.strip() == 'assets:' and not found:
        found = True
        indent = len(ln) - len(ln.lstrip()) + 2
        i += 1
        existing = []
        while i < len(lines) and lines[i].strip().startswith('- '):
            existing.append(lines[i].strip()[2:].strip())
            out.append(lines[i])
            i += 1
        need = ['assets/images/logo.webp', 'assets/images/landing_bg.webp']
        for n in need:
            if n not in existing:
                out.append(' ' * indent + '- ' + n)
                print('OK pubspec +=', n)
        continue
    i += 1

if not found:
    print('ERROR: بلوک assets: در pubspec.yaml پیدا نشد.')
    sys.exit(1)

open(PUB, 'w', encoding='utf-8').write('\n'.join(out))

# 3) بررسی نهایی
land = open(os.path.join(ROOT, 'lib/screens/landing_screen.dart'), encoding='utf-8').read()
print('CHECK landing lines:', land.count('\n') + 1)
print('CHECK uses landing_bg:', 'assets/images/landing_bg.webp' in land)
print('CHECK no shamsi_date:', 'shamsi_date' not in land)
print('CHECK no AdSubmissionScreen:', 'AdSubmissionScreen' not in land)
print('CHECK image exists:', os.path.isfile(os.path.join(ROOT, 'assets/images/landing_bg.webp')))
print('DONE')
