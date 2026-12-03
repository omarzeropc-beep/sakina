"""يضيف الصلاحيات والخدمات والودجيت إلى مشروع أندرويد المولّد."""
import json
import pathlib
import shutil

app = pathlib.Path('android/app')
main = app / 'src/main'

manifest = main / 'AndroidManifest.xml'
text = manifest.read_text(encoding='utf-8')
text = text.replace('android:label="sakina"', 'android:label="سكينة"')

permissions = ''.join(
    f'    <uses-permission android:name="android.permission.{p}"/>\n'
    for p in ['INTERNET', 'POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED',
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
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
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
(res / 'layout').mkdir(exist_ok=True)
(res / 'xml').mkdir(exist_ok=True)
(res / 'drawable').mkdir(exist_ok=True)
(res / 'drawable/widget_bg.xml').write_text(
    '<shape xmlns:android="http://schemas.android.com/apk/res/android">'
    '<solid android:color="#F0103D35"/><corners android:radius="22dp"/></shape>')

ANDROID = 'xmlns:android="http://schemas.android.com/apk/res/android"'


def view(tag, ident, size, color='#FFFFFF', extra=''):
    return (f'<{tag} android:id="@+id/{ident}" android:layout_width="match_parent" '
            f'android:layout_height="wrap_content" android:gravity="center" '
            f'android:textSize="{size}sp" android:textColor="{color}" {extra}/>')


clock = view('TextClock', 'clock', 30, extra='android:format12Hour="h:mm a" android:format24Hour="HH:mm"')
layouts = {
    'widget_prayer': (250, 180, clock + view('TextView', 'title', 15, '#E8C77A') + view('TextView', 'body', 14)),
    'widget_next': (110, 110, clock + view('TextView', 'title', 16, '#E8C77A') + view('TextView', 'body', 14)),
    'widget_date': (180, 90, view('TextView', 'title', 18, '#E8C77A') + view('TextView', 'body', 14)),
    'widget_hadith': (250, 180, view('TextView', 'title', 16, '#E8C77A') +
                      view('TextView', 'body', 13, extra='android:maxLines="12" android:ellipsize="end"')),
    'widget_radio': (110, 60, view('TextView', 'title', 16, '#E8C77A') + view('TextView', 'body', 13)),
}
for name, (width, height, children) in layouts.items():
    (res / f'layout/{name}.xml').write_text(
        f'<LinearLayout {ANDROID} android:id="@+id/root" android:layout_width="match_parent" '
        'android:layout_height="match_parent" android:orientation="vertical" android:gravity="center" '
        f'android:padding="10dp" android:background="@drawable/widget_bg">{children}</LinearLayout>')
    (res / f'xml/{name}.xml').write_text(
        f'<appwidget-provider {ANDROID} android:minWidth="{width}dp" android:minHeight="{height}dp" '
        'android:resizeMode="horizontal|vertical" android:updatePeriodMillis="1800000" '
        f'android:initialLayout="@layout/{name}"/>')

gradle = app / 'build.gradle.kts'
gradle.write_text(gradle.read_text() + '''
android {
    compileOptions { isCoreLibraryDesugaringEnabled = true }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
''')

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
