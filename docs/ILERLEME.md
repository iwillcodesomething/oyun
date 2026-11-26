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
- [ ] Asset'ler (`game/assets/kenney/`) ve CREDITS.md
- [ ] RoundRunner: sürükle-bırak fırlatma girdisi (InputLog bitlerine paketli)
- [ ] NearMissDirector: ağır çekim kapalı
- [ ] KuralSim (mantık) + KuralModule (görünüm, oyun hissi)
- [ ] Testler (`scripts/test.sh`) yeşil
- [ ] APK (`scripts/build-apk.sh`, `build/prototip-kural-disi.apk`)
- [ ] Test formu `docs/test/KURAL-DISI-PROTOTIP-TEST.md`
- [ ] DUR: kullanıcıya APK ve form sunulur
