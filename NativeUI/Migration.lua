local _, ns = ...
ns.catalog = {
    {key="Minimap", title="Minimap", old="NativeSquareMinimap"},
    {key="UnitFrames", title="Unit Frames", old="NativeUnitFrames"},
    {key="DamageMeter", title="Damage Meter", old="NativeCleanDamageMeter"},
    {key="SwingTimer", title="Swing Timer", old="NativeSwingTimer"},
}

function ns.Upgrade(db)
    db = type(db) == "table" and db or {}
    db.global = db.global or {}
    db.modules = db.modules or {}
    if db.legacy then
        for _, module in ipairs(ns.catalog) do
            local data = db.legacy[module.old.."DB"]
            if type(data) == "table" and not db.modules[module.key] then
                db.modules[module.key] = data
            end
        end
        db.legacy = nil
    end
    db.schema = 1
    return db
end
