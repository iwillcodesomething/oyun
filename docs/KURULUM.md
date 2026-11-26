# Araç Kurulum Kaydı (Aşama 1)

Tarih: 2026-11-26. Tüm repolar yalnızca resmi GitHub adreslerinden, `--depth 1` ile klonlandı.

| Repo | Commit | Projeye kurulan | Test |
|---|---|---|---|
| htdt/godogen | 07eaa1d | `.claude/skills/engine-guide`, `.claude/skills/asset-gen` | Skill dosyaları yüklendi. Uçtan uca test Godot ikili dosyası olmadan yapılamaz. |
| gamedev-skills/awesome-gamedev-agent-skills | c6ca6c4 | `gamedev-router` + 16 Godot skill'i + 10 disiplin, iş akışı ve tür skill'i | `validate-skills.py`: 80 skill geçti. pytest: 64 geçti, 10 atlandı. |
| Coding-Solo/godot-mcp | 1209744 | `.mcp.json` (`npx @coding-solo/godot-mcp`) | Kaynaktan derlendi; 14 araç listelendi. Uçtan uca test geçti: `run_project` ile proje başladı, `get_debug_output` hem `print` çıktısını hem `push_error` hatasını okudu, `stop_project` projeyi durdurdu. |
| xai-org/x-algorithm | 52d4598 | Kurulmadı, yalnızca inceleme amaçlı | — |
| pbakaus/impeccable | 2fc5e14 (v4.11.1) | `.claude/skills/impeccable`, `.claude/agents/impeccable-*` | `bun build:skills` tamamlandı. `detect` deneme sayfasında 2 bulgu yakaladı. |
| blader/humanizer | a32f244 (v4.0.0) | `.claude/skills/humanizer` | `validate-package.py`: geçerli. |
| hardikpandya/stop-slop | 8da1f03 | `.claude/skills/stop-slop` | Yalnızca SKILL dosyası içerir, çalıştırılacak kod yok. |

## Motor ve Android araçları (Sprint 0, 2026-11-26)

Kurulum tek komutla yapılır: `scripts/setup-godot.sh --android`

| Bileşen | Sürüm | Kaynak | Durum |
|---|---|---|---|
| Godot editörü | 4.7.2-stable (ed1daf0bf) | github.com/godotengine/godot | Kuruldu |
| Android dışa aktarım şablonları | 4.7.2 (yalnızca `android_*` dosyaları saklanır) | github.com/godotengine/godot | Kuruldu |
| JDK | Sistem OpenJDK 21 | Konteyner | Kullanılıyor. Not 1'e bakınız |
| Android SDK komut satırı araçları | 13114758 | dl.google.com | Kuruldu |
| platform-tools, build-tools | 36.0.0 | sdkmanager | Kuruldu |
| Android platformu | android-36 (API 36) | sdkmanager | Kuruldu |
| Debug anahtar deposu | `~/godot/debug.keystore` | keytool | Üretildi. Yalnızca geliştirme amaçlı, repoya girmez |

**Derleme ve test komutları:**
- `scripts/test.sh`: Headless testler (içe aktarma + zaman aşımlı).
- `scripts/build-apk.sh`: Önce testleri çalıştırır, ardından iki debug APK üretir ve doğrular (`build/`, git dışında):
  - `prototip-debug.apk`: Compatibility
  - `prototip-debug-mobile.apk`: Vulkan, karşılaştırma için
- **Doğrulanan APK değerleri:** minSdkVersion 24, targetSdkVersion 36, compileSdk 36, arm64-v8a + armeabi-v7a, debug imzalı.

**Godot 4.7.2 ile doğrulama:**
- **godot-mcp uçtan uca testi geçti:** `get_godot_version` 4.7.2 döndürdü; `run_project`, `get_debug_output` (print + push_error) ve `stop_project` çalıştı.
- **awesome-gamedev-agent-skills Godot testleri:** 55 geçti, 1 atlandı. Godot gerektiren GDScript örnekleri 4.7.2 ile çalıştı; önceden motor olmadığı için 10 test atlanıyordu.
- **Skill uyumu:** Godot skill'leri (`godot-*`) 4.7 için yazılmıştır; sürüm uyumludur.

**Notlar:**
1. **JDK:** Godot JDK 17'yi önerir, daha yüksek sürümleri de destekler. Bu ortamdan Adoptium indirme adresine erişim yok; bu nedenle sistemdeki OpenJDK 21 kullanılıyor. Gradle derlemesi kullanılmadığı için JDK yalnızca imzalama araçlarını çalıştırır. Betik, sistemde JDK 17+ yoksa Temurin 17'yi indirmeyi dener.
2. **Ağ:** Android SDK için `dl.google.com` erişimi gerekir. Bu oturum için "oyun" adlı kişisel bulut ortamı, kullanıcı onayıyla oluşturuldu.

## Notlar
- impeccable tasarım hook'u (`settings.json`) kurulmadı. Hook HTML/CSS/JSX dosyalarını tarar; Godot `.tscn` arayüzlerini taramaz. UI denetimi skill üzerinden elle yapılacak.
- Godot 4.5.1 ile başlanmış, 2026-11-26'da 4.7.2'ye yükseltilmiştir (kullanıcı onayıyla). Kurulum `scripts/setup-godot.sh` ile yapılır. Yeni bir konteynerde bu betik yeniden çalıştırılmalıdır. Motor yolu `GODOT_PATH` ile verilir.
- Ekransız sunucuda godot-mcp `run_project` için sanal ekran gerekir: `xvfb-run -a` ile başlatılmalıdır. Masaüstünde gerekmez.
- Android araçları Sprint 0'da kuruldu (yukarıdaki tablo).
- Lisans dosyaları her skill klasörüne kopyalandı (MIT / Apache-2.0).
