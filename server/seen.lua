-- Things an account is shown only once, such as a walkthrough. Kept in this resource's KVP storage (the server's db folder).
--   exports.ez_bridge:SeenHas(source, "ez_hud:firststeps")  -> boolean, nil when the player has no license
--   exports.ez_bridge:SeenSet(source, "ez_hud:firststeps")

local function keyFor(source, name)
    local license = GetPlayerIdentifierByType(source, "license")
    return license and ("seen:%s:%s"):format(name, license)
end

exports("SeenHas", function(source, name)
    local key = keyFor(source, name)
    if not key then return nil end
    return GetResourceKvpInt(key) == 1
end)

exports("SeenSet", function(source, name)
    local key = keyFor(source, name)
    if key then SetResourceKvpInt(key, 1) end
end)
