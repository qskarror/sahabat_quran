"""Menambahkan pengaturan platform setelah `flutter create`:
- Android: izin internet & latar belakang, layanan audio_service,
  MainActivity -> AudioServiceActivity (murottal tetap berbunyi di latar belakang).
- iOS: UIBackgroundModes = audio.
Aman dijalankan berulang kali.
"""
import glob
import re
import sys

ok = True

# ---------- Android ----------
man = 'android/app/src/main/AndroidManifest.xml'
s = open(man, encoding='utf-8').read()
perms = [
    'android.permission.INTERNET',
    'android.permission.WAKE_LOCK',
    'android.permission.FOREGROUND_SERVICE',
    'android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK',
    'android.permission.POST_NOTIFICATIONS',
]
add = ''.join(f'    <uses-permission android:name="{p}"/>\n' for p in perms if p not in s)
if add:
    s = re.sub(r'(<manifest[^>]*>\s*\n)', lambda m: m.group(1) + add, s, count=1)
if 'com.ryanheise.audioservice.AudioService' not in s:
    svc = '''        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback"
            android:exported="true">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService" />
            </intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON" />
            </intent-filter>
        </receiver>
'''
    s = s.replace('    </application>', svc + '    </application>', 1)
s = s.replace('android:label="sahabat_khatam"', 'android:label="Sahabat Khatam"')
open(man, 'w', encoding='utf-8').write(s)

acts = glob.glob('android/app/src/main/kotlin/**/MainActivity.kt', recursive=True)
if not acts:
    print('MainActivity.kt tidak ditemukan'); ok = False
for a in acts:
    k = open(a, encoding='utf-8').read()
    k = k.replace('import io.flutter.embedding.android.FlutterActivity',
                  'import com.ryanheise.audioservice.AudioServiceActivity')
    k = re.sub(r'class MainActivity\s*:\s*FlutterActivity\(\)\s*(\{\s*\})?',
               'class MainActivity : AudioServiceActivity()', k)
    if 'AudioServiceActivity()' not in k:
        print('Gagal mengubah', a); ok = False
    open(a, 'w', encoding='utf-8').write(k)

# ---------- iOS ----------
plist = 'ios/Runner/Info.plist'
try:
    p = open(plist, encoding='utf-8').read()
    if 'UIBackgroundModes' not in p:
        p = p.replace('</dict>\n</plist>',
                      '\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>audio</string>\n\t</array>\n</dict>\n</plist>')
    p = re.sub(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)',
               r'\1Sahabat Khatam\2', p)
    open(plist, 'w', encoding='utf-8').write(p)
except FileNotFoundError:
    print('Info.plist tidak ada (lewati iOS)')

# ---------- Web ----------
try:
    w = open('web/index.html', encoding='utf-8').read()
    w = re.sub(r'<title>[^<]*</title>', '<title>Sahabat Khatam</title>', w)
    open('web/index.html', 'w', encoding='utf-8').write(w)
except FileNotFoundError:
    pass

print('patch platform selesai' if ok else 'patch platform GAGAL')
sys.exit(0 if ok else 1)
