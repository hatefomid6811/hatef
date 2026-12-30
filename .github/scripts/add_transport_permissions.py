from pathlib import Path
from xml.etree import ElementTree as ET

path = Path('android/app/src/main/AndroidManifest.xml')
manifest = path.read_text(encoding='utf-8')
root = ET.fromstring(manifest)
attribute = '{http://schemas.android.com/apk/res/android}name'
existing = {node.get(attribute) for node in root.findall('uses-permission')}
permissions = ('ACCESS_COARSE_LOCATION', 'ACCESS_FINE_LOCATION', 'FOREGROUND_SERVICE', 'FOREGROUND_SERVICE_LOCATION')
missing = [f'android.permission.{p}' for p in permissions if f'android.permission.{p}' not in existing]
if missing:
    lines = ''.join(f'    <uses-permission android:name="{p}" />\n' for p in missing)
    path.write_text(manifest.replace('</manifest>', lines + '</manifest>', 1), encoding='utf-8')
