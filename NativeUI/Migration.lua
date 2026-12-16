local _, ns = ...
ns.catalog = {
    {key="Minimap", title="Minimap", old="NativeSquareMinimap"},
    {key="DamageMeter", title="Damage Meter", old="NativeCleanDamageMeter"},
    {key="SwingTimer", title="Swing Timer", old="NativeSwingTimer"},
}

function ns.Upgrade(db)
    if type(db) ~= "table" then db = {} end
    if type(db.modules) ~= "table" then db.modules = {} end
    -- Import only missing preferences. Leave unrelated and retired data alone.
    if type(db.legacy) == "table" then
        for _, module in ipairs(ns.catalog) do
            local key = module.old.."DB"
            if type(db.legacy[key]) == "table" and db.modules[module.key] == nil then
                db.modules[module.key] = db.legacy[key]
                db.legacy[key] = nil
            end
        end
        if not next(db.legacy) then db.legacy = nil end
    end
    return db
end
