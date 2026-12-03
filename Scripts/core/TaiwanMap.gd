class_name TaiwanMap
extends RefCounted
## The story campaign's map: Taiwan, Penghu, Kinmen and Matsu, and the Fujian coast across the
## Taiwan Strait, rasterized from approximate coordinates onto the game's hex grid (about 19 km
## per column and 17 km per row; north is up, the mainland is to the west).
##
## The rows are offset ("odd-r") columns. Legend: ~ deep sea, - shallows, b beach, g plains,
## f forest, h hills, m mountains, i small island, C the mainland (not part of the battle).
## Only cities are named after real places. Infrastructure is generic and not placed on any
## real facility.

const W := 22
const H := 31
const LON0 := 118.3
const DLON := 0.1874
const LAT0 := 26.3
const DLAT := 0.15

const ROWS := [
	"CCCCCCCCC-~~~~~~~~~~~~",
	"CCCCCCCCi-~~~~~~~~~~~~",
	"CCCCCCCC--~~~~~~~~~~~~",
	"CCCCCCC-~~~~~~~~~~~~~~",
	"CCCCCCCC--~~~~~~~~~~~~",
	"CCCCCCCCC-~~~~~~~~~~~~",
	"CCCCCCC---~~~~~~~--~~~",
	"CCCCC--~~~~~~~~--f--~~",
	"CCCC--~~~~~~~~~-hggf-~",
	"CCC-~~~~~~~~~--fgmm-~~",
	"CCC-~~~~~~~~~-gffmg-~~",
	"CC-~~~~~~~~~-bhmmmm-~~",
	"Ci-~~~~~~~~~-bhmmmf-~~",
	"--~~~~~~~~~-bffmmh-~~~",
	"~~~~~~~~~~~-bgfmmmg-~~",
	"~~~~~~~~~~-bghmmmg-~~~",
	"~~~~~~~~~~-bghmmmf-~~~",
	"~~~~~~--~-bgffmmh-~~~~",
	"~~~~~~-i--bghfmmmh-~~~",
	"~~~~~~--~-bghmmmh-~~~~",
	"~~~~~~-i--bghmmmf-~~~~",
	"~~~~~~--~-bffmmhf-~~~~",
	"~~~~~~~~~-ggfmmmh-~~~~",
	"~~~~~~~~~-bhmmmh--~~~~",
	"~~~~~~~~~~-hhmmg-i-~~~",
	"~~~~~~~~~~-gmm----~~~~",
	"~~~~~~~~~~-ifmm-~~~~~~",
	"~~~~~~~~~~--mm-~--~~~~",
	"~~~~~~~~~~~~-m-~-i-~~~",
	"~~~~~~~~~~~~-h-~--~~~~",
	"~~~~~~~~~~~~~--~~~~~~~",
]

const LEGEND := {"~": "deep", "-": "shallow", "b": "beach", "g": "plains", "f": "forest", "h": "hills",
	"m": "mountain", "i": "plains", "C": "mainland"}

## Offset (column, row) positions.
const CAPITAL := {"name": "Taipei", "pos": Vector2i(17, 8)}
const CITIES := [
	{"name": "Keelung", "pos": Vector2i(18, 8)},
	{"name": "Taoyuan", "pos": Vector2i(16, 9)},
	{"name": "Hsinchu", "pos": Vector2i(14, 10)},
	{"name": "Yilan", "pos": Vector2i(18, 10)},
	{"name": "Taichung", "pos": Vector2i(13, 14)},
	{"name": "Hualien", "pos": Vector2i(17, 15)},
	{"name": "Magong", "pos": Vector2i(7, 18)},
	{"name": "Chiayi", "pos": Vector2i(11, 19)},
	{"name": "Tainan", "pos": Vector2i(10, 22)},
	{"name": "Taitung", "pos": Vector2i(15, 24)},
	{"name": "Kaohsiung", "pos": Vector2i(11, 25)},
]
## The science-park city whose chip fabs the world depends on.
const FOUNDRY := "Hsinchu"
const START_FLAK := Vector2i(16, 8)
const START_RADAR := Vector2i(17, 9)
const POWER := Vector2i(11, 16)
const POWER_NAME := "West Coast LNG Power Station"
const CABLE := Vector2i(19, 8)
const CABLE_NAME := "North-east Cable Landing"
const WINDFARM := [Vector2i(10, 15), Vector2i(10, 16)]
const FISHFARMS := [Vector2i(9, 20), Vector2i(9, 21)]
const LIGHTHOUSE := Vector2i(17, 7)

## Map labels by longitude and latitude: [text, lon, lat, kind].
const LABELS := [
	["FUJIAN (PRC)", 118.75, 25.75, "mainland"],
	["Fuzhou", 119.25, 26.12, "mainland_city"],
	["Quanzhou", 118.62, 24.98, "mainland_city"],
	["Xiamen", 118.05, 24.62, "mainland_city"],
	["Pingtan", 119.55, 25.55, "mainland_city"],
	["Kinmen", 118.45, 24.3, "island"],
	["Matsu", 120.25, 26.2, "island"],
	["PENGHU", 119.1, 23.45, "island"],
	["Green I.", 121.78, 22.68, "island"],
	["Orchid I.", 121.86, 22.06, "island"],
	["TAIWAN STRAIT", 119.2, 24.25, "sea"],
	["PACIFIC OCEAN", 122.05, 23.3, "sea"],
	["BASHI CHANNEL", 120.3, 21.95, "sea"],
	["median line", 120.95, 26.0, "line"],
]
## The strait's median line (the "Davis line"), which the PLA has crossed routinely since 2020.
const MEDIAN := [[121.3, 26.3], [117.9, 22.9]]


static func cell(col: int, row: int) -> Vector2i:
	return Hex.offset_to_axial(col, row)


static func geo_to_pixel(lon: float, lat: float) -> Vector2:
	return Vector2(Hex.SIZE * Hex.SQRT3 * (lon - LON0) / DLON, Hex.SIZE * 1.5 * (LAT0 - lat) / DLAT)


## Builds the map in the same shape MapGen.generate returns.
static func generate() -> Dictionary:
	var tiles := {}
	var cells: Array = []
	for r in H:
		var row: String = ROWS[r]
		for c in W:
			var h := cell(c, r)
			tiles[h] = LEGEND[row[c]]
			cells.append(h)
	var cities: Array = []
	for c in CITIES:
		cities.append({"pos": cell(c["pos"].x, c["pos"].y), "name": c["name"]})
	var land := 0
	for h in cells:
		if not Defs.TERRAIN[tiles[h]]["water"] and not Defs.TERRAIN[tiles[h]].get("foreign", false):
			land += 1
	return {
		"tiles": tiles,
		"cells": cells,
		"capital": cell(CAPITAL["pos"].x, CAPITAL["pos"].y),
		"capital_name": CAPITAL["name"],
		"cities": cities,
		"start_flak": cell(START_FLAK.x, START_FLAK.y),
		"start_radar": cell(START_RADAR.x, START_RADAR.y),
		"power": cell(POWER.x, POWER.y),
		"power_name": POWER_NAME,
		"cable": cell(CABLE.x, CABLE.y),
		"cable_name": CABLE_NAME,
		"carriers": [],
		"land_count": land,
		"island_count": 1,
	}


## Hand-placed scenery that the generic environment pass would put elsewhere, plus labels and
## the median line (in pixels).
static func decorate(env: Dictionary) -> void:
	env["theater"] = {"region": "Taiwan Strait", "season": "winter_monsoon"}
	env["windfarm"] = WINDFARM.map(func(p): return cell(p.x, p.y))
	env["fishfarms"] = FISHFARMS.map(func(p): return cell(p.x, p.y))
	env["lighthouse"] = cell(LIGHTHOUSE.x, LIGHTHOUSE.y)
	var labels: Array = []
	for l in LABELS:
		labels.append({"text": l[0], "pos": geo_to_pixel(l[1], l[2]), "kind": l[3]})
	env["labels"] = labels
	env["median"] = [geo_to_pixel(MEDIAN[0][0], MEDIAN[0][1]), geo_to_pixel(MEDIAN[1][0], MEDIAN[1][1])]
