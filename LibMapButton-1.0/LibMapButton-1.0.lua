-- LibMapButton-1.0: a button for your addon on the world map, which players
-- drag anywhere along the map's inner edge, as LibDBIcon's does around the minimap.
--
--   local MapButton = LibStub("LibMapButton-1.0")
--   MapButton:Register("MyAddon", dataObject, MyAddonDB.mapButton)
--
-- dataObject: a LibDataBroker-1.1 object, or a plain table with the same fields:
-- icon, iconCoords, iconR, iconG, iconB, OnClick(button, mouseButton),
-- OnTooltipShow(tooltip), OnEnter(button), OnLeave(button).
-- db: a table in your saved variables. The button's place is kept in it (side,
-- offset, fromEnd). As with LibDBIcon, hide and lock are read from it: Show and
-- Hide leave db.hide to you, Lock and Unlock set db.lock.
-- A LibDataBroker object's icon changes show at once; for a plain table call Refresh.
--
-- API: Register, IsRegistered, Show, Hide, Lock, Unlock, Refresh, GetButton,
-- GetButtonList.
--
-- Sections: Places, Look, Dragging, Buttons, The map, API.

local MAJOR, MINOR = "LibMapButton-1.0", 1
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local pairs, ipairs, type, tonumber = pairs, ipairs, type, tonumber
local issecret = issecretvalue or function() return false end

-- Kept through an upgrade to a newer copy of the library.
lib.entries = lib.entries or {}   -- name: { name, object, db, button }
lib.byButton = lib.byButton or {} -- button: its entry
lib.events = lib.events or CreateFrame("Frame")
local entries, byButton = lib.entries, lib.byButton

local SIZE = 32  -- Blizzard's map buttons' size
local INSET = 2  -- from the map's edge
local SIDES = { TOP = true, BOTTOM = true, LEFT = true, RIGHT = true }
local ANCHORS = { TOP = "ANCHOR_BOTTOM", BOTTOM = "ANCHOR_TOP", LEFT = "ANCHOR_RIGHT", RIGHT = "ANCHOR_LEFT" }

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------

-- The part of the map window the map is drawn in: the buttons sit inside its edge.
local function Container()
    local map = WorldMapFrame
    if not map then return nil end
    return map.GetCanvasContainer and map:GetCanvasContainer() or map.ScrollContainer
end

local function Number(value) return not issecret(value) and type(value) == "number" end
local function Across(side) return side == "TOP" or side == "BOTTOM" end

-- How far along a side a button can go (nil while the map has no size yet).
local function Room(container, side)
    local length
    if Across(side) then length = container:GetWidth() else length = container:GetHeight() end
    if Number(length) and length > 0 then return max(0, length - SIZE - 2 * INSET) end
end

-- db.offset is how far the button is from the side's top or left end, or from
-- its other end with db.fromEnd: a button keeps to its nearer corner when the
-- map is maximized or made smaller again.
local function Place(entry)
    local button, db, container = entry.button, entry.db, Container()
    if not (button and container) then return end
    local side = SIDES[db.side] and db.side or "RIGHT"
    local offset = max(0, tonumber(db.offset) or 0)
    local room = Room(container, side)
    if room then offset = min(offset, room) end
    local fromEnd, across = db.fromEnd == true, Across(side)
    local vertical = across and side or (fromEnd and "BOTTOM" or "TOP")
    local horizontal = across and (fromEnd and "RIGHT" or "LEFT") or side
    local dx = INSET + (across and offset or 0)
    local dy = INSET + (across and 0 or offset)
    local point = vertical .. horizontal
    button:ClearAllPoints()
    button:SetPoint(point, container, point, horizontal == "LEFT" and dx or -dx, vertical == "TOP" and -dy or dy)
end

local function PlaceAll()
    for _, entry in pairs(entries) do Place(entry) end
end

-- A new button goes down the right edge from the top, to the first spot no
-- shown button has (its own place isn't set yet). On Retail that edge starts with Blizzard's own buttons;
-- WoW Forever puts those elsewhere.
local function FirstFree(entry)
    local offset = 0
    local map = WorldMapFrame
    if map and not (WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT) then
        if map.WorldMapTrackingOptionsButton then offset = offset + SIZE end
        if map.WorldMapTrackingPinButton then offset = offset + SIZE end
    end
    local taken = {}
    for _, other in pairs(entries) do
        local db = other.db
        if db.side == "RIGHT" and db.fromEnd ~= true and not db.hide then
            taken[#taken + 1] = tonumber(db.offset) or 0
        end
    end
    local moved = true
    while moved do
        moved = false
        for _, used in ipairs(taken) do
            if abs(used - offset) < SIZE then
                offset, moved = offset + SIZE, true
                break
            end
        end
    end
    entry.db.side, entry.db.offset, entry.db.fromEnd = "RIGHT", offset, false
end

---------------------------------------------------------------------------
-- Look
---------------------------------------------------------------------------

local function Look(entry)
    local icon, object = entry.button.icon, entry.object
    icon:SetTexture(object.icon)
    local coords = object.iconCoords
    if type(coords) == "table" then
        icon:SetTexCoord(coords[1] or 0, coords[2] or 1, coords[3] or 0, coords[4] or 1)
    else
        icon:SetTexCoord(0, 1, 0, 1)
    end
    icon:SetVertexColor(object.iconR or 1, object.iconG or 1, object.iconB or 1)
end

-- A LibDataBroker object's attribute changed: its icon is drawn again.
local function Changed(_, _, key, _, object)
    if type(key) ~= "string" or key:sub(1, 4) ~= "icon" then return end
    for _, entry in pairs(entries) do
        if entry.object == object and entry.button then Look(entry) end
    end
end

local function Listen(object)
    local ldb = LibStub("LibDataBroker-1.1", true)
    local name = ldb and ldb.GetNameByDataObject and ldb:GetNameByDataObject(object)
    if name then ldb.RegisterCallback(lib, "LibDataBroker_AttributeChanged_" .. name, Changed) end
end

---------------------------------------------------------------------------
-- Dragging
---------------------------------------------------------------------------

local dragging -- the entry being dragged

-- The place nearest the mouse: the nearest side, as far along it as the mouse.
local function Follow(entry)
    local container, db = Container(), entry.db
    if not container then return end
    local left, bottom, width, height = container:GetRect()
    if not (Number(left) and Number(bottom) and Number(width) and Number(height)) then return end
    local scale = container:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x, y = x / scale - left, y / scale - bottom
    local toTop, toBottom, toLeft, toRight = height - y, y, x, width - x
    local nearest = min(toTop, toBottom, toLeft, toRight)
    local side, along
    if nearest == toTop then
        side, along = "TOP", x
    elseif nearest == toBottom then
        side, along = "BOTTOM", x
    elseif nearest == toLeft then
        side, along = "LEFT", height - y
    else
        side, along = "RIGHT", height - y
    end
    local room = Room(container, side) or 0
    local start = max(0, min(room, along - SIZE / 2 - INSET))
    db.side, db.fromEnd = side, start > room / 2
    db.offset = floor((db.fromEnd and room - start or start) + 0.5)
    Place(entry)
end

local function OnUpdate(self) Follow(byButton[self]) end

local function StopDragging(button)
    button:SetScript("OnUpdate", nil)
    button:UnlockHighlight()
    dragging = nil
end

---------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------
-- Built like Blizzard's map pin button (Blizzard_WorldMapTemplates.xml).

local function Pressed(button, down)
    button.icon:SetPoint("TOPLEFT", down and 8 or 7, down and -8 or -6)
    button.pressed:SetShown(down)
end

local function OnEnter(self)
    if dragging then return end
    local entry = byButton[self]
    local object = entry.object
    if object.OnTooltipShow then
        GameTooltip:SetOwner(self, ANCHORS[entry.db.side] or "ANCHOR_LEFT")
        object.OnTooltipShow(GameTooltip)
        GameTooltip:Show()
    elseif object.OnEnter then
        object.OnEnter(self)
    end
end

local function OnLeave(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    local object = byButton[self].object
    if object.OnLeave then object.OnLeave(self) end
end

local function OnClick(self, mouseButton)
    local object = byButton[self].object
    if object.OnClick then object.OnClick(self, mouseButton) end
end

local function OnDragStart(self)
    local entry = byButton[self]
    if entry.db.lock then return end
    dragging = entry
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    self:LockHighlight()
    self:SetScript("OnUpdate", OnUpdate)
end

local function OnDragStop(self)
    local entry = byButton[self]
    Pressed(self, false)
    if dragging ~= entry then return end
    StopDragging(self)
    Follow(entry)
end

-- The map closed while a button was being dragged.
local function OnHide(self)
    if dragging == byButton[self] then StopDragging(self) end
end

-- Set again on every button when a newer copy of the library loads.
local function Scripts(button)
    button:SetScript("OnEnter", OnEnter)
    button:SetScript("OnLeave", OnLeave)
    button:SetScript("OnClick", OnClick)
    button:SetScript("OnMouseDown", function(self) Pressed(self, true) end)
    button:SetScript("OnMouseUp", function(self) Pressed(self, false) end)
    button:SetScript("OnDragStart", OnDragStart)
    button:SetScript("OnDragStop", OnDragStop)
    button:SetScript("OnHide", OnHide)
end

-- Made with no parent, then SetParent: the gamepad UI hooks CreateFrame, and a
-- frame made inside an open window would rebuild that window's navigation.
local function NewButton(entry)
    local button = CreateFrame("Button", "LibMapButton10_" .. entry.name)
    button:SetParent(WorldMapFrame)
    button:SetFrameStrata("HIGH")
    button:SetSize(SIZE, SIZE)
    local back = button:CreateTexture(nil, "BACKGROUND")
    back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    back:SetSize(25, 25)
    back:SetPoint("TOPLEFT", 3, -4)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(20, 20)
    button.pressed = button:CreateTexture(nil, "OVERLAY")
    button.pressed:SetAllPoints(button.icon)
    button.pressed:SetColorTexture(0, 0, 0, 0.3)
    local border = button:CreateTexture(nil, "OVERLAY", nil, 1)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(54, 54)
    border:SetPoint("TOPLEFT")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
    button:RegisterForClicks("AnyUp")
    button:RegisterForDrag("LeftButton")
    Pressed(button, false)
    Scripts(button)
    return button
end

---------------------------------------------------------------------------
-- The map
---------------------------------------------------------------------------
-- Blizzard_WorldMap may load after the addons that register buttons.

local function Build(entry)
    if entry.button or not WorldMapFrame then return end
    entry.button = NewButton(entry)
    byButton[entry.button] = entry
    Look(entry)
    Place(entry)
    entry.button:SetShown(not entry.db.hide)
end

local function MapReady()
    if not WorldMapFrame or lib.mapHooked then return end
    lib.mapHooked = true
    -- The map changes size after these events: the buttons are kept inside it after.
    local function Later() C_Timer.After(0, PlaceAll) end
    EventRegistry:RegisterCallback("WorldMapMaximized", Later, lib)
    EventRegistry:RegisterCallback("WorldMapMinimized", Later, lib)
end

for button in pairs(byButton) do Scripts(button) end
lib.events:UnregisterAllEvents()
lib.events:RegisterEvent("ADDON_LOADED")
lib.events:SetScript("OnEvent", function(_, _, addon)
    if addon ~= "Blizzard_WorldMap" then return end
    MapReady()
    for _, entry in pairs(entries) do Build(entry) end
end)
MapReady()

---------------------------------------------------------------------------
-- API
---------------------------------------------------------------------------

function lib:Register(name, object, db)
    if type(name) ~= "string" or type(object) ~= "table" then
        error(MAJOR .. ": Register(name, dataObject, db): a name and a data object are needed", 2)
    end
    if entries[name] then error(MAJOR .. ": " .. name .. " is already registered", 2) end
    local entry = { name = name, object = object, db = type(db) == "table" and db or {} }
    entries[name] = entry
    if not SIDES[entry.db.side] then FirstFree(entry) end
    Listen(object)
    Build(entry)
end

function lib:IsRegistered(name) return entries[name] ~= nil end

function lib:Show(name)
    local entry = entries[name]
    if entry and entry.button then entry.button:Show() end
end

function lib:Hide(name)
    local entry = entries[name]
    if entry and entry.button then entry.button:Hide() end
end

function lib:Lock(name)
    local entry = entries[name]
    if entry then entry.db.lock = true end
end

function lib:Unlock(name)
    local entry = entries[name]
    if entry then entry.db.lock = nil end
end

-- The icon, place and db.hide read again; with a db, that table is used from now on.
function lib:Refresh(name, db)
    local entry = entries[name]
    if not entry then return end
    if type(db) == "table" then
        entry.db = db
        if not SIDES[db.side] then FirstFree(entry) end
    end
    if not entry.button then return end
    Look(entry)
    Place(entry)
    entry.button:SetShown(not entry.db.hide)
end

-- nil until Blizzard_WorldMap has loaded.
function lib:GetButton(name)
    local entry = entries[name]
    return entry and entry.button
end

function lib:GetButtonList()
    local list = {}
    for name in pairs(entries) do list[#list + 1] = name end
    table.sort(list)
    return list
end
