import os, re

# ---- Gradle ----
g = 'android/app/build.gradle'
if os.path.exists(g):
    s = open(g, encoding='utf8').read()
    if 'coreLibraryDesugaringEnabled' not in s:
        s = s.replace('compileOptions {', 'compileOptions {\n        coreLibraryDesugaringEnabled true', 1)
        s += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4'\n}\n"
    s = re.sub(r'minSdk(Version)?\s*=?\s*flutter\.minSdkVersion', 'minSdkVersion 23', s)
    open(g, 'w', encoding='utf8').write(s)
else:
    g = 'android/app/build.gradle.kts'
    s = open(g, encoding='utf8').read()
    if 'isCoreLibraryDesugaringEnabled' not in s:
        s = s.replace('compileOptions {', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', 1)
        s += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")\n}\n'
    s = re.sub(r'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23', s)
    open(g, 'w', encoding='utf8').write(s)

# ---- Manifest ----
m = 'android/app/src/main/AndroidManifest.xml'
s = open(m, encoding='utf8').read()
perms = ['POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED', 'VIBRATE', 'WAKE_LOCK']
add = ''.join('    <uses-permission android:name="android.permission.%s"/>\n' % p
              for p in perms if ('android.permission.%s' % p) not in s)
s = s.replace('<application', add + '    <application', 1)
receivers = '''
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    '''
if 'ScheduledNotificationReceiver' not in s:
    s = s.replace('</application>', receivers + '</application>', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="أذكاري"', s, count=1)
open(m, 'w', encoding='utf8').write(s)
print('android patched')
