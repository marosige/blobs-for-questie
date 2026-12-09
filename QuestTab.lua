-- Blobs for Questie: QuestTab
-- A tab of our own beside the quest log (right of the world map), under the game's tabs. It lays the switches for
-- what the map shows (the map buttons' bigger brother; preferences stay in the settings window) over the quest
-- list, in parts set off by thin lines. The tab is not registered with the game's tab system: the
-- game's own tabs, and opening a quest, simply put our panel away.
local ADDON_NAME, ns = ...
local QQ = ns.QQ
local ipairs, type, pcall = ipairs, type, pcall
local GOLD = ns.GOLD
local ICONS = ns.ICONS
local questieIcon = ns.questieIcon
local safeScan = ns.safeScan
local solid = ns.solid
local widgets = ns.widgets

local W = 270   -- width of the column
local X = 10

local function redraw() if ns.heat then ns.heat._dsig = nil end end
local function clearCursor() if QQ.ClearCursor then QQ:ClearCursor() end end

local GAMEICON = "Interface\\Icons\\"
local ROWH = 22   -- a row with a switch
local DESCH = 34  -- a row with a line of small text under the name (the settings window's)
local PIC = 1.4   -- the color and grouping pictures: the map buttons' 20 pixels, this much larger
local DIM = 0.55  -- grey of a name that is off

local function value(v) if type(v) == "function" then return v() end return v end

-- what every control does on a click; a popup only where the name cannot say it all (spec.tip)
local function behave(b, spec)
    if spec.tip then
        b:SetScript("OnEnter", function()
            GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
            GameTooltip:AddLine(spec.label, 1, 1, 1)
            GameTooltip:AddLine(spec.tip, 0.8, 0.8, 0.8, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    b:SetScript("OnClick", function()
        spec.click()
        safeScan()
        QQ:RefreshGUI()
    end)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.06)
end

-- a picture: a texture path (or a function giving it), with an optional small badge in its corner
local function picture(parent, size, spec)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetSize(size, size)
    local list = { t }
    if spec.badge then
        local bd = parent:CreateTexture(nil, "OVERLAY", nil, 2)
        bd:SetSize(size * 0.6, size * 0.6)
        bd:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 3, -3)
        list[2] = bd
    end
    widgets[#widgets + 1] = function()
        local path = value(spec.tex)
        if path then ns.setPicture(t, path) end
        if list[2] then local b = value(spec.badge); if b then list[2]:SetTexture(b) end end
    end
    return t, list
end

-- on: in colour; off: grey and faded
local function light(list, on)
    for _, t in ipairs(list) do
        t:SetDesaturated(not on)
        t:SetAlpha(on and 1 or 0.45)
    end
end

-- A frame of four 1-pixel lines; returns a function that colours them, and the lines.
local function frameLines(f)
    local lines = {}
    for i, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetPoint(e[1]); t:SetPoint(e[2])
        if i <= 2 then t:SetHeight(1) else t:SetWidth(1) end
        lines[i] = t
    end
    return function(r, g, b, a) for _, t in ipairs(lines) do t:SetColorTexture(r, g, b, a or 1) end end, lines
end
local EDGE = { 0.29, 0.24, 0.17 }    -- the brown line round a group of choices
local INSIDE = { 0.05, 0.04, 0.03, 0.85 }
local PICKED = { 0.22, 0.17, 0.10, 1 }

-- A row: the picture, the name and a switch at the end. White name: on; grey: off.
-- spec: label, tex, badge, tip, on(), click()
local function row(parent, spec)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(W, ROWH)
    b:SetPoint("TOPLEFT", X, 0)
    local pic, pics = picture(b, 16, spec)
    pic:SetPoint("LEFT", 5, 0)
    local sw = ns.pill(b)
    sw:SetPoint("RIGHT", -6, 0)
    local text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("LEFT", pic, "RIGHT", 8, 0)
    text:SetPoint("RIGHT", sw, "LEFT", -6, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    text:SetText(spec.label)
    behave(b, spec)
    widgets[#widgets + 1] = function()
        local on = spec.on() and true or false
        sw.set(on)
        light(pics, on)
        if on then text:SetTextColor(1, 1, 1) else text:SetTextColor(DIM, DIM, DIM) end
    end
    return ROWH
end

-- One of a few choices side by side in one framed strip; the chosen one lit with a gold frame.
-- tall: the picture (spec.draw(box) gives its textures and keeps them painted) above the name, always in colour;
-- else a small picture before the name (spec.near: the pictures of what "nearby" is just now, and with
-- neither switch on it reads "Nowhere").
local function strip(parent, cells, tall)
    local h = tall and 44 or 26
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(W, h)
    f:SetPoint("TOPLEFT", X, 0)
    local back = solid(f, "BACKGROUND", INSIDE[1], INSIDE[2], INSIDE[3], INSIDE[4])
    back:SetAllPoints()
    frameLines(f)(EDGE[1], EDGE[2], EDGE[3])
    local cw = (W - 2) / #cells
    for i, spec in ipairs(cells) do
        local b = CreateFrame("Button", nil, f)
        b:SetSize(cw, h - 2)
        b:SetPoint("TOPLEFT", 1 + (i - 1) * cw, -1)
        local sel = solid(b, "BACKGROUND", PICKED[1], PICKED[2], PICKED[3], PICKED[4])
        sel:SetAllPoints()
        local gold, goldLines = frameLines(b)
        gold(GOLD[1], GOLD[2], GOLD[3], 0.9)
        if i < #cells then
            local div = solid(f, "BORDER", EDGE[1], EDGE[2], EDGE[3], 0.7)
            div:SetPoint("TOPLEFT", 1 + i * cw, -1); div:SetSize(1, h - 2)
        end
        local text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        text:SetText(spec.label)
        text:SetWordWrap(false)
        local pics
        if tall then
            local box = CreateFrame("Frame", nil, b)
            box:SetSize(24, 18)
            box:SetScale(PIC)
            box:SetPoint("TOP", 0, -3 / PIC)
            pics = spec.draw(box)
            text:SetPoint("BOTTOM", 0, 4)
        elseif spec.near then
            local who, mouse = b:CreateTexture(nil, "ARTWORK"), b:CreateTexture(nil, "ARTWORK")
            who:SetTexture(ICONS .. "player.png"); who:SetSize(14, 14)
            mouse:SetTexture(ICONS .. "cursor.png"); mouse:SetSize(14, 14)
            pics = { who, mouse }
            widgets[#widgets + 1] = function()
                local p, m = ns.DB.showNearPlayer, ns.DB.showNearMouse
                who:SetShown(p); mouse:SetShown(m)
                text:SetText((p or m) and spec.label or "Nowhere")
                text:ClearAllPoints()
                text:SetPoint("CENTER", (p and m) and 17 or (p or m) and 9 or 0, 0)
                mouse:ClearAllPoints()
                mouse:SetPoint("RIGHT", text, "LEFT", -5, 0)
                who:ClearAllPoints()
                if m then who:SetPoint("RIGHT", mouse, "LEFT", -2, 0) else who:SetPoint("RIGHT", text, "LEFT", -5, 0) end
            end
        else
            local pic
            pic, pics = picture(b, 14, spec)
            text:SetPoint("CENTER", 9, 0)
            pic:SetPoint("RIGHT", text, "LEFT", -5, 0)
        end
        behave(b, spec)
        widgets[#widgets + 1] = function()
            local on = spec.on() and true or false
            sel:SetShown(on)
            for _, t in ipairs(goldLines) do t:SetShown(on) end
            if tall then   -- the colours are what tells them apart: only a little dimmer when not chosen
                for _, t in ipairs(pics) do t:SetAlpha(on and 1 or 0.7) end
                if on then text:SetTextColor(1, 1, 1) else text:SetTextColor(0.7, 0.7, 0.7) end
            else
                light(pics, on)
                if on then text:SetTextColor(1, 1, 1) else text:SetTextColor(DIM, DIM, DIM) end
            end
        end
    end
    return h
end

-- the switches, top to bottom (the rest is in the settings window); returns the height used
local function fill(p)
    -- the addon's switch on top; under it everything else, which greys out while the addon is off
    local used = 4   -- height filled of the frame in hand
    local s = p      -- the frame in hand: the panel for the switch, then the body
    local function item(build)
        local f = CreateFrame("Frame", nil, s)
        f:SetSize(W + X * 2, 10)
        f:SetPoint("TOPLEFT", 0, -used)
        local h = build(f)
        f:SetHeight(h)
        used = used + h + 4
    end
    local function divider()
        item(function(f)
            local line = solid(f, "BORDER", EDGE[1], EDGE[2], EDGE[3], 1)
            line:SetPoint("TOPLEFT", X, -3); line:SetSize(W, 1)
            return 5
        end)
    end
    -- a small grey caption over a group of choices
    local function caption(text)
        item(function(f)
            local fs = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
            fs:SetPoint("TOPLEFT", X + 2, -2)
            fs:SetText(text)
            return 12
        end)
    end
    -- a setting that is on or off; invert: the setting hides, the control shows
    local function spec(key, label, tex, opts)
        opts = opts or {}
        return { label = label, tex = tex, badge = opts.badge, tip = opts.tip,
            on = function() if opts.invert then return not ns.DB[key] end return ns.DB[key] end,
            click = function() ns.DB[key] = not ns.DB[key]; if opts.after then opts.after() end end }
    end
    local function toggle(key, label, tex, opts)
        local sp = spec(key, label, tex, opts)
        item(function(f) return row(f, sp) end)
    end
    local function questie(name) return function() return questieIcon(Questie and Questie[name]) end end
    local COLOR_NAME = { single = "One color", kind = "Objective", level = "Level" }
    local GROUP_NAME = { quest = "No grouping", color = "By color", all = "Together" }
    -- the pictures are the map buttons' own (see MapButtons)
    local function drawn(make, mode)
        return function(box)
            local list, paint = make(box)
            widgets[#widgets + 1] = function() paint(mode) end
            return list
        end
    end
    local function colorMode(mode)
        return { label = COLOR_NAME[mode], draw = drawn(ns.colorPicture, mode),
            on = function() return ns.DB.colorMode == mode end,
            click = function() ns.DB.colorMode = mode; redraw() end }
    end
    local function groupMode(mode)
        return { label = mode == "quest" and "None" or GROUP_NAME[mode], draw = drawn(ns.groupPicture, mode),
            on = function() return ns.DB.groupMode == mode end,
            click = function() ns.DB.groupMode = mode; redraw() end }
    end

    item(function(f) return row(f, { label = "Blobs for Questie", tex = ICONS .. "icon.png",
        on = function() return ns.DB.enabled end,
        click = function() ns.DB.enabled = not ns.DB.enabled end }) end)
    divider()
    local top = used
    s = CreateFrame("Frame", nil, p)
    s:SetSize(W + X * 2, 10)
    s:SetPoint("TOPLEFT", 0, -top)
    used = 0

    -- the blobs -------------------------------------------------------------------------------
    caption("Blob color")
    item(function(f) return strip(f, {
        colorMode("single"), colorMode("kind"), colorMode("level"),
    }, true) end)
    caption("Grouping")
    item(function(f) return strip(f, {
        groupMode("quest"), groupMode("color"), groupMode("all"),
    }, true) end)

    divider()
    caption("Also show on the map")
    toggle("hideOtherZones", "Neighbor zones", ICONS .. "zones.png", { invert = true })
    toggle("hideDungeonQuests", "Dungeon goals at entrances", GAMEICON .. "INV_Misc_Key_03", { invert = true })

    divider()
    -- what shows everywhere and what only nearby ------------------------------------------------
    local function choice(key, value, label, tex)
        return { label = label, tex = tex, near = tex == nil,
            on = function() return (ns.DB[key] and true or false) == value end,
            click = function() ns.DB[key] = value end }
    end
    caption("Quest objectives")
    item(function(f) return strip(f, {
        choice("revealAll", true, "Everywhere", GAMEICON .. "Spell_Shadow_EvilEye"),
        choice("revealAll", false, "Nearby"),
    }) end)
    caption("Available quests")
    item(function(f) return strip(f, {
        choice("hideFarAvail", false, "Everywhere", questie("ICON_TYPE_AVAILABLE")),
        choice("hideFarAvail", true, "Nearby"),
    }) end)
    -- what "nearby" means, for both
    caption("Nearby means")
    toggle("showNearPlayer", "Around my character", ICONS .. "player.png")
    toggle("showNearMouse", "Around the mouse", ICONS .. "cursor.png", { after = clearCursor })

    divider()
    caption("Available quest types")
    toggle("hideItemStarts", "Started from a drop", questie("ICON_TYPE_LOOT"),
        { invert = true, badge = questie("ICON_TYPE_AVAILABLE") })
    toggle("hidePvPQuests", "PvP", questie("ICON_TYPE_PVPQUEST"), { invert = true })
    toggle("hideRepeatable", "Repeatable", questie("ICON_TYPE_REPEATABLE"), { invert = true })
    local instance, isSign = ns.dungeonPicture()
    toggle("hideDungeonAvail", "Dungeon and raid", instance,
        { invert = true, badge = isSign and questie("ICON_TYPE_AVAILABLE") or nil })
    toggle("hideSpecialAvail", "Side errands, donations [60]", GAMEICON .. "INV_Fabric_Wool_01",
        { invert = true, badge = questie("ICON_TYPE_AVAILABLE"),
            tip = "Quests marked level 60 that open from level 40 or lower: cloth donations, work orders, holiday and other side errands." })

    -- at the bottom: the settings window ------------------------------------------------------
    divider()
    local body = s
    local more = CreateFrame("Frame", nil, p)
    more:SetSize(W + X * 2, DESCH)
    more:SetPoint("TOPLEFT", 0, -(top + used))
    body:SetHeight(used)
    local open = CreateFrame("Button", nil, more)
    open:SetSize(W, DESCH)
    open:SetPoint("TOPLEFT", X, 0)
    local gear = open:CreateTexture(nil, "ARTWORK")
    gear:SetTexture(GAMEICON .. "INV_Misc_Gear_01")
    gear:SetSize(16, 16)
    gear:SetPoint("LEFT", 5, 0)
    local ft = open:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ft:SetPoint("TOPLEFT", 29, -4)
    ft:SetText("All settings")
    local fs = open:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    fs:SetPoint("TOPLEFT", ft, "BOTTOMLEFT", 0, -2)
    fs:SetText("Quest focus, sliders, colors, more")
    behave(open, { click = function() QQ:ToggleGUI() end })

    widgets[#widgets + 1] = function() body:SetAlpha(ns.DB.enabled and 1 or 0.45) end
    local total = top + used + DESCH + 8
    p:SetHeight(total)
    return total
end

local panel, tab, bang
local BLIZZARD = { "QuestsTab", "EventsTab", "MapLegendTab" }

-- Only the open tab has the gold frame. While our panel is up the game's own tabs lose theirs; afterwards they
-- get it back from the mode the quest log is in.
local was = {}
local function mark()
    local open = panel and panel:IsShown() and true or false
    local mode = QuestMapFrame.displayMode
    local other = false   -- one of the game's other tabs is the open one
    for _, key in ipairs(BLIZZARD) do
        local t = QuestMapFrame[key]
        if t and t.SetChecked and t.SelectedTexture then
            if open then
                if was[t] == nil then was[t] = t.SelectedTexture:IsShown() and true or false end
                t:SetChecked(false)
            else
                if mode ~= nil and t.displayMode ~= nil then t:SetChecked(t.displayMode == mode)
                elseif was[t] ~= nil then t:SetChecked(was[t]) end
                was[t] = nil
                if key ~= "QuestsTab" and t:IsShown() and t.SelectedTexture:IsShown() then other = true end
            end
        end
    end
    if tab then tab:SetChecked(open) end
    if bang then bang:SetChecked(not open and not other) end
end

-- The panel starts right under the quest log's search box, measured where it really is: the top of the quest log
-- itself reaches up behind the map window's title bar. Fixed offset only if it cannot be measured.
local function fit(f, anchor)
    local search = QuestScrollFrame and QuestScrollFrame.SearchBox
    local top, bottom = anchor:GetTop(), search and search:GetBottom()
    local down = top and bottom and top - bottom + 4
    if not down or down < 20 or down > 90 then down = 44 end
    f:SetPoint("TOPLEFT", anchor, "TOPLEFT", 0, -down)
end

-- The quest log's own look inside the panel: its patterned background and its ornate frame, with room at the
-- right for the scroll bar, as the quest list has it.
local function questLook(f)
    local box = CreateFrame("Frame", nil, f)
    box:SetPoint("TOPLEFT", 3, -7)
    box:SetPoint("BOTTOMRIGHT", -25, 6)
    local paper = box:CreateTexture(nil, "BACKGROUND")
    paper:SetAllPoints()
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestLog-main-background") then
        paper:SetAtlas("QuestLog-main-background")
    else
        paper:SetColorTexture(0.09, 0.08, 0.07, 1)
    end
    local ok, border = pcall(CreateFrame, "Frame", nil, box, "QuestLogBorderFrameTemplate")
    if ok and border then border:SetFrameLevel(f:GetFrameLevel() + 20) end   -- over the scrolled tiles
    return box
end

local function buildPanel()
    local anchor = QuestMapFrame.ContentsAnchor or QuestMapFrame
    local f = CreateFrame("Frame", "BlobsForQuestieQuestPanel", QuestMapFrame)
    fit(f, anchor)
    f:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0)
    f:SetFrameLevel((QuestMapFrame:GetFrameLevel() or 1) + 200)   -- over the list's border art (level 100)
    f:EnableMouse(true)
    f:Hide()
    local bg = solid(f, "BACKGROUND", 0.03, 0.03, 0.03, 1)   -- hides the quest list behind
    bg:SetAllPoints()
    local box = questLook(f)

    local scroll = CreateFrame("ScrollFrame", nil, box, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 2, -8)
    scroll:SetPoint("BOTTOMRIGHT", -2, 8)
    local body = CreateFrame("Frame", nil, scroll)
    body:SetSize(W + X * 2, 10)
    scroll:SetScrollChild(body)
    body:SetHeight(fill(body))

    f:SetScript("OnShow", function()
        ns.questTabShown = true
        fit(f, anchor)
        QQ:RefreshGUI()
        mark()
    end)
    f:SetScript("OnHide", function()
        ns.questTabShown = nil
        mark()
    end)
    return f
end

local function hidePanel()
    if panel then panel:Hide() end
end

-- where the column of side tabs starts, below the quest log's top (the game: -28)
local TABS_TOP, GAME_TOP = -60, -28
local function columnAt(y)
    local head = QuestMapFrame.QuestsTab
    if head then
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", QuestMapFrame, "TOPRIGHT", 3, y)
    end
end

local function place()
    columnAt(ns.DB.questTab and TABS_TOP or GAME_TOP)
    if not ns.DB.questTab then   -- switched off in the settings
        if panel then panel:Hide() end
        tab:Hide()
        bang:Hide()
        mark()
        return
    end
    tab:Show()
    local blizz = QuestMapFrame.QuestsTab
    local last
    for _, key in ipairs({ "QuestsTab", "EventsTab", "MapLegendTab" }) do
        local t = QuestMapFrame[key]
        if t and t:IsShown() then last = t end
    end
    -- no Quests tab of the game's own: ours with the ! leads back to the quest log
    local own = not (blizz and blizz:IsShown())
    bang:SetShown(own)
    if own then
        bang:ClearAllPoints()
        if last then bang:SetPoint("TOP", last, "BOTTOM", 0, -3)
        else bang:SetPoint("TOPLEFT", QuestMapFrame, "TOPRIGHT", 3, TABS_TOP) end
        last = bang
    end
    tab:ClearAllPoints()
    tab:SetPoint("TOP", last, "BOTTOM", 0, -3)
    mark()
end

-- A side tab made from the game's own template, so it looks like the others. Not the quest log's variant of it:
-- that one adds itself to the game's list of tabs.
local GROW = 5   -- the fill reaches this much past the template's mask: no thin black rim round it
local function buildTab(name, picture, size, title, onClick, shade)
    local b = CreateFrame("Frame", name, QuestMapFrame, "LargeSideTabButtonTemplate")
    b:EnableMouse(true)
    b.tooltipText = title
    -- the map's parchment fills the tab (the template's mask shapes it), our picture lies on it
    if b.Mask then
        local w, h = b.Mask:GetSize()
        if w and w > 0 and h and h > 0 then b.Mask:SetSize(w + GROW, h + GROW) end
    end
    b.Icon:SetTexture(ICONS .. "mapbg.png")
    b.Icon:SetTexCoord(0.25, 0.75, 0, 1)   -- a square of the 2:1 picture
    b.Icon:SetSize(60, 60)
    b.Icon:SetVertexColor(shade, shade, shade)
    local sign = b:CreateTexture(nil, "ARTWORK", nil, 1)
    sign:SetTexture(picture)
    sign:SetSize(size, size)
    sign:SetPoint("CENTER", b.Icon)        -- moves with it when pressed
    b:SetCustomOnMouseUpHandler(function(_, button, upInside)
        if button == "LeftButton" and upInside ~= false then onClick() end
    end)
    b:SetChecked(false)
    return b
end

-- the ! tab: back to the quest list, also from the game's other tabs
local function showQuests()
    hidePanel()
    local quests = QuestMapFrame.QuestsTab
    if QuestMapFrame.SetDisplayMode and quests and quests.displayMode ~= nil then
        pcall(QuestMapFrame.SetDisplayMode, QuestMapFrame, quests.displayMode)
    end
    mark()
end

-- the setting changed
function QQ:ApplyQuestTab()
    if tab then place() end
end

function ns.startQuestTab()
    if tab or type(QuestMapFrame) ~= "table" then return end
    bang = buildTab("BlobsForQuestieQuestLogTab", ICONS .. "bang.png", 30, "Quest log", showQuests, 0.22)   -- dark: only the yellow ! stands out
    tab = buildTab("BlobsForQuestieQuestTab", ICONS .. "letter.png", 40, "Blobs for Questie", function()
        if not panel then panel = buildPanel() end
        panel:SetShown(not panel:IsShown())
    end, 1)
    place()
    QuestMapFrame:HookScript("OnShow", place)
    -- the game's tabs, and opening a quest, bring the quest log back
    for _, key in ipairs(BLIZZARD) do
        local t = QuestMapFrame[key]
        if t and t.HookScript then t:HookScript("OnMouseUp", function() hidePanel(); mark() end) end
    end
    if QuestMapFrame.SetDisplayMode then hooksecurefunc(QuestMapFrame, "SetDisplayMode", mark) end
    if QuestMapFrame_OpenToQuestDetails then hooksecurefunc("QuestMapFrame_OpenToQuestDetails", hidePanel) end
    QuestMapFrame:HookScript("OnHide", hidePanel)
end
