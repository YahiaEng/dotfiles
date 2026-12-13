local motion = require("lib.tokens").get().motion

hl.config({ animations = { enabled = true } })

local function sorted_keys(entries)
    local keys = {}
    for key in pairs(entries) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    return keys
end

for _, name in ipairs(sorted_keys(motion.curves)) do
    hl.curve("motion-" .. name, motion.curves[name])
end

-- Register the desktop profile's overrides and inherit the
-- remaining leaves from their parents, including fade and fadeLayers.
local leaves = motion.hypr_leaves or {}
for _, key in ipairs(sorted_keys(leaves)) do
    local entry = leaves[key]
    local speed = (entry.speed_key or entry.curve or ""):gsub("-", "_")
    if motion.curves[entry.curve] and motion.speed[speed] then
        hl.animation({
            leaf = key:gsub("_(%l)", string.upper),
            enabled = entry.enabled ~= false,
            speed = motion.speed[speed],
            bezier = "motion-" .. entry.curve,
            style = entry.style,
        })
    end
end
