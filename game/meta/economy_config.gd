class_name EconomyConfig
extends RefCounted
## Ekonominin TÜM ayar değerleri tek dosyada (ROADMAP risk T11).
## Mekanik seçilmeden kalibre edildi; Sprint 3'te seçilen mekaniğin gerçek skor dağılımıyla
## yeniden ayarlanacak. Değerler ekonomi simülasyonundan geçmek zorundadır (docs/sim/).

# --- Üreticiler (sırayla açılır) ---
const PRODUCERS := [
	{"id": "p1", "name": "Üretici 1", "base_cost": 10.0, "growth": 1.15, "rate": 0.5},
	{"id": "p2", "name": "Üretici 2", "base_cost": 250.0, "growth": 1.17, "rate": 6.0},
	{"id": "p3", "name": "Üretici 3", "base_cost": 8_000.0, "growth": 1.19, "rate": 60.0},
	{"id": "p4", "name": "Üretici 4", "base_cost": 300_000.0, "growth": 1.21, "rate": 700.0},
]
const START_RESOURCE := 10.0
## Kilometre taşı: her üreticiden her 25 adette o üreticinin üretimi ×2.
const MILESTONE_EVERY := 25
const MILESTONE_FACTOR := 2.0

# --- Tur ödülü (İ3: her tur kalıcı ilerlemeye dönüşür) ---
## Tur ödülü = max(taban, üretim_hızı × saniye) × (skor / referans skor).
const ROUND_REWARD_SECONDS := 1200.0
const ROUND_REWARD_FLOOR := 25.0
const ROUND_REFERENCE_SCORE := 500.0
## Günlük azalan verim (İ4): günün N. turundan sonra ödül çarpanı.
const DIMINISHING := [[10, 1.0], [20, 0.5], [999999, 0.25]]

# --- B: günlük çarpan ---
const DAILY_MULT_FLOOR := 1.0
const DAILY_MULT_CAP := 3.0
const DAILY_MULT_SLOPE := 2.0        # oran 1,0 (kişisel ortalama) → ×2,0
const DAILY_MULT_HISTORY_DAYS := 7
const DAILY_MULT_VALID_SECONDS := 86400
const RECORD_PERMANENT_BONUS := 0.02  # tüm zamanlar rekoru başına kalıcı +%2
const RECORD_PERMANENT_CAP := 0.5     # en fazla +%50

# --- C: prestij ---
## Prestij seviyesi L için gereken toplam üretim (bu dönemde) ve tur hedefleri.
const PRESTIGE_RESOURCE_BASE := 1.5e10      # simülasyonla kalibre (docs/sim/EKONOMI-SIM.md)
const PRESTIGE_RESOURCE_GROWTH := 3.0
## Tur hedefleri: modülden bağımsız istatistik anahtarları. Modülde olmayan anahtar "score"a düşer.
## value_base × value_growth^L
const PRESTIGE_GOALS := [
	{"stat": "score", "label": "Bir turda %s puan", "base": 600.0, "growth": 1.25},
	{"stat": "max_combo", "label": "Bir turda %s kombo", "base": 4.0, "growth": 1.3},
]
const PRESTIGE_POINT_MULT := 0.25    # prestij puanı başına kalıcı +%25 üretim
const PRESTIGE_LEVEL_FACTOR := 2.0   # her prestij seviyesi kalıcı ×2 üretim
## Kişiselleştirilmiş hedef: kişisel ortalama × 1,10 (sabit), mutlak merdivenle sınırlı.
## Zorluk artışı hedeften değil, prestij üretim eşiğinden gelir (her seviyede ×10).
const PRESTIGE_GOAL_PERSONAL := 1.10
const PRESTIGE_GOAL_PERSONAL_STEP := 0.0
const PRESTIGE_GOAL_FLOOR := 0.3       # hedef, mutlak tabanın %30'unun altına inmez
const PRESTIGE_GOAL_EMA_ALPHA := 0.2

# --- Çevrimdışı ---
const OFFLINE_CAP_SECONDS := 8 * 3600  # açık karar 3; geçici değer
const OFFLINE_EFFICIENCY := 0.25
