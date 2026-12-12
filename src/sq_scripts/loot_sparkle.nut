// Loot Sparkle (ae_ls.kpf)
// Makes uncollected loot emit a 3D magical sparkle loop that drops off with distance,
// is audible only to the player, and halts immediately when collected.

if ("g_LootSparkleOverlay" in getroottable() && g_LootSparkleOverlay != null) {
	try {
		g_LootSparkleOverlay.HaltAll();
	} catch (e) {
	}
	try {
		DarkOverlay.RemoveHandler(g_LootSparkleOverlay);
	} catch (e) {
	}
	g_LootSparkleOverlay = null;
}

g_LootSparkleState <- {
	initialized = false,
	lastPlayer = 0,
	lastSimTime = -1,
	lastScanTime = -1,
	lastUpdateTime = -1,
	lootIds = [],
	playing = {}
};

class LootSparkleOverlay extends IDarkOverlayHandler {
	static SAMPLE_NAME = "ae_lootsp";
	static SOUND_LOOP = 1; // eSoundSpecial.kSoundLoop
	static SCAN_INTERVAL_MS = 2500;
	static UPDATE_INTERVAL_MS = 200;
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
		local cur = lootObj;
		local visited = {};
		visited[cur] <- true;
		local contained = false;

		for (local hop = 0; hop < 4; hop++) {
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
			contained = true;
			visited[holder] <- true;
			cur = holder;
		}

		if (!contained) {
			if (Property.Possessed(lootObj, "HasRefs") && !Property.Get(lootObj, "HasRefs")) {
				return 0;
			}
			return lootObj;
		}

		if (!includeContained || cur <= 0 || !Object.Exists(cur)) {
			return 0;
		}
		if (Property.Possessed(cur, "HasRefs") && !Property.Get(cur, "HasRefs")) {
			return 0;
		}
		return cur;
	}

	function ScanMissionLoot() {
		local ids = [];
		local seen = {};
		foreach (obj in Object.GetDescendants("Object")) {
			if (obj <= 0 || (obj in seen)) {
				continue;
			}
			seen[obj] <- true;
			if (IsLootObject(obj)) {
				ids.append(obj);
			}
		}
		foreach (obj in Object.GetDescendants("Physical")) {
			if (obj <= 0 || (obj in seen)) {
				continue;
			}
			seen[obj] <- true;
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
		local st = g_LootSparkleState;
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

			local st = g_LootSparkleState;
			local simTime = Engine.SimTime();
			local reloaded = (!st.initialized || player != st.lastPlayer || simTime < st.lastSimTime || (st.lastSimTime >= 0 && simTime - st.lastSimTime > 5000));

			if (reloaded) {
				HaltAll();
				st.initialized = true;
				st.lastPlayer = player;
				st.lastSimTime = simTime;
				st.lastScanTime = simTime;
				st.lastUpdateTime = -1000;
				st.lootIds = ScanMissionLoot();
				HaltStaleLoops(st.lootIds, player);
				return;
			}

			if (simTime <= 0 || simTime == st.lastSimTime) {
				return;
			}
			st.lastSimTime = simTime;

			local enabled = GetConfigInt("ls_enabled", 1) != 0;
			if (!enabled) {
				if (st.playing.len() > 0) {
					HaltAll();
				}
				return;
			}

			local includeContained = GetConfigInt("ls_include_contained", 1) != 0;

			// Immediate collection cutoff on every active sim frame.
			local toStop = [];
			foreach (emitter, trackedLoot in st.playing) {
				if (emitter <= 0 || !Object.Exists(emitter)) {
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
					toStop.append(emitter);
				}
			}
			foreach (emitter in toStop) {
				HaltEmitter(emitter);
				if (emitter in st.playing) {
					delete st.playing[emitter];
				}
			}

			if (st.lastScanTime < 0 || simTime - st.lastScanTime >= SCAN_INTERVAL_MS) {
				st.lastScanTime = simTime;
				st.lootIds = ScanMissionLoot();
			}

			if (st.lastUpdateTime < 0 || simTime - st.lastUpdateTime >= UPDATE_INTERVAL_MS) {
				st.lastUpdateTime = simTime;

				local range = ClampFloat(GetConfigFloat("ls_range", 55.0), 15.0, 90.0);
				local maxVoices = ClampInt(GetConfigInt("ls_max_voices", 4), 1, 8);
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
				foreach (lootId in st.lootIds) {
					if (!IsLootObject(lootId)) {
						continue;
					}
					local emitter = ResolveEmitter(lootId, player, includeContained);
					if (emitter <= 0) {
						continue;
					}
					if (!(emitter in emitterLoot)) {
						emitterLoot[emitter] <- [];
					}
					emitterLoot[emitter].append(lootId);
				}

				local candidates = [];
				foreach (emitter, _ in emitterLoot) {
					local dist = 0.0;
					try {
						local ePos = Object.Position(emitter);
						local dx = ePos.x - pPos.x;
						local dy = ePos.y - pPos.y;
						local dz = ePos.z - pPos.z;
						dist = sqrt(dx * dx + dy * dy + dz * dz);
					} catch (e) {
						continue;
					}
					local maxDist = (emitter in st.playing) ? (range + HYSTERESIS_FT) : range;
					if (dist <= maxDist) {
						candidates.append({ emitter = emitter, dist = dist });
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
			print("[LootSparkle] Error in DrawHUD: " + e);
		}
	}
}

g_LootSparkleOverlay <- LootSparkleOverlay();
DarkOverlay.AddHandler(g_LootSparkleOverlay);
print("[LootSparkle] Loot Sparkle v1.0.0-beta.1 registered.");
