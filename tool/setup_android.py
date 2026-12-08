"""يضيف الصلاحيات والخدمات والودجيت إلى مشروع أندرويد المولّد."""
import json
import pathlib
import shutil

app = pathlib.Path('android/app')
main = app / 'src/main'

manifest = main / 'AndroidManifest.xml'
text = manifest.read_text(encoding='utf-8')
text = text.replace('android:label="sakina"',
                    'android:label="سكينة" android:usesCleartextTraffic="true"')

permissions = ''.join(
    f'    <uses-permission android:name="android.permission.{p}"/>\n'
    for p in ['INTERNET', 'USE_FULL_SCREEN_INTENT', 'POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED',
              'WAKE_LOCK', 'VIBRATE', 'FOREGROUND_SERVICE',
              'FOREGROUND_SERVICE_MEDIA_PLAYBACK', 'ACCESS_COARSE_LOCATION',
              'ACCESS_FINE_LOCATION'])
permissions += '    <uses-permission android:name="android.permission.USE_EXACT_ALARM"/>\n'
permissions += ('    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" '
                'android:maxSdkVersion="32"/>\n')
text = text.replace('    <application', permissions + '    <application', 1)

widgets = ''.join(f'''
        <receiver android:name=".{name}" android:exported="false" android:label="{label}">
            <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter>
            <meta-data android:name="android.appwidget.provider" android:resource="@xml/{xml}"/>
        </receiver>''' for name, label, xml in [
    ('PrayerWidget', 'سكينة - مواقيت الصلاة', 'widget_prayer'),
    ('NextPrayerWidget', 'سكينة - الصلاة القادمة', 'widget_next'),
    ('DateWidget', 'سكينة - التاريخ', 'widget_date'),
    ('HadithWidget', 'سكينة - حديث اليوم', 'widget_hadith'),
    ('RadioWidget', 'سكينة - الإذاعة', 'widget_radio'),
    ('PrayerListWidget', 'سكينة - قائمة المواقيت', 'widget_list'),
    ('PrayerStripWidget', 'سكينة - شريط الصلاة', 'widget_strip'),
    ('AnalogPrayerWidget', 'سكينة - الساعة الدائرية', 'widget_analog'),
    ('ArchPrayerWidget', 'سكينة - المحراب', 'widget_arch'),
    ('GridPrayerWidget', 'سكينة - شبكة المواقيت', 'widget_grid'),
    ('SidePrayerWidget', 'سكينة - الساعة والمواقيت', 'widget_side'),
])

services = '''
        <service android:name="com.ryanheise.audioservice.AudioService"
            android:foregroundServiceType="mediaPlayback" android:exported="true">
            <intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">
            <intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter>
        </receiver>
        <service android:name=".AdhanService" android:exported="false"
            android:foregroundServiceType="mediaPlayback"/>
        <activity android:name=".AdhanActivity" android:exported="false"
            android:excludeFromRecents="true" android:taskAffinity=""
            android:theme="@android:style/Theme.Material.NoActionBar.Fullscreen"/>
        <service android:name=".RadioService" android:exported="false"
            android:foregroundServiceType="mediaPlayback"/>
        <receiver android:name=".WidgetRefresh" android:exported="false"/>
        <receiver android:name=".AlarmReceiver" android:exported="false"/>
        <receiver android:name=".BootReceiver" android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
            </intent-filter>
        </receiver>'''
text = text.replace('    </application>', services + widgets + '\n    </application>', 1)
manifest.write_text(text, encoding='utf-8')

kotlin = main / 'kotlin/com/omarhussein/sakina'
for f in pathlib.Path('native').glob('*.kt'):
    shutil.copy(f, kotlin / f.name)

res = main / 'res'
shutil.copytree('native/res', res, dirs_exist_ok=True)

# ملفات الصوت: sounds/ -> res/raw
raw = res / 'raw'
raw.mkdir(exist_ok=True)
names = []
for f in sorted(pathlib.Path('sounds').iterdir()):
    if f.suffix.lower() in ('.mp3', '.ogg', '.wav'):
        name = f.stem.lower()
        shutil.copy(f, raw / (name + f.suffix.lower()))
        names.append(name)
# حتى لا يحذفها تقليص الموارد
(raw / 'keep.xml').write_text(
    '<resources xmlns:tools="http://schemas.android.com/tools" tools:keep="@raw/*"/>')
pathlib.Path('assets/sounds.json').write_text(json.dumps(names))
print('sounds:', names)

# شاشة معاينة الودجيت (نسخة التجربة فقط)
debug = app / 'src/debug'
debug_kotlin = debug / 'kotlin/com/omarhussein/sakina'
debug_kotlin.mkdir(parents=True, exist_ok=True)
shutil.copy('tool/preview/WidgetPreviewActivity.kt', debug_kotlin)
debug_manifest = debug / 'AndroidManifest.xml'
debug_manifest.write_text(debug_manifest.read_text(encoding='utf-8').replace(
    '</manifest>',
    '    <application><activity android:name=".WidgetPreviewActivity" '
    'android:exported="true"/></application>\n</manifest>'), encoding='utf-8')

# التوقيع الثابت من أسرار GitHub
import base64
import os

key = os.environ.get('SIGNING_KEY_BASE64', '').strip()
password = os.environ.get('SIGNING_PASSWORD', '').strip()
if key and password:
    (app / 'release.p12').write_bytes(base64.b64decode(key))
    gradle = app / 'build.gradle.kts'
    code = gradle.read_text(encoding='utf-8')
    debug_signing = 'signingConfig = signingConfigs.getByName("debug")'
    assert debug_signing in code and '    buildTypes {' in code, 'unexpected gradle template'
    code = code.replace(debug_signing, 'signingConfig = signingConfigs.getByName("release")')
    code = code.replace('    buildTypes {', """    signingConfigs {
        create("release") {
            storeFile = file("release.p12")
            storeType = "PKCS12"
            storePassword = System.getenv("SIGNING_PASSWORD").trim()
            keyAlias = "sakina"
            keyPassword = System.getenv("SIGNING_PASSWORD").trim()
        }
    }

    buildTypes {""", 1)
    gradle.write_text(code, encoding='utf-8')
    print('signing: release key')
else:
    print('::warning::no signing secrets, using a temporary debug key')
