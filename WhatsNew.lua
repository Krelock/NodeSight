-- NodeSight's What's New dialog (the patch notes) and its notices.
--
-- Sections: After the fight, What's new (and the notice), Collecting news.

local ADDON_NAME, ns = ...

local ipairs = ipairs

---------------------------------------------------------------------------
-- After the fight
---------------------------------------------------------------------------
-- Popups wait for the end of a fight, so none covers the screen in one. One of each name
-- waits (the newest). None with Popups off.
local waiting = {}
-- The saved settings in use, also before they load (the restart notice); nil without any.
local function Saved()
    local db = ns.db
    if not db or db == ns.defaults then
        db = type(NodeSightCharDB) == "table" and NodeSightCharDB.own ~= false and NodeSightCharDB or NodeSightDB
    end
    return type(db) == "table" and db or nil
end
local function PopupsOff()
    local db = Saved()
    return db ~= nil and db.popups == false
end
-- A popup's "Don't show this again": Popups off.
function ns.NoMorePopups()
    local db = Saved()
    if db then db.popups = false end
end
local fightEnd = CreateFrame("Frame")
fightEnd:SetScript("OnEvent", function()
    fightEnd:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local due = waiting
    waiting = {}
    if PopupsOff() then return end
    for _, show in pairs(due) do pcall(show) end
end)
function ns.AfterFight(name, show)
    if PopupsOff() then return end
    if not InCombatLockdown() then return show() end
    waiting[name] = show
    fightEnd:RegisterEvent("PLAYER_REGEN_ENABLED")
end

---------------------------------------------------------------------------
-- What's new
---------------------------------------------------------------------------
-- Newest version first (older versions' notes can be added below it); one without a version uses the .toc's.
local ShowWhatsNew, ShowNotice
do
    local WHATS_NEW = {
        { version = "4.2.2",
            { "New", {
                { "Flash in reach.", "Off by default. Sparkles flash when you get close enough to gather, without dimming the ones too far away. Turn it on in Sparkle settings, under Look" },
            } },
            { "Changes", {
                { "Interact settings stay how you set them.", "Turn off Enable Interact Key or Interact Key Icons in Options, or in Plater, and NodeSight leaves it off and tells you sparkles need it. The popup has a button to turn it back on. Before, NodeSight turned them back on right away" },
            } },
            { "Fixes", {
                { "Controller: sparkles all around you.", "With the Gamepad UI on, things only sparkled in front of you and from a shorter distance. Now it's all around you and as far as with a mouse" },
                { "Controller: other players' kills.", "With the Gamepad UI on, corpses you didn't kill yourself often didn't sparkle when you could loot or skin them" },
                { "Controller: uneven brightness.", "With the Gamepad UI on, sparkles got dimmer on things you weren't facing" },
                { "Plater's icons.", "Plater's own interact icon still showed over herbs, ore and other objects with Keep the game's icons off. NodeSight now hides it, like the game's own icon" },
                { "Thank you, Shadowz325.", "They found the controller problems and worked out the fixes. Flash in reach comes from them too" },
            } },
        },
        { version = "4.2.1",
            { "New", {
                { "Classic Era, Burning Crusade Anniversary, Mists of Pandaria and Retail.", "NodeSight now runs there too, with a download for each and that game's own herbs, ore and known spawns. On Retail the known spawns go up to Pandaria" },
            } },
        },
        { version = "4.2.0",
            { "New", {
                { "Tracking reminder.", "On by default. An icon shows on your screen while you have no tracking on. Click it to turn Find Herbs, Find Minerals or Find Treasure on. Turn it off in General" },
                { "Pause in capitals.", "On by default. The Herb/Ore Switch no longer switches while you're in a capital city. In Herb/Ore Switch, under Pauses" },
            } },
            { "Changes", {
                { "OpenMap zones: All in view.", "OpenMap's map now shows herbs and ore in every zone on screen by default. If yours was on My zone it moves over once. Change it on Collecting's General page" },
                { "OpenMap zones: My zone.", "It now also shows herbs and ore in the zone you're looking at. In a cave it shows the zone the cave is in, and in a capital city the zones around it" },
                { "Less lag on OpenMap.", "The symbols are much lighter now, so zooming and moving the map is smoother with a lot of them showing. If they look wrong after updating, restart the game" },
                { "Less CPU.", "The minimap symbols now do almost nothing in zones where you have no herbs or ore to show" },
                { "Collecting on and off.", "Turning Collecting off and on again brings back the sources you had picked" },
            } },
            { "Fixes", {
                { "Empty OpenMap map.", "With My zone, no herbs or ore showed while you stood in a city or looked at another zone" },
                { "Dragging OpenMap's map.", "You can now drag the map with your mouse on a symbol" },
                { "Controller: popup at login.", "With the Gamepad UI on, a popup said something keeps turning off a setting sparkles need" },
                { "Controller: corpse sparkles.", "Sparkles on corpses you can loot or skin didn't show with the Gamepad UI on" },
            } },
        },
        { version = "4.1.2",
            { "Changes", {
                { "Show names for each kind.", "Each kind's page in the sparkle window now has its own Show names box, so names can show over herbs but not chests. The box on General sets it for every kind" },
            } },
            { "Fixes", {
                { "Herbs in the capitals.", "Every known spawn showed Peacebloom, Silverleaf and other herbs inside Orgrimmar, Stormwind, Ironforge and Thunder Bluff, where none grow. They no longer show on the map or minimap" },
            } },
        },
        { version = "4.1.1",
            { "New", {
                { "OpenMap symbols.", "Pick My look to get your own shape and skill colors on OpenMap's map, as on Blizzard's map. It can make OpenMap's map slower. On Collecting's General page" },
            } },
            { "Fixes", {
                { "Sparkles stopping while still turned on.", "The game settings sparkles need could get changed back, often after a flight path, an instance or swapping characters, and sparkles stopped until you turned them off and on. NodeSight now sets them again by itself" },
                { "Herb/Ore Switch with one profession.", "With only Find Herbs or only Find Minerals, the switch read the whole tracking list several times a second. It now reads it every few seconds" },
            } },
        },
        { version = "4.1.0",
            { "New", {
                { "Sparkles.", "A new style like the game's own loot sparkle: soft gold dots and sharp stars that rise. It's first on every sparkle page, and the default for new installs" },
                { "OpenMap support.", "With OpenMap's map, herbs and ore show as simple round icons in every zone on screen, and overlapping icons are hidden when zoomed out so the map stays smooth" },
                { "OpenMap zones.", "Shows herbs and ore only in the zone you're in, your zone and the zones touching it, or every zone on screen. On Collecting's General page" },
                { "Herbs shown and Ore shown.", "Collecting's herb and ore lists now have their own pages, so you don't have to go through Set up to change them" },
                { "Show names.", "The name of the herb, ore or object your Interact Key would use, over its sparkles. Above Keep the game's icons" },
            } },
            { "Changes", {
                { "Sharper sparkles.", "The glows, rings and stars used by many styles are redrawn at a higher resolution" },
                { "Lighter sparkle pages.", "The sparkle settings pages use far less CPU. The small style previews now update 20 times a second" },
                { "Set up with OpenMap.", "Collecting's Set up opens the world map beside it, so you see each change on the map as you make it" },
                { "Skill-ups at max skill.", "Skill-ups no longer hides every herb and ore once you hit your skill cap. The ones that would still be green or better keep showing" },
                { "Known spawns are more accurate.", "Thousands of spawns moved onto their exact spots, and more spawns added" },
                { "Crates.", "Food crates and other crates sparkle with Other objects on" },
                { "Gloom Weed.", "It sparkles as a quest object for Gordo's Task when you don't gather herbs" },
                { "World map button.", "It starts in the map's top right corner and can be dragged anywhere along the map's edge" },
            } },
            { "Fixes", {
                { "Interact Key off after a login.", "When the game turns the Interact Key off right after you log in, NodeSight turns it back on once instead of warning you every time" },
            } },
        },
        { version = "4.0.8",
            { "New", {
                { "In combat.", "A new pause on the Herb/Ore Switch page. Untick it and the switch keeps going in a fight. A nearby enemy you target still pauses it" },
                { "Unlock the arrow from the minimap button.", "Ctrl Right Click to drag the next node arrow without opening the settings, and again to lock it" },
                { "Hide behind walls (Beta).", "Sparkles fade out while the game dims the node's nameplate for being out of sight, like behind a wall. In Sparkle settings, under When to hide" },
                { "Skill colored ring.", "The node in the next node arrow gets a ring in its skill-up color, like on the map. On the Compass and arrow page" },
            } },
            { "Fixes", {
                { "Mailboxes (quick fix).", "A Mailboxes checkbox on the Other objects page, on by default. Untick it to stop mailboxes sparkling. Other objects will get a better fix later" },
            } },
        },
        { version = "4.0.7",
            { "New", {
                { "Christmas sparkles.", "Five styles: Snowflakes, Snow flurry, Frost wisp, Chasing lights and Holiday twinkle. They're the tiles with a red border at the bottom of every sparkle's page, and in the Sparkle Maker" },
                { "Sparkle sound for each sparkle.", "Every sparkle's page has its own Sparkle sound, so you can turn it off for corpses and keep it for ore. The one in Sparkle settings changes them all" },
            } },
            { "Changes", {
                { "Mailboxes.", "They sparkle now with Other objects on" },
            } },
            { "Fixes", {
                { "Mithril and other nodes in other languages.", "22 herb and ore names were missing, like one of Mithril's in German, so those nodes weren't remembered on your map" },
            } },
        },
        { version = "4.0.6",
            { "New", {
                { "Far away sparkles (Beta).", "Off by default. A column of sparkles in the world where the next node arrow would point, so you see the next herb or ore from far away. It takes over your map pin and quest tracking while on. Turn it on under Compass and arrow" },
                { "Skill colors.", "Off by default. Herb and ore sparkles in the color of your skill-up chance: orange, yellow, green or gray, and red when your skill is too low. Turn it on in the sparkle window's General tab" },
            } },
            { "Changes", {
                { "Keep the game's icons.", "On a new install it's ticked for you if you already had the game's icons on objects (Enable Interact Key on, with Interact Key Icons on Show All)" },
            } },
            { "Fixes", {
                { "Corpse sparkles and enemy nameplates.", "Skinning and lootable corpse sparkles only show with the game's enemy nameplates on (Options > Nameplates > Enemy Unit Nameplate). The sparkle window and a popup now tell you when they're off" },
                { "The game's icon with nameplate addons.", "With Keep the game's icons off, the game's icon no longer stays over a sparkling node when a nameplate addon has moved it off the nameplate" },
                { "Quest objects.", "Fixed a lot of instances of quest sparkles appearing on unintended objects" },
            } },
        },
        { version = "4.0.5",
            { "New", {
                { "OpenMap support.", "Herbs and Ore switches in OpenMap's map menu, under NodeSight, to show or hide each on your map. They work on Blizzard's map too" },
            } },
            { "Changes", {
                { "Overlapping symbols.", "Symbols that touch on the minimap and world map share one outline and are cut where they meet, so the node dots under them stay visible" },
                { "Minimap edge.", "Symbols fade out at the edge of the minimap instead of going over its border" },
                { "Smaller in caves.", "Minimap symbols are smaller while you're inside" },
                { "Lighter.", "Far less CPU on the minimap while you walk or stand still, and when you zoom the world map" },
                { "Smoother on OpenMap.", "Much less lag zooming and panning: only the herbs and ore in view are drawn, and with both shown the symbols use plain rings" },
            } },
            { "Fixes", {
                { "Bobber toys.", "With a bobber toy like the Oversized Bobber or a Crate of Bobbers, the bobber gets the bobber's sparkles, not Other objects'" },
            } },
        },
        { version = "4.0.4",
            { "New", {
                { "Glow around the node.", "Off by default. A soft glow around the node in the sparkles' first color, under any style. Turn it on for each kind in the sparkle window, under Count" },
                { "Pause while falling.", "On by default. The Herb/Ore Switch doesn't switch while you're jumping or falling. On Herb/Ore Switch, under Pauses" },
                { "Thank you page.", "A thanks to our supporter, with a Buy me a coffee link, at the bottom of the settings list" },
            } },
        },
        { version = "4.0.3.4",
            { "New", {
                { "Collecting (Beta), much bigger.", "Off by default. Every herb and ore spawn is built in and marked on your world map and minimap, with a map button to hide them, filters and a quick setup. Turn it on in General, on Collecting (Beta) or with Ctrl Left Click on the minimap button" },
                { "Compass bar and next node arrow.", "Off by default. Find the herbs and ore around you from the top of the screen. On Collecting (Beta) > Compass and arrow" },
                { "Where to farm.", "The best zones for skill-ups, on Collecting (Beta) > Where to farm" },
                { "GatherMate2 support.", "Off by default. Shows GatherMate2's herbs and ore with NodeSight's symbols. On Collecting (Beta) > General" },
                { "Sparkle Maker (Beta).", "Make your own sparkles from Blizzard's effects, in the sparkle window" },
                { "Caves: nearest only.", "On by default. In a cave the minimap shows only the 5 nearest spawns, so a mine's tunnels and levels don't pile up. On Collecting (Beta) > General" },
            } },
            { "Changes", {
                { "Cleaner settings.", "Each setting shows once, with live previews" },
                { "Interact Key off in towns.", "Off by default again, and turned off once for everyone, so the Interact Key works in towns as before. You can turn it on in Sparkle settings" },
                { "New Collecting look.", "If you tried Collecting before, its symbols move to the new look once. It stays on or off as you had it" },
                { "Herbs grouped too.", "Close spawns of one herb now show as one symbol with a count, like mines" },
                { "Own icons only.", "The symbols' Picture setting is gone: each herb and ore always shows its own icon" },
                { "Lighter.", "Collecting's minimap symbols and the compass use far less CPU and memory" },
                { "Out of the way near you.", "A minimap symbol fades out as you get within 20 yards of it, where you can see the node itself" },
            } },
            { "Fixes", {
                { "Interact Key pop-up at login.", "Blizzard's tip asking you to assign an Interact Key binding no longer shows every time you log in while sparkles are on. Sparkles don't need a key" },
            } },
        },
        { version = "3.2.3",
            { "Fixes", {
                { "Fighting with Angleur and other addons.", "NodeSight no longer sets interact settings back right away when another addon or Options changes them, so it stops fighting fishing addons like Angleur and the \"Something keeps turning off SoftTargetInteractRange\" popup is gone. It sets them again at the next loading screen, as before 3.2.1" },
                { "Interact range.", "A range of 15 or more set by another addon is now left as it is. Sparkles only show within 15 yards anyway" },
            } },
        },
        { version = "3.2.1",
            { "New", {
                { "Collecting (Beta).", "Off by default. NodeSight remembers each place you gather a herb or ore and marks it on your world map and minimap with the node's own icon. Pick the symbols' picture, shape, size, minimap opacity and skill colors on the new Collecting (Beta) page, where you turn it on with Remember where I gather and Forget all clears them. Thanks to Urfoks for Collecting" },
                { "Show when Cultivation is ready.", "Off by default. For Tauren: the Cultivation icon over a herb you can cultivate right now. Works without herb sparkles and without Herbalism. Tick it on Sparkle settings. Thanks to tester617" },
                { "Why sparkles aren't showing.", "The sparkle window now says when something keeps sparkles away: waiting for a fight to end, in a town, Hide in combat or Hide in instances, no Herbalism, Mining or Skinning with Only for my professions on, or a setting that keeps being turned off. When one of your settings is the reason, click the warning to go to it, and it flashes" },
            } },
            { "Changes", {
                { "Interact settings put back.", "If Options or another addon changes a setting sparkles need, NodeSight sets it back right away instead of at the next loading screen. If it keeps being changed, NodeSight leaves it and tells you" },
                { "Interact Key off in towns (Beta).", "Moved from the General page to Sparkle settings, next to the other sparkle settings" },
                { "Logo.", "The NodeSight logo now sits in the settings window's own bronze ring" },
                { "Checkboxes.", "Now right of their names, lined up with the sliders and dropdowns" },
                { "Performance improvements.", "" },
            } },
            { "Fixes", {
                { "No sparkles with Only for my professions.", "The game has a second skill line for Herbalism, Mining and Skinning, and NodeSight only checked the first, so it could think you didn't have the profession. It checks both now" },
            } },
        },
        { version = "3.1.0",
            { "New", {
                { "Settings window.", "All of NodeSight's settings are now in one window with the sparkles: General and Herb/Ore Switch at the top of the list, then each kind of sparkle and Sparkle settings. Left Click the minimap button to open it, or NodeSight settings in Options > AddOns. Drag it by any empty part to move it" },
                { "Lootable corpses.", "Off by default. Corpses that still have loot sparkle, so you don't walk past them. Tick Lootable corpses in the settings window's list" },
                { "Interact Key off in towns (Beta).", "Off by default. Turns the Interact Key off in towns and inns so it doesn't pick the NPCs there. Nothing sparkles in town then. Turn it on under Towns on the General page" },
                { "Stone background.", "Off by default. Blizzard's stone texture behind the settings window, warmed to NodeSight's brown. On the General page" },
                { "Examples in the preview.", "On Sparkle settings, ticking Rare nodes stand out, Dimmer out of reach or Gray when your skill is too low shows it on the preview for a few seconds" },
            } },
            { "Changes", {
                { "Keep the game's icons.", "Now under the preview on each kind's page, and the preview shows the game's icon over the node while it's on" },
                { "Skinning.", "No longer Beta" },
                { "The preview.", "Shows no sparkles while that kind is off" },
                { "Herb and ore tooltips.", "In your bags, \"Gathered with ...\" is on the Crafting Reagent line instead of under the vendor and auction prices" },
            } },
            { "Fixes", {
                { "Options error in combat.", "Opening a dropdown in Blizzard's Options during a fight could be blocked with an error naming NodeSight. NodeSight's settings are no longer in Options, so this can't happen" },
            } },
        },
        { version = "3.0.2",
            { "Changes", {
                { "Minimap button tooltip.", "Spaced into groups, and Shift Right Click now says Herb/Ore Switch" },
                { "Shift Left Click on the minimap button.", "Says in chat where NodeSight's settings are (Options > AddOns > NodeSight) instead of opening them. With the gamepad UI on, Left Click says where the sparkle settings are" },
                { "Hiding the minimap button.", "Ctrl Shift Left Click no longer hides it; untick Minimap button in NodeSight's settings or the sparkle window's General tab" },
                { "Herb/Ore Switch page.", "The Switch page in Options is now called Herb/Ore Switch" },
            } },
            { "Fixes", {
                { "Edit Mode error.", "After opening NodeSight's settings from the minimap button, opening Edit Mode could fill your error log (\"tainted by NodeSight\") until a reload. The button no longer opens Options" },
            } },
        },
        { version = "3.0.1",
            { "New", {
                { "Settings for this character only and Minimap button.", "In the sparkle window's General tab, at the top right" },
                { "Hide the minimap button.", "With Ctrl Shift Left Click on it. Minimap button turns it back on" },
            } },
            { "Changes", {
                { "Settings for this character only.", "Now offers a reload when you change it, so the switch happens right away" },
                { "Sparkles page.", "Opening it in Options no longer opens the sparkle window; its Sparkle window button does" },
            } },
        },
        { version = "3.0.0",
            { "New", {
                { "Minimap button.", "On by default. Left Click opens the sparkle settings, Shift Left Click NodeSight's settings, Right Click turns all sparkles on or off, Shift Right Click turns switching on or off. Turn it off with Minimap button on NodeSight's settings page" },
                { "Skill on herb and ore items.", "Herbs and ore in your bags show the skill they're gathered with, like \"Gathered with Mining (65)\", in the same colors as the node's tooltip. It goes with Required skill in tooltips" },
                { "NodeSight's logo.", "In the addon list" },
            } },
            { "Changes", {
                { "Minimap features removed.", "Blizzard's latest update patched out every way for addons to read the nodes on the minimap. Scanning, the symbols, far sparkles, the arrow, the sounds, the minimap tooltip's skill line, Switch's Pause near a herb or ore, the Advanced page and the bug report are gone" },
                { "Sparkle settings.", "All on the Sparkles page and in the sparkle window, like NodeSight Sparkles. Only for my professions is on the window's General tab" },
                { "Size of the game's own dots.", "Removed. If you had changed it, the game's own size comes back" },
            } },
        },
    }
    -- No parent in CreateFrame (see NewSparkles in Sparkles.lua).
    local function NewFrame(kind, parent)
        local frame = CreateFrame(kind)
        frame:SetParent(parent)
        return frame
    end
    local function DialogButton(parent, text, onClick)
        local button = NewFrame("Button", parent)
        button:SetSize(128, 21) -- StaticPopupButtonTemplate's size
        button:SetNormalTexture("Interface\\Buttons\\UI-DialogBox-Button-Up")
        button:GetNormalTexture():SetTexCoord(0, 1, 0, 0.71875)
        button:SetPushedTexture("Interface\\Buttons\\UI-DialogBox-Button-Down")
        button:GetPushedTexture():SetTexCoord(0, 1, 0, 0.71875)
        button:SetHighlightTexture("Interface\\Buttons\\UI-DialogBox-Button-Highlight", "ADD")
        button:GetHighlightTexture():SetTexCoord(0, 1, 0, 0.71875)
        button:SetNormalFontObject(GameFontNormal)
        button:SetHighlightFontObject(GameFontHighlight)
        button:SetText(text)
        button:SetScript("OnClick", onClick)
        return button
    end
    local dialog = { page = 1 } -- the dialog's frames and current page
    local WIDTHS = { 480, 720, 960 } -- tried in turn until the notes fit on the screen
    -- Shows a version's notes, sizing the dialog to fit.
    function dialog.ShowPage()
        local notes = WHATS_NEW[dialog.page]
        local lines = { NORMAL_FONT_COLOR:WrapTextInColorCode(("NodeSight %s"):format(
            notes.version or C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version"))) }
        for _, section in ipairs(notes) do
            lines[#lines + 1] = "\n" .. NORMAL_FONT_COLOR:WrapTextInColorCode(section[1])
            for _, item in ipairs(section[2]) do
                if type(item) == "table" then item = NORMAL_FONT_COLOR:WrapTextInColorCode(item[1]) .. " " .. item[2] end
                lines[#lines + 1] = "- " .. item
            end
        end
        local frame, text = dialog.frame, dialog.text
        text:SetText(table.concat(lines, "\n"))
        for _, width in ipairs(WIDTHS) do
            frame:SetWidth(width)
            text:SetWidth(width - 40)
            if text:GetStringHeight() + 73 <= UIParent:GetHeight() - 145 then break end -- the dialog's top is 135 below the screen's
        end
        frame:SetHeight(text:GetStringHeight() + 73)
        dialog.older:SetEnabled(dialog.page < #WHATS_NEW)
        dialog.newer:SetEnabled(dialog.page > 1)
    end
    -- Page arrows: 1 = older, -1 = newer.
    function dialog.Turn(by)
        if not WHATS_NEW[dialog.page + by] then return end
        dialog.page = dialog.page + by
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        dialog.ShowPage()
    end
    function ShowWhatsNew()
        if not dialog.frame then
            local frame = NewFrame("Frame", UIParent)
            frame:SetFrameStrata("FULLSCREEN_DIALOG") -- (over the settings window, whose button opens it)
            frame:SetToplevel(true)
            frame:EnableMouse(true)
            frame:SetPoint("TOP", UIParent, "TOP", 0, -135)
            local background = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
            background:SetAtlas("UI-DialogBox-Background-Dark", true)
            background:SetPoint("TOPLEFT", 7, -7)
            background:SetPoint("BOTTOMRIGHT", -7, 7)
            local edge = frame:CreateTexture(nil, "BACKGROUND", nil, -4)
            edge:SetAtlas("UI-DiamondDialogBox-Border", true)
            edge:SetAllPoints()
            local text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            text:SetPoint("TOP", 0, -20)
            text:SetJustifyH("LEFT")
            text:SetSpacing(3)
            text:SetIndentedWordWrap(true) -- indent wrapped lines
            -- Blizzard's page arrows, top right: right = older, left = newer.
            local function ArrowButton(way, by)
                local button = NewFrame("Button", frame)
                button:SetSize(32, 32)
                button:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. way .. "Page-Up")
                button:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. way .. "Page-Down")
                button:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. way .. "Page-Disabled")
                button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
                button:SetScript("OnClick", function() dialog.Turn(by) end)
                return button
            end
            dialog.frame, dialog.text = frame, text
            dialog.older = ArrowButton("Next", 1)
            dialog.older:SetPoint("TOPRIGHT", -14, -10)
            dialog.newer = ArrowButton("Prev", -1)
            dialog.newer:SetPoint("RIGHT", dialog.older, "LEFT", 0, 0)
            DialogButton(frame, OKAY, function() frame:Hide() end):SetPoint("BOTTOM", 0, 16)
        end
        dialog.page = 1 -- open on the newest
        dialog.ShowPage()
        dialog.frame:Show()
    end

    -- Notice: one message in the same look, with an OK button.
    local notice
    local function Show(title, body, once, action)
        if not notice then
            notice = NewFrame("Frame", UIParent)
            notice:SetFrameStrata("FULLSCREEN_DIALOG")
            notice:SetToplevel(true)
            notice:EnableMouse(true)
            notice:SetPoint("TOP", UIParent, "TOP", 0, -135)
            notice:SetWidth(WIDTHS[1])
            local background = notice:CreateTexture(nil, "BACKGROUND", nil, -7)
            background:SetAtlas("UI-DialogBox-Background-Dark", true)
            background:SetPoint("TOPLEFT", 7, -7)
            background:SetPoint("BOTTOMRIGHT", -7, 7)
            local edge = notice:CreateTexture(nil, "BACKGROUND", nil, -4)
            edge:SetAtlas("UI-DiamondDialogBox-Border", true)
            edge:SetAllPoints()
            notice.text = notice:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            notice.text:SetPoint("TOP", 0, -20)
            notice.text:SetWidth(WIDTHS[1] - 40)
            notice.text:SetJustifyH("LEFT")
            notice.text:SetSpacing(3)
            notice.okay = DialogButton(notice, OKAY, function() notice:Hide() end)
            notice.never = DialogButton(notice, CONFIRM_POPUP_DONT_SHOW_AGAIN, function()
                ns.NoMorePopups()
                notice:Hide()
            end)
            notice.never:SetWidth(math.max(128, notice.never:GetTextWidth() + 24))
            notice.never:SetPoint("BOTTOMLEFT", notice, "BOTTOM", 6, 16)
            notice.action = DialogButton(notice, "", nil)
            notice.action:SetPoint("BOTTOMRIGHT", notice, "BOTTOM", -6, 16)
        end
        -- A message shown only once has no use for "Don't show this again"; one with its own
        -- button (only those) has it left of Okay.
        notice.okay:ClearAllPoints()
        if action then
            notice.okay:SetPoint("BOTTOMLEFT", notice, "BOTTOM", 6, 16)
        elseif once then
            notice.okay:SetPoint("BOTTOM", 0, 16)
        else
            notice.okay:SetPoint("BOTTOMRIGHT", notice, "BOTTOM", -6, 16)
        end
        notice.never:SetShown(not once)
        notice.action:SetShown(action ~= nil)
        if action then
            notice.action:SetText(action[1])
            notice.action:SetScript("OnClick", function()
                notice:Hide()
                action[2]()
            end)
        end
        notice.text:SetText(NORMAL_FONT_COLOR:WrapTextInColorCode(title) .. "\n\n" .. body)
        notice:SetHeight(notice.text:GetStringHeight() + 73)
        notice:Show()
    end
    function ShowNotice(title, body, once, action)
        ns.AfterFight("notice", function() Show(title, body, once, action) end)
    end
end

ns.ShowWhatsNew, ns.ShowNotice = ShowWhatsNew, ShowNotice

---------------------------------------------------------------------------
-- Collecting news
---------------------------------------------------------------------------
-- Collecting is off until a player turns it on, and its marks aren't live: told once per account.
local COLLECT_NEWS = RED_FONT_COLOR:WrapTextInColorCode("NodeSight can't see live herbs and ore anymore: Blizzard's update "
    .. "blocked addons from reading the minimap.")
    .. "\n\nNew: Collecting (Beta) shows every spot a herb or ore can spawn on your world map and minimap. They're spawn "
    .. "points, so a node may already be picked."
local COLLECT_ON = "\n\n%s on NodeSight's General page or with Ctrl Left Click on the minimap button."
    .. "\n\nYour sparkles work as before. They need the game's %s and %s, so NodeSight turns both on. "
    .. "If you turn one off, it stays off and the sparkles stop."

local OPENMAP_NEWS = "NodeSight works with OpenMap: herbs and ore show on its map as simple icons. "
    .. "Set up opens the world map beside Collecting's setup, so you see each change."
function ns.ShowOpenMapNews()
    ShowNotice("NodeSight", OPENMAP_NEWS, true, { "Set up", function() ns.ShowOpenMapSetup() end })
end

function ns.ShowCollectNews()
    local function Text(how)
        return COLLECT_NEWS .. COLLECT_ON:format(how, ENABLE_INTERACT_TEXT, INTERACT_ICONS_OPTION)
    end
    if ns.OptionsOnly() then return ShowNotice("NodeSight", Text("Turn it on any time"), true) end
    ShowNotice("NodeSight", Text("Click Set up to try it, or turn it on any time"), true,
        { "Set up", function() ns.ShowCollectSetup() end })
end
