from PIL import Image
import os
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
