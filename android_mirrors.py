import re, pathlib
MIRRORS = (
    'maven { url "https://maven-central.storage-download.googleapis.com/maven2/" }\n'
    '        maven { url "https://maven.aliyun.com/repository/central" }\n'
    '        maven { url "https://maven.aliyun.com/repository/google" }\n'
    '        maven { url "https://maven.aliyun.com/repository/gradle-plugin" }\n'
)
for name in ("settings.gradle", "settings.gradle.kts", "build.gradle", "build.gradle.kts"):
    p = pathlib.Path("android") / name
    if not p.exists():
        continue
    s = p.read_text(encoding="utf-8")
    if "aliyun" in s:
        continue
    new = re.sub(r"(?m)^([ \t]*)google\(\)", lambda m: MIRRORS + m.group(1) + "google()", s, count=1)
    if "aliyun" not in new:
        new = re.sub(r"(?m)^([ \t]*)mavenCentral\(\)", lambda m: MIRRORS + m.group(1) + "mavenCentral()", new, count=1)
    if "aliyun" not in new:
        new = re.sub(r"(?m)^([ \t]*)gradlePluginPortal\(\)", lambda m: MIRRORS + m.group(1) + "gradlePluginPortal()", new, count=1)
    p.write_text(new, encoding="utf-8")
    print("patched", p)
