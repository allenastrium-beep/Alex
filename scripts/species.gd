class_name Species
extends RefCounted
## 史前巨兽图鉴：数值、配色、攻击模式与 Boss 标记。

const DATA := {
	"wolf": {
		"name": "远古灰狼", "hp": 80.0, "speed": 7.6, "scale": 0.95,
		"color": Color(0.54, 0.50, 0.45), "belly": Color(0.80, 0.76, 0.68),
		"accent": Color(0.32, 0.78, 0.96),
		"meat": 2, "behavior": "timid", "tameable": true,
		"damage": 18.0, "attack_range": 2.4, "telegraph": 0.45, "exhaust": 0.8,
		"is_boss": false, "gait": "quadruped",
	},
	"mammoth": {
		"name": "长毛猛犸象", "hp": 420.0, "speed": 4.8, "scale": 1.45,
		"color": Color(0.56, 0.44, 0.34), "belly": Color(0.76, 0.68, 0.58),
		"accent": Color(0.94, 0.90, 0.80),
		"meat": 5, "behavior": "charge", "tameable": false,
		"damage": 28.0, "attack_range": 4.2, "telegraph": 0.95, "exhaust": 2.2,
		"is_boss": true, "gait": "heavy",
	},
	"woolly_rhino": {
		"name": "披毛犀", "hp": 340.0, "speed": 5.8, "scale": 1.3,
		"color": Color(0.64, 0.60, 0.54), "belly": Color(0.82, 0.78, 0.70),
		"accent": Color(0.88, 0.84, 0.74),
		"meat": 4, "behavior": "charge", "tameable": false,
		"damage": 24.0, "attack_range": 3.5, "telegraph": 0.85, "exhaust": 2.0,
		"is_boss": false, "gait": "heavy",
	},
	"aurochs": {
		"name": "远古原牛", "hp": 280.0, "speed": 6.8, "scale": 1.2,
		"color": Color(0.32, 0.25, 0.20), "belly": Color(0.52, 0.43, 0.35),
		"accent": Color(0.88, 0.82, 0.68),
		"meat": 4, "behavior": "charge", "tameable": false,
		"damage": 22.0, "attack_range": 3.2, "telegraph": 0.75, "exhaust": 1.8,
		"is_boss": false, "gait": "quadruped",
	},
	"short_face_bear": {
		"name": "巨型短面熊", "hp": 460.0, "speed": 7.2, "scale": 1.35,
		"color": Color(0.42, 0.32, 0.24), "belly": Color(0.64, 0.52, 0.42),
		"accent": Color(0.86, 0.80, 0.70),
		"meat": 5, "behavior": "predator", "tameable": false,
		"damage": 26.0, "attack_range": 3.6, "telegraph": 0.70, "exhaust": 1.5,
		"is_boss": true, "gait": "heavy",
	},
	"ground_sloth": {
		"name": "巨型大地懒", "hp": 400.0, "speed": 3.4, "scale": 1.35,
		"color": Color(0.48, 0.40, 0.28), "belly": Color(0.70, 0.60, 0.45),
		"accent": Color(0.88, 0.84, 0.74),
		"meat": 4, "behavior": "charge", "tameable": false,
		"damage": 24.0, "attack_range": 3.6, "telegraph": 0.90, "exhaust": 2.1,
		"is_boss": false, "gait": "heavy",
	},
	"saber_tooth": {
		"name": "剑齿虎", "hp": 260.0, "speed": 8.6, "scale": 1.1,
		"color": Color(0.76, 0.54, 0.28), "belly": Color(0.92, 0.82, 0.64),
		"accent": Color(0.96, 0.94, 0.88),
		"meat": 3, "behavior": "predator", "tameable": false,
		"damage": 22.0, "attack_range": 3.2, "telegraph": 0.55, "exhaust": 1.2,
		"is_boss": false, "gait": "quadruped",
	},
	"megalania": {
		"name": "古巨蜥王", "hp": 540.0, "speed": 7.8, "scale": 1.45,
		"color": Color(0.30, 0.48, 0.26), "belly": Color(0.62, 0.72, 0.40),
		"accent": Color(0.88, 0.76, 0.30),
		"meat": 6, "behavior": "predator", "tameable": false,
		"damage": 30.0, "attack_range": 4.0, "telegraph": 0.65, "exhaust": 1.5,
		"is_boss": true, "gait": "reptile",
	},
}

static func get_data(id: String) -> Dictionary:
	return DATA.get(id, DATA["wolf"])

static func display_name(id: String) -> String:
	return str(get_data(id)["name"])
