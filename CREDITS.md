# Asset kaynakları

Tüm asset'ler Kenney (www.kenney.nl) tarafından üretilmiştir. Lisans: **CC0 1.0** (kamu malı). Ticari kullanım serbest, atıf zorunlu değil; yine de kaynak kaydı tutulur (ROADMAP 5.1).

**İndirme yolu:** kenney.nl bulut ortamının ağ politikasında kapalı olduğundan paketler, Kenney paketlerini değiştirmeden barındıran GitHub aynasından alındı: `github.com/series-ai/jam-ready-assets` (Git LFS). Lisans metni: `game/assets/kenney/License-CC0.txt`.

| Dosya (`game/assets/kenney/`) | Kenney paketi | Özgün dosya |
|---|---|---|
| `gfx/tiles.png` | Topdown Shooter | `Tilesheet/tilesheet_complete.png` |
| `gfx/characters.png` | Topdown Shooter | `Spritesheet/spritesheet_characters.png` |
| `gfx/puff.png` | Smoke Particles | `PNG/White puff/whitePuff00.png` |
| `gfx/star.png`, `gfx/dirt.png`, `gfx/circle.png` | Particle Pack | `star_06.png`, `dirt_02.png`, `circle_05.png` |
| `sfx/crate1.ogg`, `sfx/crate2.ogg` | Impact Sounds | `impactPlank_medium_000/002.ogg` |
| `sfx/wood_heavy.ogg` | Impact Sounds | `impactWood_heavy_001.ogg` |
| `sfx/glass1.ogg`, `sfx/glass2.ogg` | Impact Sounds | `impactGlass_medium_000/003.ogg` |
| `sfx/metal1.ogg`, `sfx/metal2.ogg` | Impact Sounds | `impactMetal_medium_001.ogg`, `impactMetal_heavy_002.ogg` |
| `sfx/heart.ogg`, `sfx/soft.ogg` | Impact Sounds | `impactSoft_heavy_000.ogg`, `impactSoft_medium_001.ogg` |
| `sfx/fruit1.ogg`, `sfx/fruit2.ogg` | Impact Sounds | `impactGeneric_light_002/004.ogg` |
| `sfx/caught.ogg` | Impact Sounds | `impactPunch_heavy_001.ogg` |
| `sfx/bush.ogg` | Impact Sounds | `footstep_grass_001.ogg` |
| `sfx/woosh.ogg` | Foley Sounds | `Woosh/woosh1.ogg` |
| `sfx/bank.ogg`, `sfx/alert.ogg`, `sfx/chase.ogg`, `sfx/coin.ogg`, `sfx/tick.ogg`, `sfx/flap.ogg` | Interface Sounds | `confirmation_002`, `question_002`, `error_006`, `drop_002`, `tick_001`, `scratch_003` (.ogg) |
| `sfx/start.ogg`, `sfx/end.ogg` | Music Jingles | `Audio (Pizzicato)/jingles-pizzicato_00/04.ogg` |

**Not:** Kenney fontları Türkçe karakterleri (ğ, ş, ı, İ) içermediği için kullanılmadı; Godot'nun varsayılan fontu kullanılıyor. Görsel kimlik aşamasında (Sprint 4) Türkçe destekli SIL OFL bir font seçilecek.

## Kural Dışı 3D (2026-11-27)

Aynı kaynak (Kenney, CC0, `series-ai/jam-ready-assets` aynası). Her kit kendi `Textures/colormap.png` dokusuyla birlikte `game/assets/kenney3d/<kit>/` altında, özgün dosya adlarıyla durur.

| Klasör | Kenney paketi | Dosyalar |
|---|---|---|
| `kenney3d/car/` | Car Kit | police, sedan, taxi, van, delivery, suv, garbage-truck, tractor-police, cone, box, debris-tire/door/bumper, wheel-default |
| `kenney3d/chars/` | Mini Characters | character-male-a…f, character-female-a…f (animasyonlu) |
| `kenney3d/city/` | City Kit (Commercial) | building-a…h, low-detail-building-a…d, detail-awning, detail-parasol-a |
| `kenney3d/roads/` | City Kit (Roads) | road-straight, road-crossroad, road-square, tile-low, light-square, construction-cone, construction-barrier |
| `kenney3d/sub/` | City Kit (Suburban) | tree-large, tree-small, planter, fence-low |
| `kenney3d/food/` | Food Kit | watermelon, pineapple, apple, cabbage, pizza-box, bag |
| `kenney/music/` | Music Loops | MishiefStroll.ogg ("Mishief Stroll"), PolkaTrain.ogg ("Polka Train") |
| `kenney/sfx/` | Digital Audio | twoTone1, lowThreeTone, powerUp2, phaserUp3 |
| `kenney/sfx/` | Sci-fi Sounds | explosionCrunch_000/002, engineCircular_000, impactMetal_002, lowFrequency_explosion_000 |
| `kenney/sfx/` | Impact Sounds | impactPunch_medium_000, impactSoft_heavy_002, footstep_concrete_000/002, impactGlass_heavy_001 |

**Tank:** Kenney'de 3D tank yok. Oyundaki tank, Kenney paletine uygun basit geometrik parçalardan kodla kurulur (ayrı asset yok).

## Font
| Dosya | Font | Lisans | Kaynak |
|---|---|---|---|
| `assets/fonts/LuckiestGuy-Regular.ttf` | Luckiest Guy (Astigmatic) | Apache 2.0 (`LuckiestGuy-LICENSE.txt`) | `github.com/google/fonts` (apache/luckiestguy) |

Türkçe karakterlerin (ğ, ş, ı, İ) tamamını içerdiği doğrulandı. ROADMAP 5.2 SIL OFL der; Apache 2.0 da ticari kullanıma izin veren serbest bir lisanstır.

## Arayüz (A2.1)
| Dosya (`game/assets/kenney/ui/`) | Kenney paketi | Özgün dosya |
|---|---|---|
| `round_<renk>.png`, `rect_<renk>.png` | UI Pack | `PNG/<Renk>/Double/button_round_depth_gradient.png`, `button_rectangle_depth_gradient.png` |
| `ic_target`, `ic_exit`, `ic_arrowUp`, `ic_musicOn`, `ic_gear`, `ic_exclamation`, `ic_star`, `ic_question` | Game Icons | `PNG/White/2x/*.png` |
| `ic_car`, `ic_fightFist`, `ic_flag`, `ic_pointer` | Game Icons Expansion | `PNG/White/2x/*.png` |

## Manşet arayüzü fontları (A3.1)
| Dosya | Font | Lisans | Kaynak |
|---|---|---|---|
| `assets/fonts/Anton-Regular.ttf` | Anton (The Anton Project Authors) | SIL OFL 1.1 (`Anton-OFL.txt`) | github.com/google/fonts (ofl/anton) |
| `assets/fonts/BarlowCondensed-Bold.ttf` | Barlow Condensed (The Barlow Project Authors) | SIL OFL 1.1 (`BarlowCondensed-OFL.txt`) | github.com/google/fonts (ofl/barlowcondensed) |

İkisinde de Türkçe karakterlerin (ğ, ş, ı, İ, ç, ö, ü) tamamı doğrulandı.

## A7-G · Meydan (yarı gerçekçi) varlıkları — hepsi CC0 1.0

| Varlık | Kaynak | Lisans | Konum |
|---|---|---|---|
| HDRI gökyüzü `palermo_square` (2k) | Poly Haven — polyhaven.com/a/palermo_square | CC0 | `game/assets/cc0/hdri/` |
| PBR dokular (1k: renk, normal GL, ARM): cobblestone_floor_04, asphalt_02, rectangular_paving, painted_plaster_wall, grey_plaster, plastered_stone_wall, clay_roof_tiles, brick_wall_001, brown_planks_05, green_metal_rust, fabric_pattern_05, concrete_floor_painted | Poly Haven — polyhaven.com/textures | CC0 | `game/assets/cc0/tex/` |
| Modeller (1k glTF): street_lamp_01, fire_hydrant, metal_trash_can, painted_wooden_bench, wooden_crate_01, plastic_crate_01, wooden_barrels_01, barrel_03, propane_tank, planter_box_01, potted_plant_01, concrete_road_barrier, utility_box_01, outdoor_table_chair_set_01, rollershutter_door, rollershutter_window_01, food_apple_01, bananas, water_manhole_cover, trashbag | Poly Haven — polyhaven.com/models | CC0 | `game/assets/cc0/models/` |
| Parçalı araba ve heykel (covered_car, horse_statue_01'den Blender Cell Fracture ile önceden parçalandı) | Poly Haven | CC0 | `game/assets/cc0/frac/` |
| Duvar / pencere panelleri (Blender'da üretildi, Cell Fracture) | bu proje | CC0 | `game/assets/cc0/frac/panel_*.glb` |
| Tank "Panzerkampfwagen III" (amblem yok; boyalı metal PBR ile giydirildi) | OpenGameArt — opengameart.org/content/panzerkampfwagen-iii | CC0 | `game/assets/cc0/frac/tank.glb` |
| Karakter: Universal Animation Library (UAL1_Standard, animasyonlu manken) | Quaternius — quaternius.com/packs/universalanimationlibrary.html (ayna: github.com/series-ai/jam-ready-assets) | CC0 | `game/assets/cc0/karakter/` |
| Sesler: kırılma/düşme/çarpma (bfh1_*) | OpenGameArt — "75 CC0 breaking / falling / hit sfx" | CC0 | `game/assets/cc0/ses/` |
| Sesler: explosion, shot_01/02, machine_01 | OpenGameArt — "100 CC0 SFX" | CC0 | `game/assets/cc0/ses/` |
| Ses: crowd_shouting | OpenGameArt — "Crowd Shouting/Speaking Ambience" | CC0 | `game/assets/cc0/ses/` |
