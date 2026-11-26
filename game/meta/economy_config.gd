class_name EconomyConfig
extends RefCounted
## Ekonomi ayarları: res://config/economy.json dosyasından yüklenir (karar: değerler JSON'da).
## Değerler mekanik seçilmeden kalibre edildi; Sprint 3'te gerçek skor dağılımıyla yeniden ayarlanacak.
## Simülasyon ve testler farklı bir dosya veya sözlükle load_from()/apply() çağırabilir.

const PATH := "res://config/economy.json"

static var PRODUCERS: Array = []
static var START_RESOURCE: float
static var MILESTONE_EVERY: int
static var MILESTONE_FACTOR: float
static var ROUND_REWARD_SECONDS: float
static var ROUND_REWARD_FLOOR: float
static var ROUND_REFERENCE_SCORE: float
static var DIMINISHING: Array
static var DAILY_MULT_FLOOR: float
static var DAILY_MULT_CAP: float
static var DAILY_MULT_SLOPE: float
static var DAILY_MULT_HISTORY_DAYS: int
static var DAILY_MULT_VALID_SECONDS: int
static var RECORD_PERMANENT_BONUS: float
static var RECORD_PERMANENT_CAP: float
static var PRESTIGE_RESOURCE_BASE: float
static var PRESTIGE_RESOURCE_GROWTH: float
static var PRESTIGE_GOALS: Array
static var PRESTIGE_POINT_MULT: float
static var PRESTIGE_LEVEL_FACTOR: float
static var PRESTIGE_GOAL_PERSONAL: float
static var PRESTIGE_GOAL_PERSONAL_STEP: float
static var PRESTIGE_GOAL_FLOOR: float
static var PRESTIGE_GOAL_EMA_ALPHA: float
static var OFFLINE_CAP_BASE_SECONDS: int
static var OFFLINE_CAP_PER_LEVEL_SECONDS: int
static var OFFLINE_CAP_MAX_SECONDS: int
static var OFFLINE_EFFICIENCY: float


static func _static_init() -> void:
	load_from(PATH)


static func load_from(path: String) -> bool:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Ekonomi ayarları okunamadı: %s" % path)
		return false
	apply(parsed)
	return true


static func apply(d: Dictionary) -> void:
	PRODUCERS = d["producers"]
	START_RESOURCE = float(d["start_resource"])
	MILESTONE_EVERY = int(d["milestone_every"])
	MILESTONE_FACTOR = float(d["milestone_factor"])
	ROUND_REWARD_SECONDS = float(d["round_reward_seconds"])
	ROUND_REWARD_FLOOR = float(d["round_reward_floor"])
	ROUND_REFERENCE_SCORE = float(d["round_reference_score"])
	DIMINISHING = d["diminishing"]
	DAILY_MULT_FLOOR = float(d["daily_mult_floor"])
	DAILY_MULT_CAP = float(d["daily_mult_cap"])
	DAILY_MULT_SLOPE = float(d["daily_mult_slope"])
	DAILY_MULT_HISTORY_DAYS = int(d["daily_mult_history_days"])
	DAILY_MULT_VALID_SECONDS = int(d["daily_mult_valid_seconds"])
	RECORD_PERMANENT_BONUS = float(d["record_permanent_bonus"])
	RECORD_PERMANENT_CAP = float(d["record_permanent_cap"])
	PRESTIGE_RESOURCE_BASE = float(d["prestige_resource_base"])
	PRESTIGE_RESOURCE_GROWTH = float(d["prestige_resource_growth"])
	PRESTIGE_GOALS = d["prestige_goals"]
	PRESTIGE_POINT_MULT = float(d["prestige_point_mult"])
	PRESTIGE_LEVEL_FACTOR = float(d["prestige_level_factor"])
	PRESTIGE_GOAL_PERSONAL = float(d["prestige_goal_personal"])
	PRESTIGE_GOAL_PERSONAL_STEP = float(d["prestige_goal_personal_step"])
	PRESTIGE_GOAL_FLOOR = float(d["prestige_goal_floor"])
	PRESTIGE_GOAL_EMA_ALPHA = float(d["prestige_goal_ema_alpha"])
	OFFLINE_CAP_BASE_SECONDS = int(d["offline_cap_base_seconds"])
	OFFLINE_CAP_PER_LEVEL_SECONDS = int(d["offline_cap_per_level_seconds"])
	OFFLINE_CAP_MAX_SECONDS = int(d["offline_cap_max_seconds"])
	OFFLINE_EFFICIENCY = float(d["offline_efficiency"])


## Çevrimdışı üst sınır: 4 saatten başlar, her prestij seviyesinde artar, en fazla 12 saat.
static func offline_cap(prestige_level: int) -> int:
	return mini(OFFLINE_CAP_MAX_SECONDS, OFFLINE_CAP_BASE_SECONDS + prestige_level * OFFLINE_CAP_PER_LEVEL_SECONDS)
