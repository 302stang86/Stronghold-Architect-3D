class_name Weather
extends RefCounted
# Weather rules from the game calendar document. 1 game hour = 1 real minute.
const ODDS := [[34, 28, 24, 11, 3], [55, 23, 11, 6, 5], [30, 33, 23, 11, 3], [32, 32, 22, 10, 4]]
const HOURS_MIN := [4, 3, 2, 2, 2]
const HOURS_MAX := [12, 7, 5, 4, 4]
const WIND_MIN := [0.0, 5.0, 10.0, 15.0, 30.0]
const WIND_MAX := [10.0, 15.0, 20.0, 30.0, 45.0]
const SNOW_RATE := [0.0, 0.0, 0.3, 0.8, 1.2]
const WET_RATE := [0.0, 0.0, 15.0, 35.0, 60.0]
const DRY_FACTOR := [1.5, 0.8, 0.0, 0.0, 0.0]
const POOL_RATE := [0.0, 0.0, 0.3, 0.9, 1.4]

var rng := RandomNumberGenerator.new()
var day := 0          # 0 to 159
var hour := 6.0       # 0 to 18
var level := 0
var target := 0
var left := 3.0
var wind_mph := 8.0
var anomaly := 0.0
var snow := 0.0       # inches, 0 to 6
var wet := 0.0        # 0 to 100
var pool := 0.0       # 0 to 0.85
var forced := -1      # -1 automatic, otherwise a level
var forced_snow := false
var fog_today := false

func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value

func season() -> int:
	return int(day / 40.0) % 4

func temperature() -> float:
	if forced >= 0:
		if forced_snow:
			return 24.0
		return maxf(45.0, seasonal()) if forced >= 2 else seasonal()
	return seasonal() + anomaly + 8.0 * sin(PI * (hour - 3.0) / 12.0) - 2.0 * level

func seasonal() -> float:
	return 52.0 + 24.0 * cos(TAU * (day - 59.5) / 160.0)

func snowing() -> bool:
	return level >= 2 and temperature() <= 33.0

func raining() -> bool:
	return level >= 2 and temperature() > 33.0

func storm_coming() -> bool:
	return forced < 0 and target == 4 and level < 4

func force(new_level: int, is_snow := false) -> void:
	forced = new_level
	forced_snow = is_snow
	if new_level >= 0:
		level = new_level
		target = new_level
		wind_mph = (WIND_MIN[level] + WIND_MAX[level]) * 0.5 if level < 4 else 45.0
	else:
		left = 0.0

func pick_next() -> void:
	if level == target:
		var odds: Array = ODDS[season()]
		var r := rng.randf() * 100.0
		var total := 0.0
		for i in 5:
			total += odds[i]
			if r < total:
				target = i
				break
	level += signi(target - level)
	left += float(rng.randi_range(HOURS_MIN[level], HOURS_MAX[level]) if level == target else rng.randi_range(1, 2))
	wind_mph = rng.randf_range(WIND_MIN[level], WIND_MAX[level])

func advance(hours: float) -> void:
	hour += hours
	while hour >= 18.0:
		hour -= 18.0
		day = (day + 1) % 160
		anomaly = 0.6 * anomaly + rng.randf_range(-4.0, 4.0)
		fog_today = rng.randf() < 0.5
	if forced < 0:
		left -= hours
		while left <= 0.0:
			pick_next()
	var t := temperature()
	if snowing():
		snow = minf(6.0, snow + SNOW_RATE[level] * hours)
		pool = maxf(0.0, pool - 0.2 * hours)
	if t > 33.0 and snow > 0.0:
		var melted := minf(snow, ((t - 33.0) * 0.03 + (0.3 if raining() else 0.0)) * hours)
		snow -= melted
		wet = minf(100.0, wet + melted * 20.0)
		pool = minf(0.85, pool + melted * 0.12)
	if raining():
		wet = minf(100.0, wet + WET_RATE[level] * hours)
		pool = minf(0.85, pool + POOL_RATE[level] * hours)
	elif t > 33.0 and level < 2:
		wet = maxf(0.0, wet - (3.0 + maxf(0.0, t - 50.0) * 0.2) * DRY_FACTOR[level] * hours)
		pool = maxf(0.0, pool - 0.3 * DRY_FACTOR[level] * hours)

func fog_amount() -> float:
	if level > 1 or wind_mph > 10.0 or wet < 30.0 or not fog_today:
		return 0.0
	return 1.0 - smoothstep(3.0, 5.5, hour)
