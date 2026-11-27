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
- [ ] Asset'ler (3D GLB, ses, müzik, font) + CREDITS.md
- [ ] Sahne: mahalle, oyuncu, kamera, joystick + düğmeler
- [ ] Fizik eşyalar, tut/fırlat, karpuz parçalanma, oyun hissi
- [ ] Vatandaş (çekme), izlenme ve video yükleme
- [ ] Aranma: zabıta, polis, tank
- [ ] Gündem görevleri, HUD, tur sonu
- [ ] Testler, ekran görüntüsü kontrolü, performans
- [ ] APK (arm64) + test formu → DUR
