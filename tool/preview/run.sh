#!/bin/sh
# تجربة سريعة على محاكي: التطبيق والودجيت والأذان والإذاعة.
P=com.omarhussein.sakina
mkdir -p emu
adb install -g build/app/outputs/flutter-apk/app-debug.apk
adb root
sleep 5
adb shell setprop persist.sys.timezone Africa/Cairo
adb logcat -c
adb shell am start -W -n $P/.MainActivity
sleep 40
adb shell settings put global hide_error_dialogs 1
adb shell input keyevent KEYCODE_ESCAPE
sleep 2
adb exec-out screencap -p > emu/emu_app.png
shot() { sleep "$2"; adb exec-out screencap -p > "emu/au_$1.png"; }
# الإذاعة: فتح التبويب وتشغيل القاهرة
adb shell input tap 686 2160
shot radio_list 15
adb shell input tap 540 415
shot radio_playing 15
adb shell input keyevent KEYCODE_VOLUME_DOWN
adb shell input keyevent KEYCODE_VOLUME_UP
sleep 4
echo "AFTER VOLUME KEYS:"; adb shell dumpsys media_session | grep -E "state=PlaybackState|state=[0-9A-Z]+" | head -4
# التلاوات: القراء ثم قارئ ثم سورة
adb shell input tap 393 2160
shot reciters 15
adb shell input tap 540 740
shot reciter 10
adb shell input tap 540 900
shot reciter_playing 15
adb shell am force-stop $P
adb shell am start -W -n $P/.WidgetPreviewActivity
sleep 12
adb exec-out run-as $P cat files/widgets.png > emu/emu_widgets.png
adb root
sleep 5
adb shell am broadcast -n $P/.AlarmReceiver --es title "'حان الآن موعد أذان العشاء'" --es body "'القاهرة'" --es sound adhan_khalaf_1 --ez adhan true --ez screen true --ez vibrate true
sleep 6
echo "SERVICES:"; adb shell dumpsys activity services $P | grep -E "ServiceRecord|isForeground"
adb shell am start -W -n $P/.AdhanActivity --es title "'حان الآن موعد أذان العشاء'" --es body "'القاهرة'"
sleep 5
adb exec-out screencap -p > emu/emu_adhan.png
adb shell am broadcast -n $P/.AlarmReceiver --es title "'أذكار الصباح'" --es body "'حان وقتها'" --ez notify true
adb shell am start-foreground-service -n $P/.RadioService -a toggle
sleep 10
echo "RADIO:"; adb shell dumpsys notification --noredact | grep -E "android.title|android.text" | head
echo "CRASHES:"; adb logcat -d | grep -E -A12 "FATAL EXCEPTION|E AndroidRuntime" | head -60
for f in emu/*.png; do
  case "$f" in *widgets*|*au_*) ;; *) convert "$f" -resize 540x "$f" ;; esac
  base64 -w 800 "$f" | sed "s/^/S64 $(basename $f) /"
done
