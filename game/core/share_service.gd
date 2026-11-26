class_name ShareService
extends RefCounted
## Paylaşım: Android'de sistem paylaşım menüsü (Godot 4.4+ JavaClassWrapper + AndroidRuntime;
## eklenti gerekmez). Görsel, MediaStore ile Resimler/Prototip klasörüne yazılır (Android 10+),
## başarısız olursa yalnızca metin paylaşılır. Masaüstünde metin panoya kopyalanır.
## NOT: Android yolu bu ortamda cihazsız doğrulanamadı; her adım istisna kontrolü ve metin yedeğiyle yazıldı.


## Dönüş: "android_image", "android_text", "clipboard" veya "error:<neden>"
static func share(text: String, png_path: String) -> String:
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		DisplayServer.clipboard_set(text)
		return "clipboard"
	var rt = Engine.get_singleton("AndroidRuntime")
	var activity = rt.getActivity()
	var Intent = JavaClassWrapper.wrap("android.content.Intent")
	var intent = Intent.Intent()
	intent.setAction(Intent.ACTION_SEND)
	intent.putExtra(Intent.EXTRA_TEXT, text)
	var mode := "android_text"
	var uri = _insert_image(rt, png_path)
	if uri != null:
		intent.putExtra(Intent.EXTRA_STREAM, uri)
		intent.setType("image/png")
		intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
		mode = "android_image"
	else:
		intent.setType("text/plain")
	var chooser = Intent.createChooser(intent, "Paylaş")
	var run := func(): activity.startActivity(chooser)
	activity.runOnUiThread(rt.createRunnableFromGodotCallable(run))
	var ex = JavaClassWrapper.get_exception()
	if ex != null:
		DisplayServer.clipboard_set(text)
		return "error:%s" % str(ex)
	return mode


static func _insert_image(rt, png_path: String):
	var VERSION = JavaClassWrapper.wrap("android.os.Build$VERSION")
	if int(VERSION.SDK_INT) < 29 or not FileAccess.file_exists(png_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(png_path)
	var resolver = rt.getApplicationContext().getContentResolver()
	var ContentValues = JavaClassWrapper.wrap("android.content.ContentValues")
	var cv = ContentValues.ContentValues()
	cv.put("_display_name", "sonuc_%d.png" % Time.get_unix_time_from_system())
	cv.put("mime_type", "image/png")
	cv.put("relative_path", "Pictures/Prototip")
	var Media = JavaClassWrapper.wrap("android.provider.MediaStore$Images$Media")
	var uri = resolver.insert(Media.EXTERNAL_CONTENT_URI, cv)
	if JavaClassWrapper.get_exception() != null or uri == null:
		return null
	var os = resolver.openOutputStream(uri)
	if JavaClassWrapper.get_exception() != null or os == null:
		return null
	os.write(bytes)
	os.close()
	if JavaClassWrapper.get_exception() != null:
		return null
	return uri
