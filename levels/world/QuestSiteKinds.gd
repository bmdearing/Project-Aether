class_name QuestSiteKinds
extends RefCounted
## What each kind of quest area is made of (WorldQuestSites). Offsets are
## metres from the middle: x right, y out of the front, turned with the site.
## `spots` are named places for a quest to use; every kind has the first four:
##   arrive  where the way in is          giver  somebody to talk to stands here
##   goal    the thing to take or do      boss   where the worst of them stands
## Pieces are WorldSetPieces models, foes CreatureBand posts. Placeholder rosters.

const CHAMPION := Constants.EnemyRarity.CHAMPION

const KINDS := {
	"convoy": {"title": "Ambushed Convoy", "radius": 34.0, "clear": 20.0, "way": CreatureBand.Way.CAMP, "range": 18.0, "by_road": true,
		"pieces": [{"model": "sites/wagon_wreck", "at": Vector2(0, 0), "turn": 20}, {"model": "sites/wagon_wreck", "at": Vector2(-11, -3), "turn": 160},
			{"model": "props/crate_stack", "at": Vector2(5.5, 3), "turn": 30}, {"model": "props/drums", "at": Vector2(-5.5, 4), "turn": 70}, {"model": "sites/bone_heap", "at": Vector2(9, -5)},
			{"model": "sites/campfire", "at": Vector2(3, -8)}],
		"foes": [{"unit": "unchartered_bandit", "at": Vector2(5, -6)}, {"unit": "unchartered_bandit", "at": Vector2(1, -10.5)}, {"unit": "unchartered_bandit", "at": Vector2(-8, 3)}, {"unit": "unchartered_bandit", "at": Vector2(7, 5)},
			{"unit": "unchartered_bandit", "at": Vector2(3, -4.5), "rarity": CHAMPION}],
		"spots": {"arrive": Vector2(0, 28), "giver": Vector2(-14, 16), "goal": Vector2(4.4, 1.2), "boss": Vector2(3, -4.5), "ambush": Vector2(16, -14)}},
	"bandit_camp": {"title": "Bandit Camp", "radius": 42.0, "clear": 24.0, "way": CreatureBand.Way.CAMP, "range": 24.0,
		"pieces": [{"model": "sites/campfire", "at": Vector2(0, 0)}, {"model": "sites/tent", "at": Vector2(-8, -5), "turn": 55}, {"model": "sites/tent", "at": Vector2(-3, -10), "turn": 15}, {"model": "sites/tent", "at": Vector2(5, -10), "turn": -20},
			{"model": "sites/cage", "at": Vector2(11, -6), "turn": -50}, {"model": "sites/watch_post", "at": Vector2(-11, 10), "turn": 0},
			{"model": "sites/palisade", "at": Vector2(-7.4, 15), "turn": 8}, {"model": "sites/palisade", "at": Vector2(-3, 15.6)}, {"model": "sites/palisade", "at": Vector2(5, 15.4), "turn": -4}, {"model": "sites/palisade", "at": Vector2(9.4, 14.4), "turn": -22},
			{"model": "sites/palisade", "at": Vector2(13, 11.6), "turn": -52}, {"model": "sites/palisade", "at": Vector2(-15.4, 5), "turn": 78}, {"model": "sites/palisade", "at": Vector2(-15.8, 0.4), "turn": 95},
			{"model": "props/crate_stack", "at": Vector2(9, 1), "turn": 20}, {"model": "props/drums", "at": Vector2(8, 5), "turn": 100}, {"model": "props/scrap_heap_small", "at": Vector2(-11, -11)}],
		"foes": [{"unit": "unchartered_bandit", "at": Vector2(2.4, 1.6)}, {"unit": "unchartered_bandit", "at": Vector2(-2.6, 1)}, {"unit": "unchartered_bandit", "at": Vector2(1, 12)}, {"unit": "unchartered_bandit", "at": Vector2(9, -3)},
			{"unit": "unchartered_bandit", "at": Vector2(-6, 8)}, {"unit": "unchartered_bandit", "at": Vector2(3, -6)}, {"unit": "unchartered_bandit", "at": Vector2(-3, -6), "rarity": CHAMPION}],
		"spots": {"arrive": Vector2(1, 34), "giver": Vector2(-14, 30), "goal": Vector2(9, 2.4), "boss": Vector2(-3, -6), "captive": Vector2(11, -6)}},
	"ruin": {"title": "Fallen Watchtower", "radius": 36.0, "clear": 20.0, "way": CreatureBand.Way.STILL, "range": 20.0,
		"pieces": [{"model": "sites/ruin_tower", "at": Vector2(0, -4)}, {"model": "sites/ruin_wall", "at": Vector2(9.5, 1), "turn": -70}, {"model": "sites/ruin_wall", "at": Vector2(-10, 0), "turn": 82}, {"model": "sites/ruin_wall", "at": Vector2(-5, 10.5), "turn": 5}],
		"foes": [{"unit": "hollowed_remnant", "at": Vector2(4, 4), "yaw": 0.4}, {"unit": "hollowed_lurcher", "at": Vector2(-5, 5)}, {"unit": "hollowed_lurcher", "at": Vector2(7, 6)}, {"unit": "hollowed_lurcher", "at": Vector2(-7, -8)},
			{"unit": "hollowed_remnant", "at": Vector2(0, 7.5), "rarity": CHAMPION}],
		"spots": {"arrive": Vector2(4, 28), "giver": Vector2(12, 24), "goal": Vector2(0, -4.5), "boss": Vector2(0, 7.5)}},
	"stones": {"title": "Standing Stones", "radius": 34.0, "clear": 18.0, "way": CreatureBand.Way.GRAZE, "range": 13.0,
		"pieces": [{"model": "sites/aether_altar", "at": Vector2(0, 0)},
			{"model": "sites/standing_stone", "at": Vector2(0, -12), "turn": 0}, {"model": "sites/standing_stone", "at": Vector2(9.4, -7.5), "turn": -51}, {"model": "sites/standing_stone", "at": Vector2(11.7, 2.7), "turn": -103},
			{"model": "sites/standing_stone", "at": Vector2(5.2, 10.8), "turn": -154}, {"model": "sites/standing_stone", "at": Vector2(-5.2, 10.8), "turn": 154}, {"model": "sites/standing_stone", "at": Vector2(-11.7, 2.7), "turn": 103},
			{"model": "sites/standing_stone", "at": Vector2(-9.4, -7.5), "turn": 51}],
		"foes": [{"unit": "aetherial_shardling", "at": Vector2(4, 2)}, {"unit": "aetherial_shardling", "at": Vector2(-4, 3)}, {"unit": "aetherial_shardling", "at": Vector2(5, -5)}, {"unit": "aetherial_shardling", "at": Vector2(-6, -4)},
			{"unit": "crystal_wolf", "at": Vector2(-3, 7)}, {"unit": "crystal_wolf", "at": Vector2(0, -6), "rarity": CHAMPION}],
		"spots": {"arrive": Vector2(0, 26), "giver": Vector2(8, 22), "goal": Vector2(0, 2.9), "boss": Vector2(0, -6)}},
	"airship": {"title": "Crashed Airship", "radius": 46.0, "clear": 26.0, "way": CreatureBand.Way.CAMP, "range": 24.0,
		"pieces": [{"model": "sites/airship_hull", "at": Vector2(0, 0), "turn": 12}, {"model": "sites/airship_engine", "at": Vector2(-15, 9), "turn": 35}, {"model": "sites/airship_engine", "at": Vector2(14, -15), "turn": 160},
			{"model": "props/scrap_sheets", "at": Vector2(9, 9), "turn": 20}, {"model": "props/pipe_spill", "at": Vector2(-9, -10), "turn": 75}, {"model": "props/engine_wreck", "at": Vector2(11, -5), "turn": 40}, {"model": "sites/tent", "at": Vector2(12, 13), "turn": 200},
			{"model": "sites/campfire", "at": Vector2(7.5, 15.5)}],
		"foes": [{"unit": "unchartered_bandit", "at": Vector2(9.5, 14)}, {"unit": "unchartered_bandit", "at": Vector2(6, 17.4)}, {"unit": "unchartered_bandit", "at": Vector2(-8, 4)}, {"unit": "unchartered_bandit", "at": Vector2(9, 2)},
			{"unit": "clockwork_tripod", "at": Vector2(-10, 14)}, {"unit": "unchartered_bandit", "at": Vector2(5, 14), "rarity": CHAMPION}],
		"spots": {"arrive": Vector2(0, 38), "giver": Vector2(18, 28), "goal": Vector2(6.5, 0), "boss": Vector2(5, 14), "engine": Vector2(-13, 12)}},
	"den": {"title": "Wolf Den", "radius": 34.0, "clear": 18.0, "way": CreatureBand.Way.GRAZE, "range": 18.0,
		"pieces": [{"model": "sites/beast_den", "at": Vector2(0, -8), "size": 1.6}, {"model": "sites/bone_heap", "at": Vector2(5, 0)}, {"model": "sites/bone_heap", "at": Vector2(-6, 1), "turn": 120}, {"model": "sites/ribcage", "at": Vector2(-10, -4), "turn": 40, "size": 0.7}],
		"foes": [{"unit": "dire_wolf", "at": Vector2(5, 3)}, {"unit": "dire_wolf", "at": Vector2(-4, 4)}, {"unit": "dire_wolf", "at": Vector2(8, -3)}, {"unit": "dire_wolf", "at": Vector2(-8, 1)}, {"unit": "dire_wolf", "at": Vector2(2, 6)},
			{"unit": "dire_wolf", "at": Vector2(0, -1.5), "rarity": CHAMPION}],
		"spots": {"arrive": Vector2(0, 26), "giver": Vector2(-10, 24), "goal": Vector2(0, -3), "boss": Vector2(0, -1.5)}},
	"dig": {"title": "Forbidden Dig", "radius": 38.0, "clear": 21.0, "way": CreatureBand.Way.ROAM, "range": 18.0,
		"pieces": [{"model": "sites/dig_frame", "at": Vector2(0, 0)}, {"model": "sites/tent", "at": Vector2(-11, 6), "turn": 95}, {"model": "props/ore_cart", "at": Vector2(5.5, 6), "turn": 25}, {"model": "props/lumber_stack", "at": Vector2(9.5, -3), "turn": 80},
			{"model": "props/crate_stack", "at": Vector2(-8, 9.5), "turn": 10}, {"model": "sites/bone_heap", "at": Vector2(3, 9)}, {"model": "sites/notice_board", "at": Vector2(-6, 16), "turn": 12}],
		"foes": [{"unit": "maw_hound", "at": Vector2(4, 4)}, {"unit": "maw_hound", "at": Vector2(-5, 4)}, {"unit": "maw_hound", "at": Vector2(6, -5)}, {"unit": "maw_hound", "at": Vector2(-7, -4)}, {"unit": "maw_gape", "at": Vector2(0, 5), "rarity": CHAMPION}],
		"spots": {"arrive": Vector2(0, 28), "giver": Vector2(-8, 20), "goal": Vector2(0, 2.6), "boss": Vector2(0, 5)}},
	"roost": {"title": "Dragon Roost", "radius": 55.0, "clear": 26.0, "way": CreatureBand.Way.GRAZE, "range": 20.0,
		"pieces": [{"model": "sites/dragon_nest", "at": Vector2(0, -8), "size": 1.3}, {"model": "sites/ribcage", "at": Vector2(12, 3), "turn": -30}, {"model": "sites/ribcage", "at": Vector2(-13, -2), "turn": 70, "size": 0.8}, {"model": "sites/bone_heap", "at": Vector2(6, 10)},
			{"model": "sites/bone_heap", "at": Vector2(-8, 8), "turn": 60}, {"model": "sites/wagon_wreck", "at": Vector2(-15, 14), "turn": 130}],
		"foes": [{"unit": "young_dragon", "at": Vector2(0, 6)}],
		"spots": {"arrive": Vector2(0, 44), "giver": Vector2(16, 40), "goal": Vector2(0, -8), "boss": Vector2(0, 6)}},
}
