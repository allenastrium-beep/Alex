class_name Species
extends RefCounted
## 史前巨兽图鉴：数值与配色。美术优先尝试加载 assets/models/<id>.glb，
## 找不到时回退到 procedural_mesh() 的程序化低多边形模型。

const DATA := {
	# ---- 营地 ----
	"wolf": {
		"name": "狼", "hp": 60, "speed": 7.0, "scale": 0.9,
		"color": Color(0.55, 0.5, 0.45), "belly": Color(0.75, 0.7, 0.62),
		"meat": 2, "behavior": "timid", "tameable": true,
	},
	# ---- 极地 ----
	"mammoth": {
		"name": "猛犸象", "hp": 500, "speed": 4.2, "scale": 3.2,
		"color": Color(0.62, 0.58, 0.52), "belly": Color(0.8, 0.76, 0.68),
		"meat": 5, "behavior": "charge", "tameable": false,
	},
	"woolly_rhino": {
		"name": "披毛犀", "hp": 380, "speed": 5.0, "scale": 2.4,
		"color": Color(0.7, 0.66, 0.58), "belly": Color(0.85, 0.8, 0.7),
		"meat": 4, "behavior": "charge", "tameable": false,
	},
	# ---- 高山 ----
	"aurochs": {
		"name": "原牛", "hp": 300, "speed": 6.5, "scale": 2.2,
		"color": Color(0.35, 0.28, 0.22), "belly": Color(0.5, 0.42, 0.34),
		"meat": 4, "behavior": "charge", "tameable": false,
	},
	"short_face_bear": {
		"name": "短面熊", "hp": 420, "speed": 7.5, "scale": 2.6,
		"color": Color(0.45, 0.36, 0.28), "belly": Color(0.6, 0.5, 0.4),
		"meat": 5, "behavior": "predator", "tameable": false,
	},
	# ---- 雨林 ----
	"ground_sloth": {
		"name": "大地懒", "hp": 450, "speed": 2.2, "scale": 2.8,
		"color": Color(0.5, 0.42, 0.3), "belly": Color(0.65, 0.55, 0.4),
		"meat": 4, "behavior": "timid", "tameable": false,
	},
	"saber_tooth": {
		"name": "剑齿虎", "hp": 260, "speed": 8.5, "scale": 1.6,
		"color": Color(0.6, 0.45, 0.3), "belly": Color(0.78, 0.65, 0.5),
		"meat": 3, "behavior": "predator", "tameable": false,
	},
	"megalania": {
		"name": "古巨蜥", "hp": 550, "speed": 9.0, "scale": 3.0,
		"color": Color(0.4, 0.5, 0.25), "belly": Color(0.6, 0.68, 0.4),
		"meat": 6, "behavior": "predator", "tameable": false,
	},
}

static func get_data(id: String) -> Dictionary:
	return DATA.get(id, DATA["wolf"])

static func display_name(id: String) -> String:
	return get_data(id)["name"]
