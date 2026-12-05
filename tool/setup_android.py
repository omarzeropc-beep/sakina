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
              'FOREGROUND_SERVICE_MEDIA_PLAYBACK'])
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
