extends RefCounted
## Achievement catalog. Profile owns the save and the point bank.

static func all() -> Array:
	return [
		{"id": "first_kill", "title": "First contact", "detail": "Destroy one ship.", "points": 5, "test": "kills", "need": 1},
		{"id": "round_10", "title": "Hold ten", "detail": "Reach round 10 in one run.", "points": 10, "test": "round", "need": 10},
		{"id": "round_25", "title": "Hold twenty-five", "detail": "Reach round 25 in one run.", "points": 15, "test": "round", "need": 25},
		{"id": "round_50", "title": "Deep lane", "detail": "Reach round 50 in one run.", "points": 25, "test": "round", "need": 50},
		{"id": "round_80", "title": "No way home yet", "detail": "Reach round 80 in one run.", "points": 40, "test": "round", "need": 80},
		{"id": "act_2", "title": "Second act", "detail": "Reach act 2.", "points": 10, "test": "act", "need": 2},
		{"id": "act_4", "title": "The picket", "detail": "Reach act 4.", "points": 20, "test": "act", "need": 4},
		{"id": "act_6", "title": "Full armory", "detail": "Reach act 6. Every weapon is unlocked.", "points": 30, "test": "act", "need": 6},
		{"id": "research_10", "title": "Bench work", "detail": "Buy 10 research ranks.", "points": 10, "test": "research", "need": 10},
		{"id": "research_40", "title": "Long study", "detail": "Buy 40 research ranks.", "points": 25, "test": "research", "need": 40},
		{"id": "gold_1000", "title": "Scrap", "detail": "Earn 1,000 gold.", "points": 10, "test": "gold", "need": 1000},
		{"id": "gold_10000", "title": "Salvage hold", "detail": "Earn 10,000 gold.", "points": 25, "test": "gold", "need": 10000},
		{"id": "boss_1", "title": "Hex broken", "detail": "Destroy a hex boss.", "points": 15, "test": "boss", "need": 1},
		{"id": "boss_10", "title": "Ten hexes", "detail": "Destroy 10 hex bosses.", "points": 30, "test": "boss", "need": 10},
		{"id": "circle_100", "title": "Swarm", "detail": "Destroy 100 circles.", "points": 10, "test": "kind", "need": 100, "kind": "circle"},
		{"id": "roster", "title": "Seen them all", "detail": "Destroy at least one of every ship type.", "points": 20, "test": "roster"},
		{"id": "rail_25000", "title": "Rail time", "detail": "The railgun deals 25,000 damage.", "points": 10, "test": "damage", "need": 25000, "weapon": "rail"},
		{"id": "every_weapon", "title": "Every barrel", "detail": "Deal 1,000 damage with each weapon.", "points": 20, "test": "every_weapon", "need": 1000},
		{"id": "rail_only", "title": "Bare rail", "detail": "Reach round 15 without fitting another weapon.", "points": 20, "test": "rail_only", "need": 15},
		{"id": "full_fit", "title": "Everything live", "detail": "Fit all six weapons in one run.", "points": 15, "test": "full_fit"},
		{"id": "low_hull", "title": "Still flying", "detail": "Start a round after round 8 under 15% hull and finish that round.", "points": 15, "test": "low_hull"},
	]


static func met(spec: Dictionary) -> bool:
	var need := int(spec.get("need", 0))
	match str(spec.get("test", "")):
		"kills":
			return Profile.life_kill_total() >= need
		"round":
			return Profile.best_round >= need
		"act":
			return Profile.act_level >= need
		"research":
			return Profile.research_total() >= need
		"gold":
			return Profile.life_gold >= float(need)
		"boss":
			return int(Profile.life_kills.get("hex", 0)) >= need
		"kind":
			return int(Profile.life_kills.get(str(spec.get("kind", "")), 0)) >= need
		"roster":
			for kind in ["circle", "triangle", "square", "rect", "diamond", "chevron", "cross", "mine", "hex"]:
				if int(Profile.life_kills.get(kind, 0)) <= 0:
					return false
			return true
		"damage":
			return float(Profile.life_damage.get(str(spec.get("weapon", "")), 0.0)) >= float(need)
		"every_weapon":
			for weapon in ["rail", "missile", "laser", "tesla", "drone", "pulse"]:
				var dealt := float(Profile.life_damage.get(weapon, 0.0))
				if weapon == "pulse":
					dealt += float(Profile.life_damage.get("flame", 0.0))
				if dealt < float(need):
					return false
			return true
		"rail_only":
			return Profile.rail_only_round >= need
		"full_fit":
			return Profile.fitted_all
		"low_hull":
			return Profile.scraped
	return false
