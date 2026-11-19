---------------------------------------------------------------
-- Water Shield Tracker
-- Suivi des charges du Bouclier d'eau (spell 409941)
-- Commandes : /ws
---------------------------------------------------------------
local ADDON_NAME = ...
local SPELL_ID = 409941
local FALLBACK_ICON = 132315 -- icône du Bouclier d'eau

---------------------------------------------------------------
-- Localisation
---------------------------------------------------------------
local fr = (GetLocale() == "frFR")
local L = {
    title        = fr and "Suivi du Bouclier d'eau" or "Water Shield Tracker",
    show         = fr and "Afficher le suivi du Bouclier d'eau" or "Show Water Shield tracking",
    lock         = fr and "Verrouiller (lock)" or "Lock frame",
    size         = fr and "Taille de l'icône" or "Icon size",
    scale        = fr and "Échelle" or "Scale",
    fontSize     = fr and "Taille du texte" or "Text size",
    textColor    = fr and "Couleur du texte" or "Text color",
    redMissing   = fr and "Icône en rouge si le Bouclier d'eau est absent" or "Red icon when Water Shield is missing",
    flash        = fr and "L'icône clignote quand il n'y a plus de charge" or "Flash icon when no charges left",
    reminder     = fr and "Rappel : afficher « Bouclier d'eau inactif ! »" or "Reminder: show \"Water Shield inactive!\"",
    reminderText = fr and "Rafraîchir !" or "Refresh!",
    allClasses   = fr and "Afficher aussi sur les autres classes (non-chaman)" or "Also show on non-Shaman classes",
    textPos      = fr and "Position du texte (ancrage)" or "Text position (anchor)",
    pCenter      = fr and "Centre" or "Center",
    pTL          = fr and "Haut gauche" or "Top left",
    pTR          = fr and "Haut droite" or "Top right",
    pBL          = fr and "Bas gauche" or "Bottom left",
    pBR          = fr and "Bas droite" or "Bottom right",
    tipMove      = fr and "Clic gauche + glisser : déplacer" or "Left-click + drag: move",
    tipResize    = fr and "Poignée en bas à droite : redimensionner" or "Bottom-right handle: resize",
    tipLock      = fr and "/ws lock pour verrouiller" or "/ws lock to lock",
    clickCast    = fr and "Clic sur l'icône : relancer le Bouclier d'eau" or "Click icon to recast Water Shield",
    tipClick     = fr and "Clic : relancer le Bouclier d'eau" or "Click: recast Water Shield",
    reset        = fr and "Réinitialiser la position" or "Reset position",
    locked       = fr and "Verrouillé." or "Locked.",
    unlocked     = fr and "Déverrouillé." or "Unlocked.",
    help         = fr and "Commandes : /ws (options), /ws lock, /ws unlock, /ws reset"
                       or "Commands: /ws (options), /ws lock, /ws unlock, /ws reset",
}

---------------------------------------------------------------
-- Valeurs par défaut
---------------------------------------------------------------
local defaults = {
    show = true,
    locked = false,          -- unlock par défaut
    size = 48,
    scale = 1,
    fontSize = 20,
    textColor = { r = 1, g = 1, b = 1 },
    redMissing = true,
    flash = true,
    reminder = true,
    textAnchor = "CENTER",   -- CENTER, TOPLEFT, TOPRIGHT, BOTTOMLEFT, BOTTOMRIGHT
    clickCast = true,        -- clic sur l'icône = lancer le Bouclier d'eau
    allClasses = false,      -- afficher même si le personnage n'est pas chaman
    point = "CENTER", x = 0, y = -120,
}

local db

-- Par défaut l'addon n'est actif que pour les chamans (option allClasses pour l'afficher partout)
local IS_SHAMAN = (select(2, UnitClass("player")) == "SHAMAN")

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

---------------------------------------------------------------
-- Données du sort
---------------------------------------------------------------
local function GetSpellData()
    local name, icon
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(SPELL_ID)
        if info then name, icon = info.name, info.iconID end
    elseif GetSpellInfo then
        local n, _, i = GetSpellInfo(SPELL_ID)
        name, icon = n, i
    end
    return name, icon or FALLBACK_ICON
end

local spellName, spellIcon = GetSpellData()

-- Retourne (présent, charges)
local function ScanAura()
    if UnitBuff then
        for i = 1, 40 do
            local name, _, count, _, _, _, _, _, _, spellId = UnitBuff("player", i)
            if not name then break end
            if spellId == SPELL_ID or (spellName and name == spellName) then
                return true, (count and count > 0) and count or 1
            end
        end
    elseif C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        for i = 1, 40 do
            local data = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
            if not data then break end
            if data.spellId == SPELL_ID or (spellName and data.name == spellName) then
                local c = data.applications
                return true, (c and c > 0) and c or 1
            end
        end
    end
    return false, 0
end

local ANCHOR_OFFSETS = {
    CENTER      = { 0, 0 },
    TOPLEFT     = { 3, -3 },
    TOPRIGHT    = { -3, -3 },
    BOTTOMLEFT  = { 3, 3 },
    BOTTOMRIGHT = { -3, 3 },
}

---------------------------------------------------------------
-- Frame principale
---------------------------------------------------------------
local frame = CreateFrame("Frame", "WaterShieldTrackerFrame", UIParent)
frame:SetFrameStrata("MEDIUM")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:RegisterForDrag("LeftButton")

local icon = frame:CreateTexture(nil, "ARTWORK")
icon:SetAllPoints()
icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)

local border = frame:CreateTexture(nil, "BACKGROUND")
border:SetPoint("TOPLEFT", -2, 2)
border:SetPoint("BOTTOMRIGHT", 2, -2)
border:SetColorTexture(0, 0, 0, 0.8)

-- Cadre doré "mode déplacement" (visible seulement en unlock)
local edge = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
edge:SetPoint("TOPLEFT", -6, 6)
edge:SetPoint("BOTTOMRIGHT", 6, -6)
edge:SetFrameLevel(frame:GetFrameLevel() + 3)
if edge.SetBackdrop then
    edge:SetBackdrop({
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
    })
    edge:SetBackdropBorderColor(1, 0.82, 0.1, 1)
end
edge:Hide()

-- Léger voile pour montrer que l'icône est déplaçable
local moveOverlay = frame:CreateTexture(nil, "OVERLAY", nil, 1)
moveOverlay:SetAllPoints()
moveOverlay:SetColorTexture(1, 0.82, 0.1, 0.12)
moveOverlay:Hide()

-- Pulsation douce du cadre
local pulse = edge:CreateAnimationGroup()
pulse:SetLooping("BOUNCE")
local pulseAlpha = pulse:CreateAnimation("Alpha")
pulseAlpha:SetFromAlpha(1); pulseAlpha:SetToAlpha(0.45)
pulseAlpha:SetDuration(0.9)

local countText = frame:CreateFontString(nil, "OVERLAY")
countText:SetPoint("CENTER", frame, "CENTER", 0, 0)

local reminderText = frame:CreateFontString(nil, "OVERLAY")
reminderText:SetPoint("BOTTOM", frame, "TOP", 0, 4)
reminderText:SetTextColor(1, 0.2, 0.2)
reminderText:Hide()

-- Animation de clignotement
local flashAnim = frame:CreateAnimationGroup()
flashAnim:SetLooping("REPEAT")
local fadeOut = flashAnim:CreateAnimation("Alpha")
fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0.2)
fadeOut:SetDuration(0.4); fadeOut:SetOrder(1)
local fadeIn = flashAnim:CreateAnimation("Alpha")
fadeIn:SetFromAlpha(0.2); fadeIn:SetToAlpha(1)
fadeIn:SetDuration(0.4); fadeIn:SetOrder(2)

---------------------------------------------------------------
-- Handle de redimensionnement (bas droite)
---------------------------------------------------------------
local handle = CreateFrame("Button", nil, frame)
handle:SetSize(14, 14)
handle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 3, -3)
handle:SetFrameLevel(frame:GetFrameLevel() + 5)
handle:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
handle:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
handle:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
handle:Hide()

local resizing, startX, startY, startSize

local function UpdateSizeSlider() end -- remplacée plus bas

handle:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" then return end
    resizing = true
    local s = frame:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    startX, startY, startSize = cx / s, cy / s, db.size
    self:SetScript("OnUpdate", function()
        local cx2, cy2 = GetCursorPosition()
        cx2, cy2 = cx2 / s, cy2 / s
        local delta = ((cx2 - startX) - (cy2 - startY)) / 2
        local newSize = math.floor(math.max(16, math.min(200, startSize + delta)) + 0.5)
        if newSize ~= db.size then
            db.size = newSize
            frame:ApplyLayout()
            UpdateSizeSlider()
        end
    end)
end)

handle:SetScript("OnMouseUp", function(self)
    resizing = false
    self:SetScript("OnUpdate", nil)
end)

---------------------------------------------------------------
-- Bouton sécurisé : clic = lancer le Bouclier d'eau
-- (enfant de la frame : la frame devient protégée elle aussi.
--  En combat, le jeu refuse de l'afficher, de la masquer, de la
--  déplacer ou de la redimensionner : ces changements attendent
--  la fin du combat, voir SetShownSafe / ApplyLayout / ApplyPosition)
---------------------------------------------------------------
local castBtn = CreateFrame("Button", "WaterShieldTrackerCastButton", frame, "SecureActionButtonTemplate")
castBtn:SetAllPoints(frame)
castBtn:SetFrameLevel(frame:GetFrameLevel() + 2)
castBtn:RegisterForClicks("AnyUp")
castBtn:RegisterForDrag("LeftButton")
castBtn:EnableMouse(false)

local pendingSecure = false
function frame:ApplySecure()
    if not db then return end
    if InCombatLockdown() then
        pendingSecure = true
        return
    end
    pendingSecure = false
    castBtn:EnableMouse((db.clickCast or not db.locked) and true or false)
    if db.clickCast and spellName then
        castBtn:SetAttribute("type1", "spell")
        castBtn:SetAttribute("spell", spellName)
    else
        castBtn:SetAttribute("type1", nil)
        castBtn:SetAttribute("spell", nil)
    end
end

---------------------------------------------------------------
-- Ce qui attend la fin du combat (la frame est protégée)
---------------------------------------------------------------
local pendingShown, pendingSize, pendingPosition

-- Affiche ou masque la frame, seulement si ça change ; en combat, à la fin du combat
local function SetShownSafe(shown)
    if frame:IsShown() == shown then pendingShown = nil return end
    if InCombatLockdown() then pendingShown = shown return end
    pendingShown = nil
    frame:SetShown(shown)
end

---------------------------------------------------------------
-- Application des réglages
---------------------------------------------------------------
function frame:ApplyLayout()
    if InCombatLockdown() then
        pendingSize = true
    else
        pendingSize = nil
        self:SetSize(db.size, db.size)
        self:SetScale(db.scale)
    end
    local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    countText:SetFont(font, db.fontSize, "OUTLINE")
    reminderText:SetFont(font, math.max(10, math.floor(db.fontSize * 0.7)), "OUTLINE")
    local c = db.textColor
    countText:SetTextColor(c.r, c.g, c.b)

    local a = db.textAnchor or "CENTER"
    local off = ANCHOR_OFFSETS[a] or ANCHOR_OFFSETS.CENTER
    countText:ClearAllPoints()
    countText:SetPoint(a, frame, a, off[1], off[2])
end

function frame:ApplyPosition()
    if InCombatLockdown() then pendingPosition = true return end
    pendingPosition = nil
    self:ClearAllPoints()
    self:SetPoint(db.point, UIParent, db.point, db.x, db.y)
end

-- Fin du combat : ce qui a attendu
local function ApplyPending()
    if pendingSize then frame:ApplyLayout() end
    if pendingPosition then frame:ApplyPosition() end
    if pendingShown ~= nil then SetShownSafe(pendingShown) end
end

function frame:ApplyLock()
    if db.locked then
        handle:Hide()
        edge:Hide()
        moveOverlay:Hide()
        pulse:Stop()
        border:SetColorTexture(0, 0, 0, 0.8)
    else
        handle:Show()
        edge:Show()
        moveOverlay:Show()
        pulse:Play()
        border:SetColorTexture(0, 0, 0, 0.9)
    end
    self:ApplySecure()
end

castBtn:SetScript("OnEnter", function(self)
    if not db then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(L.title, 1, 0.82, 0.1)
    if db.clickCast then GameTooltip:AddLine(L.tipClick, 0.4, 1, 0.4) end
    if not db.locked then
        GameTooltip:AddLine(L.tipMove, 1, 1, 1)
        GameTooltip:AddLine(L.tipResize, 1, 1, 1)
        GameTooltip:AddLine(L.tipLock, 0.6, 0.6, 0.6)
    elseif not db.clickCast then
        GameTooltip:Hide()
        return
    end
    GameTooltip:Show()
end)
castBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

castBtn:SetScript("OnDragStart", function()
    if db and not db.locked and not InCombatLockdown() then frame.moving = true; frame:StartMoving() end
end)
castBtn:SetScript("OnDragStop", function()
    if not frame.moving then return end
    frame.moving = nil
    frame:StopMovingOrSizing()
    local point, _, _, x, y = frame:GetPoint()
    db.point, db.x, db.y = point, x, y
end)

---------------------------------------------------------------
-- Mise à jour de l'affichage
---------------------------------------------------------------
function frame:Refresh()
    if not db then return end

    if not db.show or not (IS_SHAMAN or db.allClasses) then
        flashAnim:Stop()
        self:SetAlpha(1)
        SetShownSafe(false)
        return
    end
    SetShownSafe(true)
    icon:SetTexture(spellIcon)

    local present, count = ScanAura()
    countText:SetText(count)

    -- Rouge si absent
    if db.redMissing and not present then
        icon:SetDesaturated(true)
        icon:SetVertexColor(1, 0.15, 0.15)
    else
        icon:SetDesaturated(false)
        icon:SetVertexColor(1, 1, 1)
    end

    -- Clignotement si plus de charge
    if db.flash and count <= 0 or (db.flash and not present) then
        if not flashAnim:IsPlaying() then flashAnim:Play() end
    else
        flashAnim:Stop()
        self:SetAlpha(1)
    end

    -- Rappel si inactif
    if db.reminder and not present then
        reminderText:SetText(L.reminderText)
        reminderText:Show()
    else
        reminderText:Hide()
    end
end

frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("UNIT_AURA")
frame:RegisterEvent("SPELLS_CHANGED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")

frame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON_NAME then return end
        WaterShieldTrackerDB = WaterShieldTrackerDB or {}
        db = WaterShieldTrackerDB
        CopyDefaults(defaults, db)
        spellName, spellIcon = GetSpellData()
        self:ApplyLayout()
        self:ApplyPosition()
        self:ApplyLock()
        self:Refresh()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "UNIT_AURA" then
        if arg1 == "player" then self:Refresh() end
    else
        spellName, spellIcon = GetSpellData()
        if pendingSecure or event ~= "PLAYER_REGEN_ENABLED" then self:ApplySecure() end
        if event == "PLAYER_REGEN_ENABLED" then ApplyPending() end
        self:Refresh()
    end
end)

---------------------------------------------------------------
-- Panneau d'options
---------------------------------------------------------------
local panel = CreateFrame("Frame", "WaterShieldTrackerOptions")
panel.name = L.title
panel:Hide()

local controls = {}
local built = false

local function MakeCheckbox(parent, label, key, y, onChange)
    local cb = CreateFrame("CheckButton", nil, parent, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", 16, y)
    cb.Text:SetText(label)
    cb:SetScript("OnClick", function(self)
        db[key] = self:GetChecked() and true or false
        if onChange then onChange() end
        frame:Refresh()
    end)
    controls[key] = cb
    return cb
end

local sliderCount = 0
local function MakeSlider(parent, label, key, y, minV, maxV, step, fmt)
    sliderCount = sliderCount + 1
    local name = "WaterShieldTrackerSlider" .. sliderCount
    local s = CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
    s:SetPoint("TOPLEFT", 22, y)
    s:SetWidth(220)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
    _G[name .. "Low"]:SetText(minV)
    _G[name .. "High"]:SetText(maxV)
    local text = _G[name .. "Text"]
    s:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value / step + 0.5) * step
        if fmt then value = tonumber(string.format(fmt, value)) end
        if db[key] ~= value then
            db[key] = value
            frame:ApplyLayout()
        end
        text:SetText(label .. " : " .. value)
    end)
    s.label, s.labelText = label, text
    controls[key] = s
    return s
end

function UpdateSizeSlider()
    local s = controls.size
    if s and s:IsShown() then s:SetValue(db.size) end
end

local function OpenColorPicker()
    local c = db.textColor
    local prev = { r = c.r, g = c.g, b = c.b }
    local function apply(r, g, b)
        c.r, c.g, c.b = r, g, b
        controls.colorSwatch:SetColorTexture(r, g, b)
        frame:ApplyLayout()
    end
    local function onChange()
        apply(ColorPickerFrame:GetColorRGB())
    end
    local function onCancel(p)
        p = p or prev
        apply(p.r, p.g, p.b)
    end

    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = c.r, g = c.g, b = c.b, hasOpacity = false,
            swatchFunc = onChange, cancelFunc = function() onCancel(prev) end,
        })
    else
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.previousValues = prev
        ColorPickerFrame.func = onChange
        ColorPickerFrame.cancelFunc = onCancel
        ColorPickerFrame:SetColorRGB(c.r, c.g, c.b)
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    end
end

local function BuildPanel()
    if built then return end
    built = true

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.title)

    MakeCheckbox(panel, L.show, "show", -48)
    MakeCheckbox(panel, L.lock, "locked", -76, function() frame:ApplyLock() end)

    MakeSlider(panel, L.size, "size", -126, 16, 200, 1)
    MakeSlider(panel, L.scale, "scale", -170, 0.5, 3, 0.05, "%.2f")
    MakeSlider(panel, L.fontSize, "fontSize", -214, 8, 64, 1)

    -- Couleur du texte
    local colorBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    colorBtn:SetPoint("TOPLEFT", 22, -246)
    colorBtn:SetSize(160, 22)
    colorBtn:SetText(L.textColor)
    colorBtn:SetScript("OnClick", OpenColorPicker)
    local swatch = panel:CreateTexture(nil, "ARTWORK")
    swatch:SetSize(22, 22)
    swatch:SetPoint("LEFT", colorBtn, "RIGHT", 8, 0)
    controls.colorSwatch = swatch

    MakeCheckbox(panel, L.redMissing, "redMissing", -286)
    MakeCheckbox(panel, L.flash, "flash", -314)
    MakeCheckbox(panel, L.reminder, "reminder", -342)
    MakeCheckbox(panel, L.clickCast, "clickCast", -378, function() frame:ApplySecure() end)
    MakeCheckbox(panel, L.allClasses, "allClasses", -406)

    -- Ancrage du texte
    local posLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    posLabel:SetPoint("TOPLEFT", 22, -444)
    posLabel:SetText(L.textPos)

    local radios = {}
    controls.radios = radios
    local anchors = {
        { "CENTER",      L.pCenter, 22,  -466 },
        { "TOPLEFT",     L.pTL,     142, -466 },
        { "TOPRIGHT",    L.pTR,     262, -466 },
        { "BOTTOMLEFT",  L.pBL,     22,  -492 },
        { "BOTTOMRIGHT", L.pBR,     142, -492 },
    }
    for _, a in ipairs(anchors) do
        local key, label, x, y = a[1], a[2], a[3], a[4]
        local rb = CreateFrame("CheckButton", nil, panel, "UIRadioButtonTemplate")
        rb:SetPoint("TOPLEFT", x, y)
        local t = rb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        t:SetPoint("LEFT", rb, "RIGHT", 2, 0)
        t:SetText(label)
        rb.anchorKey = key
        rb:SetScript("OnClick", function()
            db.textAnchor = key
            for _, r in pairs(radios) do r:SetChecked(r.anchorKey == key) end
            frame:ApplyLayout()
        end)
        radios[key] = rb
    end

    local resetBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    resetBtn:SetPoint("TOPLEFT", 22, -532)
    resetBtn:SetSize(180, 22)
    resetBtn:SetText(L.reset)
    resetBtn:SetScript("OnClick", function()
        db.point, db.x, db.y = defaults.point, defaults.x, defaults.y
        frame:ApplyPosition()
    end)
end

local function RefreshPanel()
    BuildPanel()
    controls.show:SetChecked(db.show)
    controls.locked:SetChecked(db.locked)
    controls.redMissing:SetChecked(db.redMissing)
    controls.flash:SetChecked(db.flash)
    controls.reminder:SetChecked(db.reminder)
    controls.allClasses:SetChecked(db.allClasses)
    controls.clickCast:SetChecked(db.clickCast)
    for key, r in pairs(controls.radios) do r:SetChecked(key == (db.textAnchor or "CENTER")) end
    controls.size:SetValue(db.size)
    controls.scale:SetValue(db.scale)
    controls.fontSize:SetValue(db.fontSize)
    local c = db.textColor
    controls.colorSwatch:SetColorTexture(c.r, c.g, c.b)
end

panel:SetScript("OnShow", RefreshPanel)

local category
if Settings and Settings.RegisterCanvasLayoutCategory then
    category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
elseif InterfaceOptions_AddCategory then
    InterfaceOptions_AddCategory(panel)
end

local function OpenOptions()
    if Settings and Settings.OpenToCategory and category then
        local id = category.GetID and category:GetID() or category.ID
        Settings.OpenToCategory(id)
    elseif InterfaceOptionsFrame_OpenToCategory then
        -- appelé deux fois : bug connu de Blizzard
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end

---------------------------------------------------------------
-- Commandes
---------------------------------------------------------------
SLASH_WATERSHIELDTRACKER1 = "/ws"
SlashCmdList["WATERSHIELDTRACKER"] = function(msg)
    if not db then return end
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "lock" then
        db.locked = true; frame:ApplyLock()
        print("|cff33ccffWS|r: " .. L.locked)
    elseif msg == "unlock" then
        db.locked = false; frame:ApplyLock()
        print("|cff33ccffWS|r: " .. L.unlocked)
    elseif msg == "reset" then
        db.point, db.x, db.y = defaults.point, defaults.x, defaults.y
        frame:ApplyPosition()
    elseif msg == "help" or msg == "?" then
        print("|cff33ccffWS|r: " .. L.help)
    else
        OpenOptions()
    end
end
