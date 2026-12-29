-- NodeSight Sparkles: sparkles on the herb, ore, chest or other object in front
-- of you. NodeSight's sparkles without its minimap scan, for WoW Forever and Retail.
--
-- Files, in load order (they share functions through the addon table `ns`):
--   Locales\*.lua         node names in other languages (each loads only on its client)
--   Names.lua             chest names, and the skill each herb and ore needs
--   NodeSightSparkles.lua defaults, loading and events
--   Sparkles.lua          the sparkles on the object in front of you
--   SparkleWindow.lua     the sparkle window: on/off and the look for each kind, with a 3D preview
--   MinimapButton.lua     the minimap button
--   Settings.lua          the Options page
--
-- Sections: Defaults, Popups, Loading.

local ADDON_NAME, ns = ...

local ipairs, pairs = ipairs, pairs

---------------------------------------------------------------------------
-- Defaults
---------------------------------------------------------------------------

local defaults = {
    herbs = true, -- sparkles on herbs
    ore = true, -- sparkles on ore
    chests = true, -- sparkles on chests
    quests = false, -- sparkles on quest objects
    others = false, -- sparkles on other objects
    mailboxes = true, -- mailboxes are other objects too
    bobber = true, -- Beta: sparkles on your fishing bobber
    skinning = false, -- sparkles on corpses you can skin
    loot = false, -- sparkles on corpses that still have loot
    gameIcons = false, -- keep the game's interact icons while sparkles are on
    sparkleNames = false, -- the interact target's name over its sparkles
    -- Each kind's sparkles (Sparkles.lua's KEYS): style (Sparkles.lua's STYLES),
    -- tint "aarrggbb" (white = none), area size, offset from the plate's bottom,
    -- and how many at once. Herbs' keys have no prefix. Style 27 is Sparkles.
    herbStyle = 27, sparkleColor = "ffffd84b", size = 100, height = -60, count = 7,
    oreStyle = 27, oreColor = "ffffd84b", oreSize = 100, oreHeight = -60, oreCount = 7,
    chestsStyle = 27, chestsColor = "ffffd84b", chestsSize = 100, chestsHeight = -60, chestsCount = 7,
    questsStyle = 27, questsColor = "ffffd84b", questsSize = 100, questsHeight = -60, questsCount = 7,
    othersStyle = 27, othersColor = "ffffd84b", othersSize = 100, othersHeight = -60, othersCount = 7,
    bobberStyle = 6, bobberColor = "ffffffff", bobberSize = 100, bobberHeight = 0, bobberCount = 9,
    skinningStyle = 27, skinningColor = "ffffd84b", skinningSize = 100, skinningHeight = -115, skinningCount = 7,
    lootStyle = 27, lootColor = "ffffd84b", lootSize = 100, lootHeight = -115, lootCount = 7,
    brightness = 100, -- sparkle alpha, in percent
    reachLook = false, -- dimmer out of reach, a flash in reach
    reachFlash = false, -- the flash alone
    combatHide = false, -- no sparkles in combat
    wallHide = false, -- sparkles fade while the game dims their plate as out of sight
    instanceHide = false, -- no sparkles in dungeons and raids
    sparkleSound = false, -- a sound when something near you starts sparkling (each kind can have its own)
    gatherDim = true, -- sparkles fade back while you gather the node
    grayTooHard = false, -- gray sparkles on herbs and ore above your skill
    skillColors = false, -- herb and ore sparkles in the color of your skill-up chance
    myProfessions = true, -- herb, ore and skinning sparkles only with Herbalism, Mining or Skinning
    cultivation = false, -- Cultivation's icon over a herb you can cultivate (Tauren)
    popups = true, -- the Enable Interact Key popup
    rareGlow = false, -- a gold glow around rare herbs and ore
    harvest = 5, -- how a gathered node finishes (Sparkles.lua's HARVESTS: Fade away)
    minimapButton = true, -- the minimap button (its place: minimapIcon, LibDBIcon's)
    townInteractOff = false, -- Interact Key off while resting in a town or inn
    stoneBackground = true, -- the settings window's stone texture under the logo's brown
}
ns.db = defaults -- NodeSightSparklesCharDB from login on
ns.defaults = defaults

---------------------------------------------------------------------------
-- Popups
---------------------------------------------------------------------------
-- A popup waits for the end of a fight, so none covers the screen in one. One of each
-- name waits (the newest). None with Popups off.
local waiting = {}
local fightEnd = CreateFrame("Frame")
fightEnd:SetScript("OnEvent", function()
    fightEnd:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local due = waiting
    waiting = {}
    if ns.db.popups == false then return end
    for _, show in pairs(due) do pcall(show) end
end)
function ns.AfterFight(name, show)
    if ns.db.popups == false then return end
    if not InCombatLockdown() then return show() end
    waiting[name] = show
    fightEnd:RegisterEvent("PLAYER_REGEN_ENABLED")
end
-- A popup's "Don't show this again": Popups off.
function ns.NoMorePopups() ns.db.popups = false end

-- Settings for this character only (the sparkle window's General tab): saved on the
-- character whichever settings are in use; they switch at the next reload.
function ns.OwnSettings() return type(NodeSightSparklesCharDB) ~= "table" or NodeSightSparklesCharDB.own ~= false end
function ns.SetOwnSettings(on)
    if type(NodeSightSparklesCharDB) == "table" then NodeSightSparklesCharDB.own = on end
end

---------------------------------------------------------------------------
-- Loading
---------------------------------------------------------------------------

-- Fills in the defaults and fixes saved values the settings can't produce.
-- Settings: this character's own (NodeSightSparklesCharDB, the default, started from the
-- shared ones) or the ones shared by every character that has its own turned off
-- (NodeSightSparklesDB). The CVars to put back are always shared, as the CVars are,
-- and so are the Sparkle Maker's sparkles.
local SHARED = { questObjects = true, saved = true, applied = true, leftOff = true, made = true, madeTop = true, makerWarned = true }
local settings -- the settings in use from login on

local lookForIcons -- a first install: Keep the game's icons still to be worked out
local function LoadSaved()
    local firstInstall = NodeSightSparklesDB == nil
    lookForIcons = firstInstall
    NodeSightSparklesDB = NodeSightSparklesDB or {}
    local shared = NodeSightSparklesDB
    if type(NodeSightSparklesCharDB) ~= "table" then
        NodeSightSparklesCharDB = { own = true }
        for key, value in pairs(shared) do
            if not SHARED[key] then NodeSightSparklesCharDB[key] = type(value) == "table" and CopyTable(value) or value end
        end
    end
    local db = shared
    if NodeSightSparklesCharDB.own ~= false then
        db = setmetatable(NodeSightSparklesCharDB, {
            __index = function(_, key) if SHARED[key] then return shared[key] end end,
            __newindex = function(t, key, value)
                if SHARED[key] then shared[key] = value else rawset(t, key, value) end
            end,
        })
    end
    settings = db
    -- Interact Key off in towns turned off once for every save, back to its default (townOff: done).
    if db.townOff == nil then
        db.townOff = true
        db.townInteractOff = false
    end
    -- Sparkles (style 27) is a new install's look; a save from before keeps the default it had
    -- (Twinkle, white, 9 at once) on a kind it has no style for yet.
    for _, kind in ipairs(ns.KINDS) do
        local keys = ns.SPARKLE_KEYS[kind]
        if defaults[keys.style] == 27 and db[keys.style] == nil then
            if firstInstall then
                db[keys.color2] = ns.SPARKLE_STYLES[27].start.color2
            else
                db[keys.style] = 1
                if db[keys.color] == nil then db[keys.color] = "ffffffff" end
                if db[keys.count] == nil then db[keys.count] = 9 end
            end
        end
    end
    for key, value in pairs(defaults) do
        if db[key] == nil then db[key] = value end
    end
    if type(db.styleLooks) ~= "table" then db.styleLooks = {} end -- each style's look, per kind (the sparkle window)
    if type(db.minimapIcon) ~= "table" then db.minimapIcon = {} end -- the minimap button's place
    for _, kind in ipairs(ns.KINDS) do
        local keys = ns.SPARKLE_KEYS[kind]
        db[keys.color] = tostring(db[keys.color]):match("^%x%x%x%x%x%x%x%x$")
            or (db[keys.style] == defaults[keys.style] and defaults[keys.color] or "ffffffff")
        local two = db[keys.color2]
        db[keys.color2] = two ~= nil and tostring(two):match("^%x%x%x%x%x%x%x%x$") or nil
        if not ns.StyleFits(db[keys.style], kind) then db[keys.style] = defaults[keys.style] end
        if db[keys.style2] ~= nil and not ns.StyleFits(db[keys.style2], kind) then db[keys.style2] = nil end
        -- The look in use belongs to its style.
        local looks = db.styleLooks
        if type(looks[kind]) ~= "table" then looks[kind] = {} end
        if looks[kind][db[keys.style]] == nil then
            looks[kind][db[keys.style]] = { size = db[keys.size], height = db[keys.height],
                count = db[keys.count], color = db[keys.color], color2 = db[keys.color2] }
        end
    end
    if not ns.HARVESTS[db.harvest] then db.harvest = defaults.harvest end
    -- CVars changed by the addon: original (saved) and set (applied) values.
    shared.saved = shared.saved or {}
    shared.applied = shared.applied or {}
end

-- Updated with the game open: says a restart is needed (its own dialog: the file with the
-- others may be the one missing). Not with Popups off in the settings in use.
local function NeedsRestart()
    local char, shared = NodeSightSparklesCharDB, NodeSightSparklesDB
    local saved = type(char) == "table" and char.own ~= false and char or shared
    if type(saved) == "table" and saved.popups == false then return end
    local notice = CreateFrame("Frame")
    notice:SetParent(UIParent)
    notice:SetFrameStrata("FULLSCREEN_DIALOG")
    notice:SetToplevel(true)
    notice:EnableMouse(true)
    notice:SetPoint("TOP", UIParent, "TOP", 0, -135)
    notice:SetWidth(420)
    local background = notice:CreateTexture(nil, "BACKGROUND", nil, -7)
    background:SetAtlas("UI-DialogBox-Background-Dark", true)
    background:SetPoint("TOPLEFT", 7, -7)
    background:SetPoint("BOTTOMRIGHT", -7, 7)
    local edge = notice:CreateTexture(nil, "BACKGROUND", nil, -4)
    edge:SetAtlas("UI-DiamondDialogBox-Border", true)
    edge:SetAllPoints()
    local text = notice:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("TOP", 0, -20)
    text:SetWidth(380)
    text:SetSpacing(3)
    text:SetText(NORMAL_FONT_COLOR:WrapTextInColorCode("NodeSight Sparkles needs a game restart") .. "\n\n"
        .. "NodeSight Sparkles was updated while the game was running, and the game only loads its new files "
        .. "when it starts. It stays off until you exit the game and start it again.")
    notice:SetHeight(text:GetStringHeight() + 73)
    local okay = CreateFrame("Button")
    okay:SetParent(notice)
    okay:SetSize(128, 21) -- the game's dialog button
    okay:SetNormalTexture("Interface\\Buttons\\UI-DialogBox-Button-Up")
    okay:GetNormalTexture():SetTexCoord(0, 1, 0, 0.71875)
    okay:SetPushedTexture("Interface\\Buttons\\UI-DialogBox-Button-Down")
    okay:GetPushedTexture():SetTexCoord(0, 1, 0, 0.71875)
    okay:SetHighlightTexture("Interface\\Buttons\\UI-DialogBox-Button-Highlight", "ADD")
    okay:GetHighlightTexture():SetTexCoord(0, 1, 0, 0.71875)
    okay:SetNormalFontObject(GameFontNormal)
    okay:SetHighlightFontObject(GameFontHighlight)
    okay:SetText(OKAY)
    okay:SetPoint("BOTTOM", 0, 16)
    okay:SetScript("OnClick", function() notice:Hide() end)
    notice:Hide()
    ns.AfterFight("restart", function() notice:Show() end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
events:RegisterEvent("SKILL_LINES_CHANGED")
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON_NAME then
            events:UnregisterEvent("ADDON_LOADED")
            -- After an update, a /reload only loads the files the old .toc listed:
            -- stay off until the game is restarted.
            if not (ns.TooHard and ns.Setup and ns.CanCultivate and ns.ShowSparkleWindow and ns.MinimapButton and ns.RegisterSettings) then
                events:UnregisterAllEvents()
                NeedsRestart()
                return
            end
            LoadSaved()
        end
    elseif event == "PLAYER_LOGIN" then
        -- Every addon has loaded by now. NodeSight has the same sparkles, so with it
        -- on this addon stays off, after putting back any CVars it changed before.
        if C_AddOns.IsAddOnLoaded("NodeSight") then
            events:UnregisterAllEvents()
            ns.db = { saved = NodeSightSparklesDB.saved, applied = NodeSightSparklesDB.applied }
            ns.Setup()
            ns.RegisterSettings(true)
            return
        end
        ns.db = settings
        ns.QuietInteractTip()
        ns.RegisterSettings()
        ns.MinimapButton()
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- A first install: whoever had the game's icons on objects keeps them, on this
        -- character and on the ones that start from the shared settings later.
        if lookForIcons then
            lookForIcons = false
            if ns.OwnGameIcons() then ns.db.gameIcons, NodeSightSparklesDB.gameIcons = true, true end
        end
        ns.Setup() -- after every loading screen
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        -- Free the plate's sparkle frame.
        if next(ns.sparkles) or next(ns.leaving) then ns.HideSparkles(C_NamePlate.GetNamePlateForUnit(arg1)) end
    elseif event == "SKILL_LINES_CHANGED" then
        -- Herbalism or Mining went up: read them again, and gray sparkles may not be any more.
        ns.skills.herbs, ns.skills.ore = nil, nil
        wipe(ns.hasProfession) -- (a profession learned or dropped: Only for my professions)
        ns.UpdateAll()
    elseif event == "PLAYER_REGEN_DISABLED" then
        if ns.db.combatHide then ns.UpdateAll() end
    else -- PLAYER_REGEN_ENABLED
        if ns.SetupPending() then ns.Setup() end
        if ns.db.combatHide then ns.UpdateAll() end
    end
end)
