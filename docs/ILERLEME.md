# İlerleme kaydı (oturumlar arası devir)

Kullanım limiti nedeniyle oturum yarıda kalabilir. Devam eden oturum önce bu dosyayı ve `git log`'u okur.

## Aktif iş: "Kural Dışı 3D" his prototipi (2026-11-27)
- Konsept onaylı: `docs/KONSEPT-KURAL-DISI-3D.md`. Kullanıcı: "absürtlük ana tema, tank polis vs abartabiliriz, başla".
- Kural: Her adımda ilgili skill yüklenir (gamedev-router çıktısı: godot-3d-essentials, godot-physics, camera-systems, input-systems, game-ai, game-feel, godot-animation, game-ui-ux/godot-ui-control, godot-audio, performance-optimization, prototype-fast; metinler humanizer → stop-slop → TR kuralları).
- Modül: `game/modules/sokak/` (module id `sokak`). Asset: Kenney 3D kitleri, `series-ai/jam-ready-assets` aynası (LFS: media.githubusercontent.com).
- APK: telefon için `ARM64_ONLY=1 scripts/build-apk.sh` (31 MB; 62 MB'lık dosya indirilemedi).

## Kapsam (his prototipi)
- Tek sokak bloğu, tek yasa, 3 dk
- Tut/fırlat/it/zıpla, ~25 fizikli eşya (karpuz parçalanır), arabalar
- 8 vatandaş telefonla çeker → izlenme; canlı video → sakin kalınca yüklenir; yakalanınca silinir
- Aranma ★1 zabıta, ★2 polis arabası, ★3 tank
- 3 gündem görevi, takip kamerası, sarsıntı, parçacık, Kenney ses + müzik, Türkçe destekli font

## Adımlar
- [x] Konsept ve ROADMAP güncellemesi
- [x] Asset'ler (3D GLB, ses, müzik, font) + CREDITS.md
- [x] Sahne: mahalle, oyuncu, kamera, joystick + düğmeler (ilk sürüm yazıldı, görsel kontrol sürüyor)
- [x] Fizik eşyalar, tut/fırlat, karpuz parçalanma, oyun hissi (ilk sürüm)
- [x] Vatandaş (çekme), izlenme ve video yükleme (ilk sürüm)
- [x] Aranma: zabıta, polis, tank (ilk sürüm)
- [x] Gündem görevleri, HUD, tur sonu (ilk sürüm)
- [x] Testler (276), ekran görüntüsü kontrolü (performans: telefonda ölçülecek)
- [x] APK (arm64, 34 MB) + test formu (docs/test/KURAL-DISI-3D-TEST.md) → DUR, kullanıcı testi bekleniyor

## Durum notu (2026-11-27, oturum içi)
- Dosyalar: `game/modules/sokak/` → sokak_module.gd (dünya, izlenme, aranma, his), sokak_player.gd, sokak_npc.gd (vatandaş/zabıta), sokak_vehicle.gd (polis/tank), sokak_prop.gd (fizik eşya, karpuz dilimleri), sokak_hud.gd (joystick, düğmeler, HUD).
- main.gd: varsayılan modül `sokak`; 3D modülde arka plan ColorRect gizlenir. Jolt fizik açık.
- Görsel/akış kontrolü: `xvfb-run -a godot --path game --resolution 720x1280 --script res://tests/shot_sokak.gd -- <klasör> 30,240,600` (bot oynar, ekran görüntüsü + durum satırı).
- Kurulu olmayan skill'ler: camera-systems, game-ai, input-systems (router listeliyor, klasör yok); bu kısımlar bilgiyle yazıldı.
- Sıradaki: ekran görüntüsünü incele → düzelt → test_sokak.gd → `ARM64_ONLY=1 scripts/build-apk.sh` → test formu → DUR.

## 2026-11-27: Kural Dışı 3D test sonucu
- Eğlence 3/5. Kullanıcı revizyon listesi verecek; kod bekliyor. Ayrıntı: `docs/test/KURAL-DISI-3D-TEST.md` Sonuçlar.

## 2026-11-27: Revizyon yönü onaylandı
- Yönetim/darbe/rejim/kurumlar yönü onaylı; ayrıntı ve kullanıcı kararları: `docs/KONSEPT-REVIZYON-YONETIM.md`.
- Sıradaki: Sprint 3A (3A.1 güç döngüsü, 3A.2 dünya) kapsamı kullanıcı onayı bekliyor. Onay gelmeden kod yok.
