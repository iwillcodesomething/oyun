class_name NotificationService
extends RefCounted
## Bildirim teslimi. Android: prototip-notify.aar (AlarmManager + BroadcastReceiver) JavaClassWrapper ile.
## İzin: Android 13+ POST_NOTIFICATIONS, bağlam içinde ve değeri gösterildikten sonra istenir.
## Diğer platformlarda yalnızca plan üretilir (test ve hata ayıklama).
## NOT: Android yolu cihazsız doğrulanamadı; istisnalar yakalanır, oyun bildirimsiz de çalışır.

const SCHEDULER := "org.prototip.notify.NotifyScheduler"


static func available() -> bool:
	return modul_bildirim_kullanir(String(ProjectSettings.get_setting("prototip/module", ""))) \
		and OS.get_name() == "Android" and Engine.has_singleton("AndroidRuntime")


## Meydan bildirim göndermez: paketinde bildirim kütüphanesi (aar) ve izni yoktur, sınıf da çağrılmaz
## (arka plana geçişte apply() hiçbir şey yapmaz, izin durumu "not_needed").
static func modul_bildirim_kullanir(modul: String) -> bool:
	return modul != "meydan"


## İzin durumu: "granted", "denied", "not_needed" (Android 12 ve altı / masaüstü)
static func permission_state() -> String:
	if not available():
		return "not_needed"
	var VERSION = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if int(VERSION.SDK_INT) < 33:
		return "not_needed"
	return "granted" if OS.get_granted_permissions().has("android.permission.POST_NOTIFICATIONS") else "denied"


static func request_permission() -> void:
	if available():
		OS.request_permission("android.permission.POST_NOTIFICATIONS")


## Önceki planı iptal eder, yenisini kurar. Dönüş: kurulan bildirim sayısı.
static func apply(items: Array) -> int:
	if not available():
		return 0
	var rt = Engine.get_singleton("AndroidRuntime")
	var ctx = rt.getApplicationContext()
	var S = JavaClassWrapper.wrap(SCHEDULER)
	if S == null:
		return 0
	for id in NotificationPlanner.ALL_IDS:
		S.cancel(ctx, id)
	var n := 0
	for it in items:
		if S.schedule(ctx, int(it["id"]), int(it["at"]) * 1000, String(it["title"]), String(it["body"])):
			n += 1
		if JavaClassWrapper.get_exception() != null:
			return n
	return n


static func local_offset_seconds() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60
