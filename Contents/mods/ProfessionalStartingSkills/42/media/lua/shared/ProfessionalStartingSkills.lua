-- Profession Skills (mod id: ProfessionalStartingSkills)
--
-- Raises the skill levels each profession starts with. The game applies a
-- profession's XP boosts as starting levels (summed with trait boosts and
-- clamped to 0..10), so changing the boosts on the profession definitions is
-- all that's needed. This file is in `shared`, so it runs on the server and on
-- every client, which keeps multiplayer consistent.
--
-- Values are target levels from the profession alone. A value lower than the
-- game's own is ignored: this mod only ever raises skills.
-- Fitness and Strength are deliberately left alone.

ProfessionalStartingSkills = ProfessionalStartingSkills or {}

ProfessionalStartingSkills.Levels = {
    ["base:burglar"]            = { Sneak = 8, Lightfoot = 6, Nimble = 5 },
    ["base:burgerflipper"]      = { Cooking = 4, SmallBlade = 2, Maintenance = 1 },
    ["base:carpenter"]          = { Woodwork = 8, Carving = 4, Maintenance = 3, Masonry = 2, SmallBlunt = 2 },
    ["base:chef"]               = { Cooking = 8, Butchering = 5, SmallBlade = 3, Maintenance = 2 },
    ["base:constructionworker"] = { Masonry = 6, Woodwork = 4, SmallBlunt = 3, Blunt = 2, Maintenance = 2 },
    ["base:doctor"]             = { Doctor = 9, SmallBlade = 2 },
    ["base:electrician"]        = { Electricity = 8 },
    ["base:engineer"]           = { Electricity = 5, Woodwork = 3, Masonry = 3, Mechanics = 2 },
    ["base:farmer"]             = { Farming = 8, Husbandry = 3 },
    ["base:fireofficer"]        = { Axe = 3, Doctor = 2 },
    ["base:fisherman"]          = { Fishing = 8, Butchering = 3, PlantScavenging = 2 },
    ["base:fitnessinstructor"]  = { Sprinting = 4 },
    ["base:lumberjack"]         = { Axe = 6, Maintenance = 2 },
    ["base:mechanics"]          = { Mechanics = 8, MetalWelding = 3 },
    ["base:metalworker"]        = { MetalWelding = 8 },
    ["base:nurse"]              = { Doctor = 6 },
    ["base:parkranger"]         = { PlantScavenging = 5, Trapping = 4, Carving = 3, Tracking = 3, Doctor = 2, FlintKnapping = 2 },
    ["base:policeofficer"]      = { Aiming = 5, Reloading = 3, Nimble = 2 },
    ["base:rancher"]            = { Husbandry = 8, Butchering = 5 },
    ["base:repairman"]          = { Maintenance = 6, Woodwork = 4, Masonry = 2, Electricity = 2 },
    ["base:securityguard"]      = { Sprinting = 2, Lightfoot = 2, SmallBlunt = 2 },
    ["base:smither"]            = { Blacksmith = 8, Maintenance = 2, SmallBlunt = 2 },
    ["base:tailor"]             = { Tailoring = 8 },
    ["base:veteran"]            = { Aiming = 6, Reloading = 5 },
}

local function log(msg)
    print("[ProfessionalStartingSkills] " .. msg)
end

-- "+8 Carpentry", matching the line format vanilla writes into the description.
local function boostLine(perk, level)
    local s = tostring(level)
    if level > 0 then s = "+" .. s end
    return s .. " " .. PerkFactory.getPerkName(perk)
end

local function currentBoosts(def)
    local out = {}
    for perk, level in pairs(transformIntoKahluaTable(def:getXpBoosts())) do
        out[perk] = level:intValue()
    end
    return out
end

-- Vanilla bakes the boost list into the profession description once, at boot.
-- Swap the old boost lines for the new ones so the creation screen is accurate.
local function rewriteDescription(def, oldBoosts, newBoosts)
    local stale = {}
    for perk, level in pairs(oldBoosts) do stale[boostLine(perk, level)] = true end
    for perk, level in pairs(newBoosts) do stale[boostLine(perk, level)] = true end

    local traitLabels = {}
    local traits = def:getGrantedTraits()
    for i = 1, traits:size() do
        local t = CharacterTraitDefinition.getCharacterTraitDefinition(traits:get(i - 1))
        if t then traitLabels[t:getLabel()] = true end
    end

    local kept, insertAt = {}, nil
    for line in string.gmatch(def:getDescription() or "", "[^\n]+") do
        if stale[line] then
            insertAt = insertAt or (#kept + 1)
        else
            if not insertAt and traitLabels[line] then insertAt = #kept + 1 end
            table.insert(kept, line)
        end
    end
    insertAt = insertAt or (#kept + 1)

    local newLines = {}
    for perk, level in pairs(newBoosts) do table.insert(newLines, boostLine(perk, level)) end
    table.sort(newLines, function(a, b)
        return a:gsub("^%S+ ", "") < b:gsub("^%S+ ", "")
    end)
    for i, line in ipairs(newLines) do table.insert(kept, insertAt + i - 1, line) end

    def:setDescription(table.concat(kept, "\n"))
end

-- The script-based profession API this relies on. If a future (or older) build changes
-- it, do nothing and say so once, rather than throwing errors at every boot.
local warnedUnsupported = false
local function apiAvailable()
    local ok = CharacterProfessionDefinition ~= nil
        and CharacterProfessionDefinition.getProfessions ~= nil
        and Perks ~= nil and Perks.FromString ~= nil
        and transformIntoKahluaTable ~= nil
    if not ok and not warnedUnsupported then
        warnedUnsupported = true
        log("this game version's profession API is not supported; starting skills are unchanged")
    end
    return ok
end

function ProfessionalStartingSkills.apply()
    if not apiAvailable() then return end
    local ok, err = pcall(ProfessionalStartingSkills.applyUnsafe)
    if not ok then
        log("could not apply starting skills: " .. tostring(err))
    end
end

function ProfessionalStartingSkills.applyUnsafe()
    local defs = CharacterProfessionDefinition.getProfessions()
    for i = 1, defs:size() do
        local def = defs:get(i - 1)
        local wanted = ProfessionalStartingSkills.Levels[tostring(def:getType())]
        if wanted then
            local old = currentBoosts(def)
            local changed = false
            for perkName, level in pairs(wanted) do
                local perk = Perks.FromString(perkName)
                if perk == nil or perk == Perks.MAX then
                    log("unknown skill '" .. perkName .. "', skipped")
                elseif level > (old[perk] or 0) then
                    def:addXPBoost(perk, level)
                    changed = true
                end
            end
            -- Only touch the description once vanilla has written it; if it
            -- hasn't yet, vanilla will write it from the new values itself.
            if changed and BaseGameCharacterDetails and BaseGameCharacterDetails.professionsDone then
                rewriteDescription(def, old, currentBoosts(def))
            end
        end
    end
end

-- Runs after vanilla's OnGameBoot handlers because mod Lua loads after vanilla.
Events.OnGameBoot.Add(ProfessionalStartingSkills.apply)

-- Co-op/split-screen creation calls DoProfessions directly; apply first there too.
if BaseGameCharacterDetails and BaseGameCharacterDetails.DoProfessions then
    local vanillaDoProfessions = BaseGameCharacterDetails.DoProfessions
    BaseGameCharacterDetails.DoProfessions = function(...)
        ProfessionalStartingSkills.apply()
        return vanillaDoProfessions(...)
    end
end
