// Loot Shimmer (ae_ls.kpf)
// Makes uncollected loot emit a 3D magical shimmer loop that drops off with distance,
// is audible only to the player, and halts immediately when collected.

if ("g_LootShimmerOverlay" in getroottable() && g_LootShimmerOverlay != null) {
	try {
		g_LootShimmerOverlay.HaltAll();
	} catch (e) {
	}
	try {
		DarkOverlay.RemoveHandler(g_LootShimmerOverlay);
	} catch (e) {
	}
	g_LootShimmerOverlay = null;
}

g_LootShimmerState <- {
	initialized = false,
	lastPlayer = 0,
	lastSimTime = -1,
	lastConfigTime = -1,
	lastExpertCheckTime = -1,
	lastUpdateTime = -1,
	expertReached = false,
	cfgEnabled = true,
	cfgMuteUntilExpert = false,
	cfgIncludeContained = true,
	cfgRange = 55.0,
	cfgMaxVoices = 4,
	lootIds = [],
	playing = {},
	expertTarget = null
};

class LootShimmerOverlay extends IDarkOverlayHandler {
	static SAMPLE_NAME = "ae_lootsp";
	static SOUND_LOOP = 1; // eSoundSpecial.kSoundLoop
	static CONFIG_CHECK_INTERVAL_MS = 250;
	static EXPERT_CHECK_INTERVAL_MS = 500;
	static UPDATE_INTERVAL_MS = 350;
	static HYSTERESIS_FT = 5.0;

	function ClampInt(val, minVal, maxVal) {
		if (val < minVal) {
			return minVal;
		}
		if (val > maxVal) {
			return maxVal;
		}
		return val;
	}

	function ClampFloat(val, minVal, maxVal) {
		if (val < minVal) {
			return minVal;
		}
		if (val > maxVal) {
			return maxVal;
		}
		return val;
	}

	function GetConfigInt(name, defaultVal) {
		try {
			if (Engine.ConfigIsDefined(name)) {
				local v = int_ref();
				if (Engine.ConfigGetInt(name, v)) {
					return v.tointeger();
				}
			}
		} catch (e) {
		}
		return defaultVal;
	}

	function GetConfigFloat(name, defaultVal) {
		try {
			if (Engine.ConfigIsDefined(name)) {
				local v = float_ref();
				if (Engine.ConfigGetFloat(name, v)) {
					return v.tofloat();
				}
			}
		} catch (e) {
		}
		return defaultVal;
	}

	function GetQuestInt(name) {
		try {
			if (Quest.Exists(name)) {
				return Quest.Get(name).tointeger();
			}
		} catch (e) {
		}
		return 0;
	}

	function GetQuestIntDefault(name, defaultVal) {
		try {
			if (Quest.Exists(name)) {
				return Quest.Get(name).tointeger();
			}
		} catch (e) {
		}
		return defaultVal;
	}

	function GetCurrentFMName() {
		try {
			local fm = string();
			Version.GetCurrentFM(fm);
			return fm.tostring().tolower();
		} catch (e) {
		}
		return "";
	}

	function ResolveExpertLootTarget() {
		local hasTarget = false;
		local reqTotal = 0;
		local reqGold = 0;
		local reqGems = 0;
		local reqGoods = 0;
		local goalIndices = [];

		for (local i = 0; i < 32; i++) {
			local kLoot = "goal_loot_" + i;
			local kGold = "goal_gold_" + i;
			local kGems = "goal_gems_" + i;
			local kGoods = "goal_goods_" + i;
			if (!Quest.Exists(kLoot) && !Quest.Exists(kGold) && !Quest.Exists(kGems) && !Quest.Exists(kGoods)) {
				continue;
			}
			local minDiff = GetQuestIntDefault("goal_min_diff_" + i, 0);
			local maxDiff = GetQuestIntDefault("goal_max_diff_" + i, 2);
			if (2 < minDiff || 2 > maxDiff) {
				continue;
			}
			if (GetQuestInt("goal_reverse_" + i) != 0) {
				continue;
			}
			local vLoot = GetQuestInt(kLoot);
			local vGold = GetQuestInt(kGold);
			local vGems = GetQuestInt(kGems);
			local vGoods = GetQuestInt(kGoods);
			if (vLoot <= 0 && vGold <= 0 && vGems <= 0 && vGoods <= 0) {
				continue;
			}
			hasTarget = true;
			if (vLoot > reqTotal) {
				reqTotal = vLoot;
			}
			if (vGold > reqGold) {
				reqGold = vGold;
			}
			if (vGems > reqGems) {
				reqGems = vGems;
			}
			if (vGoods > reqGoods) {
				reqGoods = vGoods;
			}
			goalIndices.append(i);
		}

		if (!hasTarget) {
			local fm = GetCurrentFMName();
			if (fm == "" || fm == "tdp_1998") {
				local mis = 0;
				try {
					mis = DarkGame.GetCurrentMission();
				} catch (e) {
					mis = 0;
				}
				if (mis == 2) {
					hasTarget = true;
					reqTotal = 700;
					goalIndices = [4];
				} else if (mis == 3) {
					hasTarget = true;
					reqTotal = 1000;
					goalIndices = [6];
				} else if (mis == 4) {
					hasTarget = true;
					reqTotal = 2000;
					goalIndices = [3];
				} else if (mis == 5) {
					hasTarget = true;
					reqTotal = 2000;
					goalIndices = [6];
				} else if (mis == 6) {
					hasTarget = true;
					reqTotal = 1500;
					goalIndices = [2];
				} else if (mis == 7) {
					hasTarget = true;
					reqTotal = 2000;
					goalIndices = [5];
				} else if (mis == 9) {
					hasTarget = true;
					reqTotal = 2000;
					reqGems = 500;
					goalIndices = [2];
				} else if (mis == 10) {
					hasTarget = true;
					reqTotal = 2400;
					goalIndices = [4];
				}
			}
		}

		return {
			hasTarget = hasTarget,
			total = reqTotal,
			gold = reqGold,
			gems = reqGems,
			goods = reqGoods,
			goalIndices = goalIndices
		};
	}

	function IsExpertLootTargetReached(player, target) {
		if (target == null || !target.hasTarget) {
			return true;
		}

		if (GetQuestInt("difficulty") == 2 && target.goalIndices.len() > 0) {
			local allDone = true;
			foreach (idx in target.goalIndices) {
				if (GetQuestInt("goal_state_" + idx) != 1) {
					allDone = false;
					break;
				}
			}
			if (allDone) {
				return true;
			}
		}

		local invGold = 0;
		local invGems = 0;
		local invArt = 0;
		foreach (l in Link.GetAll("Contains", player, 0)) {
			local item = sLink(l).dest;
			if (item <= 0 || !Object.Exists(item) || !Property.Possessed(item, "Loot")) {
				continue;
			}
			invGold += GetLootFieldInt(item, "Gold");
			invGems += GetLootFieldInt(item, "Gems");
			invArt += GetLootFieldInt(item, "Art");
		}

		local playerTotal = GetQuestInt("TOTAL_LOOT") + invGold + invGems + invArt;
		local propGold = Property.Possessed(player, "Loot") ? GetLootFieldInt(player, "Gold") : 0;
		local propGems = Property.Possessed(player, "Loot") ? GetLootFieldInt(player, "Gems") : 0;
		local propArt = Property.Possessed(player, "Loot") ? GetLootFieldInt(player, "Art") : 0;
		local playerGold = (invGold > propGold) ? invGold : propGold;
		local playerGems = (invGems > propGems) ? invGems : propGems;
		local playerGoods = (invArt > propArt) ? invArt : propArt;

		return (
			playerTotal >= target.total &&
			playerGold >= target.gold &&
			playerGems >= target.gems &&
			playerGoods >= target.goods
		);
	}

	function GetLootFieldInt(obj, field) {
		try {
			local val = Property.Get(obj, "Loot", field);
			if (val != null) {
				return val.tointeger();
			}
		} catch (e) {
		}
		return 0;
	}

	function IsLootObject(obj) {
		if (obj <= 0 || !Object.Exists(obj) || !Property.Possessed(obj, "Loot")) {
			return false;
		}
		return (
			GetLootFieldInt(obj, "Gold") > 0 ||
			GetLootFieldInt(obj, "Gems") > 0 ||
			GetLootFieldInt(obj, "Art") > 0 ||
			GetLootFieldInt(obj, "Special") != 0
		);
	}

	function ResolveEmitter(lootObj, player, includeContained) {
		local firstHolder = 0;
		foreach (l in Link.GetAll("Contains", 0, lootObj)) {
			firstHolder = sLink(l).source;
			break;
		}
		if (firstHolder <= 0 || !Object.Exists(firstHolder)) {
			if (Property.Possessed(lootObj, "HasRefs") && !Property.Get(lootObj, "HasRefs")) {
				return 0;
			}
			return lootObj;
		}
		if (firstHolder == player || Object.InheritsFrom(firstHolder, "Marker")) {
			return 0;
		}
		if (!includeContained) {
			return 0;
		}

		local cur = firstHolder;
		local visited = {};
		visited[lootObj] <- true;
		visited[cur] <- true;

		for (local hop = 1; hop < 4; hop++) {
			local holder = 0;
			foreach (l in Link.GetAll("Contains", 0, cur)) {
				holder = sLink(l).source;
				break;
			}
			if (holder <= 0 || !Object.Exists(holder) || (holder in visited)) {
				break;
			}
			if (holder == player || Object.InheritsFrom(holder, "Marker")) {
				return 0;
			}
			visited[holder] <- true;
			cur = holder;
		}

		if (cur <= 0 || !Object.Exists(cur)) {
			return 0;
		}
		if (Property.Possessed(cur, "HasRefs") && !Property.Get(cur, "HasRefs")) {
			return 0;
		}
		return cur;
	}

	function ScanMissionLoot() {
		local ids = [];
		foreach (obj in Object.GetDescendants("Object")) {
			if (obj <= 0) {
				continue;
			}
			if (IsLootObject(obj)) {
				ids.append(obj);
			}
		}
		return ids;
	}

	function HaltEmitter(emitter) {
		try {
			Sound.Halt(emitter, SAMPLE_NAME, 0);
		} catch (e) {
		}
	}

	function HaltAll() {
		local st = g_LootShimmerState;
		local keys = [];
		foreach (emitter, _ in st.playing) {
			keys.append(emitter);
		}
		foreach (emitter in keys) {
			HaltEmitter(emitter);
		}
		st.playing = {};
	}

	function HaltStaleLoops(lootIds, player) {
		local halted = {};
		foreach (id in lootIds) {
			if (!(id in halted)) {
				halted[id] <- true;
				HaltEmitter(id);
			}
			local cur = id;
			local visited = {};
			visited[cur] <- true;
			for (local hop = 0; hop < 4; hop++) {
				local holder = 0;
				foreach (l in Link.GetAll("Contains", 0, cur)) {
					holder = sLink(l).source;
					break;
				}
				if (holder <= 0 || !Object.Exists(holder) || (holder in visited)) {
					break;
				}
				if (holder != player && !(holder in halted)) {
					halted[holder] <- true;
					HaltEmitter(holder);
				}
				visited[holder] <- true;
				cur = holder;
			}
		}
	}

	function DrawHUD() {
		try {
			local player = Object.Named("Player");
			if (!player || !Object.Exists(player)) {
				return;
			}

			local st = g_LootShimmerState;
			local simTime = Engine.SimTime();
			local reloaded = (!st.initialized || player != st.lastPlayer || simTime < st.lastSimTime || (st.lastSimTime >= 0 && simTime - st.lastSimTime > 5000));

			if (reloaded) {
				HaltAll();
				st.initialized = true;
				st.lastPlayer = player;
				st.lastSimTime = simTime;
				st.lastConfigTime = -1;
				st.lastExpertCheckTime = -1;
				st.lastUpdateTime = -1000;
				st.expertReached = false;
				st.lootIds = ScanMissionLoot();
				st.expertTarget = ResolveExpertLootTarget();
				HaltStaleLoops(st.lootIds, player);
				return;
			}

			if (simTime <= 0 || simTime == st.lastSimTime) {
				return;
			}
			st.lastSimTime = simTime;

			if (st.lastConfigTime < 0 || simTime - st.lastConfigTime >= CONFIG_CHECK_INTERVAL_MS) {
				st.lastConfigTime = simTime;
				st.cfgEnabled = GetConfigInt("ls_enabled", 1) != 0;
				st.cfgMuteUntilExpert = GetConfigInt("ls_mute_until_expert_loot", 0) != 0;
				st.cfgIncludeContained = GetConfigInt("ls_include_contained", 1) != 0;
				st.cfgRange = ClampFloat(GetConfigFloat("ls_range", 55.0), 15.0, 90.0);
				st.cfgMaxVoices = ClampInt(GetConfigInt("ls_max_voices", 4), 1, 8);
			}

			if (!st.cfgEnabled) {
				if (st.playing.len() > 0) {
					HaltAll();
				}
				return;
			}

			if (st.cfgMuteUntilExpert && !st.expertReached) {
				if (st.expertTarget == null) {
					st.expertTarget = ResolveExpertLootTarget();
				}
				if (st.lastExpertCheckTime < 0 || simTime - st.lastExpertCheckTime >= EXPERT_CHECK_INTERVAL_MS) {
					st.lastExpertCheckTime = simTime;
					st.expertReached = IsExpertLootTargetReached(player, st.expertTarget);
				}
				if (!st.expertReached) {
					if (st.playing.len() > 0) {
						HaltAll();
					}
					return;
				}
			}

			local includeContained = st.cfgIncludeContained;

			// Immediate collection cutoff on active sim frames when voices are playing.
			if (st.playing.len() > 0) {
				local toStop = null;
				foreach (emitter, trackedLoot in st.playing) {
					if (emitter <= 0 || !Object.Exists(emitter)) {
						if (toStop == null) toStop = [];
						toStop.append(emitter);
						continue;
					}
					local stillValid = false;
					foreach (lootId in trackedLoot) {
						if (IsLootObject(lootId) && ResolveEmitter(lootId, player, includeContained) == emitter) {
							stillValid = true;
							break;
						}
					}
					if (!stillValid) {
						if (toStop == null) toStop = [];
						toStop.append(emitter);
					}
				}
				if (toStop != null) {
					foreach (emitter in toStop) {
						HaltEmitter(emitter);
						if (emitter in st.playing) {
							delete st.playing[emitter];
						}
					}
				}
			}

			if (st.lastUpdateTime < 0 || simTime - st.lastUpdateTime >= UPDATE_INTERVAL_MS) {
				st.lastUpdateTime = simTime;

				local range = st.cfgRange;
				local maxVoices = st.cfgMaxVoices;
				local pPos = null;
				try {
					pPos = Object.Position(player);
				} catch (e) {
					pPos = null;
				}
				if (pPos == null) {
					return;
				}

				local emitterLoot = {};
				local remainingLoot = [];
				foreach (lootId in st.lootIds) {
					if (!IsLootObject(lootId)) {
						continue;
					}
					local emitter = ResolveEmitter(lootId, player, includeContained);
					if (emitter > 0) {
						remainingLoot.append(lootId);
						if (!(emitter in emitterLoot)) {
							emitterLoot[emitter] <- [];
						}
						emitterLoot[emitter].append(lootId);
					} else if (!includeContained && Link.AnyExist("Contains", 0, lootId) && !Link.AnyExist("Contains", player, lootId)) {
						remainingLoot.append(lootId);
					}
				}
				st.lootIds = remainingLoot;

				local rangeSq = range * range;
				local maxRange = range + HYSTERESIS_FT;
				local maxRangeSq = maxRange * maxRange;
				local candidates = [];
				foreach (emitter, _ in emitterLoot) {
					local distSq = 0.0;
					try {
						local ePos = Object.Position(emitter);
						local dx = ePos.x - pPos.x;
						local dy = ePos.y - pPos.y;
						local dz = ePos.z - pPos.z;
						distSq = dx * dx + dy * dy + dz * dz;
					} catch (e) {
						continue;
					}
					local limitSq = (emitter in st.playing) ? maxRangeSq : rangeSq;
					if (distSq <= limitSq) {
						candidates.append({ emitter = emitter, dist = sqrt(distSq) });
					}
				}

				candidates.sort(@(a, b) a.dist <=> b.dist);

				local desired = {};
				local limit = candidates.len() < maxVoices ? candidates.len() : maxVoices;
				for (local i = 0; i < limit; i++) {
					desired[candidates[i].emitter] <- true;
				}

				local haltList = [];
				foreach (emitter, _ in st.playing) {
					if (!(emitter in desired)) {
						haltList.append(emitter);
					} else {
						st.playing[emitter] = emitterLoot[emitter];
					}
				}
				foreach (emitter in haltList) {
					HaltEmitter(emitter);
					delete st.playing[emitter];
				}

				foreach (entry in candidates) {
					local emitter = entry.emitter;
					if (!(emitter in desired)) {
						break;
					}
					if (!(emitter in st.playing)) {
						local ok = false;
						try {
							ok = Sound.PlayAtObject(player, SAMPLE_NAME, emitter, SOUND_LOOP);
						} catch (e) {
							ok = false;
						}
						if (ok) {
							st.playing[emitter] <- emitterLoot[emitter];
						}
						break; // Stagger new starts to 1 per update tick.
					}
				}
			}
		} catch (e) {
			print("[LootShimmer] Error in DrawHUD: " + e);
		}
	}
}

g_LootShimmerOverlay <- LootShimmerOverlay();
DarkOverlay.AddHandler(g_LootShimmerOverlay);
print("[LootShimmer] Loot Shimmer v1.0.0-beta.1 registered.");
