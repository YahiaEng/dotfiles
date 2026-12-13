-- Also applies in a direct Hyprland launch without UWSM.
local cursor = io.open(os.getenv("HOME") .. "/.local/state/theme/cursor.env", "r")
if cursor then
    for line in cursor:lines() do
        local key, value = line:match("^export ([A-Z_]+)=([%w-]+)$")
        if key and value then hl.env(key, value) end
    end
    cursor:close()
end
