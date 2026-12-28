extends Node
## 全局游戏状态：关卡定义、进度、跨场景持久化。

## 每个关卡的定义。biome 决定天空/雾/地面配色与道具类型。
enum Biome { CAMP, POLAR, MOUNTAIN, RAINFOREST }

const LEVELS := [
	{
		"name": "骨屋营地",
		"sub": "驯服你的狼伙伴，准备出发",
		"biome": Biome.CAMP,
		"animals": [],
		"quota": 0,
		"hint": "靠近野狼按 E 投喂生肉即可驯服（击杀野兽获得生肉）。全部驯服后走进骨门出发。",
	},
	{
		"name": "极地冰原",
		"sub": "最后的冰河时代",
		"biome": Biome.POLAR,
		"animals": [
			{"species": "mammoth", "count": 2},
			{"species": "woolly_rhino", "count": 1},
		],
		"quota": 3,
		"hint": "猛犸象与披毛犀冲撞力惊人，保持距离，等它们疲惫后侧翼突刺！",
	},
	{
		"name": "高山雪线",
		"sub": "群山之间的荒野",
		"biome": Biome.MOUNTAIN,
		"animals": [
			{"species": "aurochs", "count": 2},
			{"species": "short_face_bear", "count": 1},
		],
		"quota": 3,
		"hint": "短面熊是顶级掠食者，绝不能硬拼。原牛冲起来很快。",
	},
	{
		"name": "热带雨林",
		"sub": "远古丛林深处",
		"biome": Biome.RAINFOREST,
		"animals": [
			{"species": "ground_sloth", "count": 2},
			{"species": "saber_tooth", "count": 1},
			{"species": "megalania", "count": 1},
		],
		"quota": 4,
		"hint": "巨型地懒行动迟缓却皮糙肉厚；古巨蜥与剑齿虎速度极快，利用树木掩护！",
	},
]

var level_index := 0
var meat := 0
var wolves_tamed := 0

func current() -> Dictionary:
	return LEVELS[level_index]

func is_last() -> bool:
	return level_index >= LEVELS.size() - 1

func advance() -> void:
	level_index += 1
	meat = 0

func restart() -> void:
	level_index = 0
	meat = 0
	wolves_tamed = 0
