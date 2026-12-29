extends Node
## 全局游戏状态：关卡定义、进度、狼群持久化与战斗统计。

enum Biome { CAMP, POLAR, MOUNTAIN, RAINFOREST }

const LEVELS := [
	{
		"name": "骨屋营地",
		"sub": "微风谷地 · 驯服你的灵魂狼群",
		"biome": Biome.CAMP,
		"animals": [],
		"quota": 0,
		"hint": "你随身带着 3 份风干生肉。靠近 3 只野狼按 E 投喂驯服，集结狼群后向北走进远古骨门！",
	},
	{
		"name": "极地冰原",
		"sub": "最后冰河纪 · 巨兽迁徙之路",
		"biome": Biome.POLAR,
		"animals": [
			{"species": "mammoth", "count": 2},
			{"species": "woolly_rhino", "count": 1},
		],
		"quota": 3,
		"hint": "巨兽冲撞前会有红光蓄力！按 Space 翻滚闪避，趁它们力竭低头时打 3 段连击或右键投矛！",
	},
	{
		"name": "高山雪线",
		"sub": "云巅圣脊 · 远古掠食者领地",
		"biome": Biome.MOUNTAIN,
		"animals": [
			{"species": "aurochs", "count": 2},
			{"species": "short_face_bear", "count": 1},
		],
		"quota": 3,
		"hint": "短面熊凶猛无比，善用 R 键吹哨召唤狼群包抄，血量不足时按 F 吃生肉回血。",
	},
	{
		"name": "热带雨林",
		"sub": "翡翠秘境 · 终极史前猎场",
		"biome": Biome.RAINFOREST,
		"animals": [
			{"species": "ground_sloth", "count": 2},
			{"species": "saber_tooth", "count": 1},
			{"species": "megalania", "count": 1},
		],
		"quota": 4,
		"hint": "古巨蜥与剑齿虎迅捷致命！保持机动，用投矛牵制并让狼群分担仇恨。",
	},
]

var level_index := 0
var meat := 3
var wolves_tamed := 0
var total_kills := 0
var best_combo := 0
var started := false

func current() -> Dictionary:
	return LEVELS[clampi(level_index, 0, LEVELS.size() - 1)]

func is_last() -> bool:
	return level_index >= LEVELS.size() - 1

func advance() -> void:
	level_index = mini(level_index + 1, LEVELS.size() - 1)
	# 保留部分生肉供下一关回血，不再清零
	meat = maxi(meat, 2)

func restart() -> void:
	level_index = 0
	meat = 3
	wolves_tamed = 0
	total_kills = 0
	best_combo = 0
