-- Loaded before every module in native/ (see native/README.md).
-- The modules all live in this one resource, and several use the same export names (Open, Close, SetData...).
-- NativeExports gives each module its own prefix: exports('SetOrder', fn) becomes exports.ez_bridge:MetersSetOrder.

local taken = {}

---@param prefix string the module's prefix, e.g. 'Meters'; one per module
---@return function register used by the module in place of `exports`
function NativeExports(prefix)
    if taken[prefix] then error(('native export prefix %q is already used'):format(prefix), 2) end
    taken[prefix] = true
    return function(name, fn) exports(prefix .. name, fn) end
end
