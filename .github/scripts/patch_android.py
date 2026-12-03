"""Patch generated Android project so plugins requiring compileSdk 35 build."""
import os
import re
import sys


def read(path):
    with open(path, encoding='utf-8') as fh:
        return fh.read()


def write(path, text):
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write(text)


def patch_app_gradle():
    for name in ('android/app/build.gradle', 'android/app/build.gradle.kts'):
        if not os.path.exists(name):
            continue
        s = read(name)
        s = re.sub(r'compileSdkVersion\s+\S+', 'compileSdkVersion 35', s)
        s = re.sub(r'compileSdk\s*=\s*[^\s\n]+', 'compileSdk = 35', s)
        s = re.sub(r'targetSdkVersion\s+\S+', 'targetSdkVersion 35', s)
        s = re.sub(r'targetSdk\s*=\s*[^\s\n]+', 'targetSdk = 35', s)
        write(name, s)
        print('patched', name)


def patch_settings_gradle():
    for name in ('android/settings.gradle', 'android/settings.gradle.kts'):
        if not os.path.exists(name):
            continue
        s = read(name)
        s = re.sub(
            r'(id\s*\(?\s*["\']com\.android\.(?:application|library)["\']\s*\)?\s*version\s*)["\'][^"\']+["\']',
            r'\1"8.6.0"',
            s,
        )
        write(name, s)
        print('patched', name)


def patch_root_gradle():
    name = 'android/build.gradle'
    if not os.path.exists(name):
        return
    s = read(name)
    s = re.sub(
        r'com\.android\.tools\.build:gradle:[0-9.]+',
        'com.android.tools.build:gradle:8.6.0',
        s,
    )
    write(name, s)
    print('patched', name)


def patch_wrapper():
    name = 'android/gradle/wrapper/gradle-wrapper.properties'
    if not os.path.exists(name):
        return
    s = read(name)
    s = re.sub(r'gradle-[0-9.]+-(?:all|bin)\.zip', 'gradle-8.7-all.zip', s)
    write(name, s)
    print('patched', name)


def patch_gradle_properties():
    name = 'android/gradle.properties'
    if not os.path.exists(name):
        return
    s = read(name)
    if 'android.suppressUnsupportedCompileSdk' not in s:
        s += '\nandroid.suppressUnsupportedCompileSdk=35\n'
    if 'org.gradle.jvmargs' not in s:
        s += '\norg.gradle.jvmargs=-Xmx4G -XX:MaxMetaspaceSize=1G\n'
    write(name, s)
    print('patched', name)


def main():
    patch_app_gradle()
    patch_settings_gradle()
    patch_root_gradle()
    patch_wrapper()
    patch_gradle_properties()
    if os.path.exists('android/app/build.gradle'):
        print('--- android/app/build.gradle (head) ---')
        print('\n'.join(read('android/app/build.gradle').splitlines()[:25]))
    return 0


if __name__ == '__main__':
    sys.exit(main())
