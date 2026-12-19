import os
import xml.etree.ElementTree as ET

from PIL import Image
src = "assets/images/hatef_logo_icon.png"
img = Image.open(src).convert("RGB")
w, h = img.size
m = min(w, h)
img = img.crop(((w-m)//2, (h-m)//2, (w+m)//2, (h+m)//2))
sizes = {"mdpi":48, "hdpi":72, "xhdpi":96, "xxhdpi":144, "xxxhdpi":192}
for name, px in sizes.items():
    d = f"android/app/src/main/res/mipmap-{name}"
    os.makedirs(d, exist_ok=True)
    img.resize((px, px), Image.LANCZOS).save(f"{d}/ic_launcher.png")
    img.resize((px, px), Image.LANCZOS).save(f"{d}/ic_launcher_round.png")
print("app icon set")

# Flutter generates the manifest on each CI build. Change only the display
# label, not the project name, application ID or launcher activity.
android_ns = "http://schemas.android.com/apk/res/android"
ET.register_namespace("android", android_ns)
manifest = "android/app/src/main/AndroidManifest.xml"
parser = ET.XMLParser(target=ET.TreeBuilder(insert_comments=True))
tree = ET.parse(manifest, parser=parser)
application = tree.getroot().find("application")
if application is None:
    raise SystemExit(f"No application element in {manifest}")
application.set(f"{{{android_ns}}}label", "هاتف")
tree.write(manifest, encoding="utf-8", xml_declaration=True)
print("app label set")
