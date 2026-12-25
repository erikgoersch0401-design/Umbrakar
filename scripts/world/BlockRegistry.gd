class_name BlockRegistry
extends RefCounted

## Zentrale Block-Definitionen fuer Umbrakar: Hollow (Phase 2).
## Alle Block-IDs, Eigenschaften und Atlas-Zuordnungen leben im Code.

const AIR := 0
const GRASS := 1
const DIRT := 2
const STONE := 3
const WOOD := 4
const LEAVES := 5
const SAND := 6
const WATER := 7
const SNOW := 8
const BEDROCK := 9
const GRAVEL := 10
const LAVA := 11
const UNBREAKABLE := 12

## Normal-Indizes (passend zu ChunkMesher):
## 0 = +Y (oben), 1 = -Y (unten), 2 = +X, 3 = -X, 4 = +Z, 5 = -Z
const NORMAL_TOP := 0
const NORMAL_BOTTOM := 1

const HOTBAR_BLOCKS: Array[int] = [GRASS, DIRT, STONE, WOOD, LEAVES, SAND]

const NAMES := {
	AIR: "Luft",
	GRASS: "Gras",
	DIRT: "Erde",
	STONE: "Stein",
	WOOD: "Holz",
	LEAVES: "Laub",
	SAND: "Sand",
	WATER: "Wasser",
	SNOW: "Schnee",
	BEDROCK: "Grundgestein",
	GRAVEL: "Kies",
	LAVA: "Lava",
	UNBREAKABLE: "Unzerstörbarer Block"
}

const SWATCH_TOP := {
	GRASS: Color("#4C8F36"),
	DIRT: Color("#7A4F2C"),
	STONE: Color("#88929B"),
	WOOD: Color("#764D2E"),
	LEAVES: Color("#2B6A30"),
	SAND: Color("#D4BD86")
}

const SWATCH_SIDE := {
	GRASS: Color("#6B4423"),
	DIRT: Color("#5E3B1E"),
	STONE: Color("#5E6770"),
	WOOD: Color("#57371F"),
	LEAVES: Color("#1A481F"),
	SAND: Color("#B59D67")
}


static func get_block_name(block_id: int) -> String:
	return str(NAMES.get(block_id, "Unbekannt"))


static func is_solid(block_id: int) -> bool:
	return block_id != AIR and block_id != WATER and block_id != LAVA


static func is_opaque(block_id: int) -> bool:
	return block_id != AIR and block_id != WATER and block_id != LAVA


static func is_breakable(block_id: int) -> bool:
	return block_id != AIR and block_id != WATER and block_id != LAVA and block_id != BEDROCK and block_id != UNBREAKABLE


static func is_breakable_by_supermob(block_id: int) -> bool:
	return block_id == UNBREAKABLE or is_breakable(block_id)


static func get_hardness(block_id: int) -> float:
	if block_id == UNBREAKABLE or block_id == BEDROCK:
		return INF
	if block_id == AIR or block_id == WATER or block_id == LAVA:
		return 0.0
	match block_id:
		SAND, GRAVEL:
			return 0.6
		GRASS, DIRT, SNOW:
			return 0.9
		LEAVES:
			return 0.4
		WOOD:
			return 2.0
		STONE:
			return 3.0
		_:
			return 1.5


static func is_water(block_id: int) -> bool:
	return block_id == WATER


static func is_lava(block_id: int) -> bool:
	return block_id == LAVA


static func is_fluid(block_id: int) -> bool:
	return block_id == WATER or block_id == LAVA


## Atlas-Kachel-Index (4x4 Grid in BlockAtlas):
## 0=Gras oben, 1=Gras Seite, 2=Erde, 3=Stein, 4=Holz Seite, 5=Holz Schnitt,
## 6=Laub, 7=Sand, 8=Wasser, 9=Schnee, 10=Bedrock, 11=Kies
static func get_face_tile(block_id: int, normal_idx: int) -> int:
	match block_id:
		GRASS:
			if normal_idx == NORMAL_TOP:
				return 0
			elif normal_idx == NORMAL_BOTTOM:
				return 2
			else:
				return 1
		DIRT:
			return 2
		STONE:
			return 3
		WOOD:
			if normal_idx == NORMAL_TOP or normal_idx == NORMAL_BOTTOM:
				return 5
			else:
				return 4
		LEAVES:
			return 6
		SAND:
			return 7
		WATER:
			return 8
		SNOW:
			return 9
		BEDROCK:
			return 10
		GRAVEL:
			return 11
		_:
			return 3
