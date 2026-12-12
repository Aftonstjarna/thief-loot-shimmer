if mcm_registry and mcm_registry.register then
    mcm_registry.register({
        id = "loot_shimmer",
        title = "Loot Shimmer",
        subtitle = "Positional shimmer audio cue for nearby uncollected loot",
        items = {
            { type = "header", label = "Settings (cam_user.cfg)" },
            {
                type = "bool",
                var = "ls_enabled",
                label = "Loot Shimmer Audio",
                default = 1,
                desc = "Play a player-only positional shimmer loop on nearby uncollected loot."
            },
            {
                type = "choice",
                var = "ls_range",
                label = "Audible Range",
                default_idx = 3,
                options = {
                    { "25", "25 ft", aliases = { "25.0" } },
                    { "40", "40 ft", aliases = { "40.0" } },
                    { "55", "55 ft (Default)", aliases = { "55.0" } },
                    { "70", "70 ft", aliases = { "70.0" } },
                    { "85", "85 ft", aliases = { "85.0" } }
                },
                desc = "Maximum distance in feet at which nearby uncollected loot starts shimmering."
            },
            {
                type = "choice",
                var = "ls_max_voices",
                label = "Max Simultaneous Sounds",
                default_idx = 3,
                options = {
                    { "1", "1" },
                    { "2", "2" },
                    { "4", "4 (Default)" },
                    { "6", "6" },
                    { "8", "8" }
                },
                desc = "Maximum number of closest loot sources playing at once (keeps engine sound slots free)."
            },
            {
                type = "bool",
                var = "ls_include_contained",
                label = "Include Chest & Belt Loot",
                default = 1,
                desc = "Emit shimmer audio from chests, footlockers, and NPCs holding uncollected loot."
            },
            {
                type = "bool",
                var = "ls_mute_until_expert_loot",
                label = "Mute Until Expert Loot Target",
                default = 0,
                desc = "Keep loot shimmer muted until the Expert loot target for the mission has been reached (applies on all difficulties; unmuted in missions without a loot target)."
            }
        }
    })
end
