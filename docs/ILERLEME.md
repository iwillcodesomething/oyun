# İlerleme kaydı (oturumlar arası devir)

Kullanım limiti nedeniyle oturum yarıda kalabilir. Devam eden oturum önce bu dosyayı ve `git log`'u okur.

## Aktif iş: "Kural Dışı" his prototipi (2026-11-26)
- Konsept onaylı: B (sabıka ve kaçış) + C (yaşayan şehir, sonra). A ilk sezona ertelendi.
- Prototip kapsamı onaylı:
  - Tek meydan, tek yasa ("Güvercinleri korkutmak suçtur"), iki bekçi (dönen gözcü, sese giden devriye), saklanma noktaları (çalılar)
  - Sabıka birikimi, çalıda kasaya geçme, yakalanınca kaybetme
  - Kenney görsel ve ses; sarsıntı, parçacık, devrilme. Ağır çekim yok
  - Mevcut tur modülü yuvasına takılır (`game/modules/kural/`)
- Asset kaynağı: kenney.nl ağ politikasında kapalı (mobil uygulama izin istemini gösteremedi). Kenney CC0 paketleri GitHub aynasından alındı: `series-ai/jam-ready-assets` (LFS, `media.githubusercontent.com`). Kaynaklar `CREDITS.md`'de.

## Adımlar
- [x] Konsept onayı ve dokümantasyon
- [x] Asset'ler (`game/assets/kenney/`) ve CREDITS.md
- [x] RoundRunner: sürükle-bırak fırlatma girdisi (InputLog bitlerine paketli)
- [x] NearMissDirector: ağır çekim kapalı
- [x] KuralSim (mantık) + KuralModule (görünüm, oyun hissi)
- [x] Testler (`scripts/test.sh`) yeşil
- [x] APK (`scripts/build-apk.sh`, `build/prototip-kural-disi.apk`)
- [x] Test formu `docs/test/KURAL-DISI-PROTOTIP-TEST.md`
- [x] DUR: kullanıcıya APK ve form sunuldu (2026-11-26). Kullanıcının telefon testi bekleniyor.

## 2026-11-27: Test sonucu
- Kural Dışı his prototipi telefonda **kabul edilmedi** ("biraz daha iyi ama sıkıcı, sürekli güvercin toplamak, tam oyun formatında değil, dandik his"). Ayrıntı: `docs/test/KURAL-DISI-PROTOTIP-TEST.md` Sonuçlar.
- Sıradaki: Kod yok. Kullanıcıya yön seçenekleri ve sorular sunuldu, cevap bekleniyor.
