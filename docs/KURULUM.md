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

## Notlar
- impeccable tasarım hook'u (`settings.json`) kurulmadı. Hook HTML/CSS/JSX dosyalarını tarar; Godot `.tscn` arayüzlerini taramaz. UI denetimi skill üzerinden elle yapılacak.
- Godot 4.5.1 (resmi sürüm, kullanıcı onayıyla) `scripts/setup-godot.sh` ile kurulur. Yeni bir konteynerde bu betik yeniden çalıştırılmalıdır. Motor yolu `GODOT_PATH` ile verilir.
- Ekransız sunucuda godot-mcp `run_project` için sanal ekran gerekir: `xvfb-run -a` ile başlatılmalıdır. Masaüstünde gerekmez.
- Android dışa aktarım şablonları, JDK 17 ve Android SDK Sprint 0'da kurulacaktır (yaklaşık 1 GB).
- Lisans dosyaları her skill klasörüne kopyalandı (MIT / Apache-2.0).
