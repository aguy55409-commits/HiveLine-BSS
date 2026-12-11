--[[ Vape v3–inspired UI (original implementation for Kontra audit). ]]

local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local VapeV3 = {}
VapeV3.__index = VapeV3

local TWEEN_OPEN = TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_FAST = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local TWEEN_HOVER = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local DEFAULT_ACCENT = Color3.fromRGB(44, 120, 224)
local BG_MAIN = Color3.fromRGB(30, 30, 30)
local BG_CARD = Color3.fromRGB(34, 34, 34)
local BG_CARD_HOVER = Color3.fromRGB(37, 37, 37)
local TEXT_DIM = Color3.fromRGB(150, 150, 150)
local TEXT_TITLE = Color3.fromRGB(68, 68, 68)

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 5)
    c.Parent = parent
    return c
end

local function draggable(dragTarget, moveFrame)
    local dragging, dragStart, startPos, dragInput
    local function update(input)
        local delta = input.Position - dragStart
        moveFrame.Position =
            UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
    dragTarget.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = moveFrame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    dragTarget.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            update(input)
        end
    end)
end

function VapeV3.new(opts)
    opts = opts or {}
    local self = setmetatable({
        accent = opts.accent or DEFAULT_ACCENT,
        toggleKey = opts.toggleKey or Enum.KeyCode.Insert,
        _menuKeys = opts.menuKeys,
        screenGui = nil,
        main = nil,
        tabHold = nil,
        tabFolder = nil,
        firstTab = true,
        visible = true,
        _tabs = {},
        _guiTeardown = opts._guiTeardown,
    }, VapeV3)

    local host = opts.guiHost
    local ownsScreenGui = false
    local gui

    if host and host.parent then
        gui = host.screenGui
        ownsScreenGui = host.ownsScreenGui == true
        self.guiHost = host
        self.toastParent = host.parent
    elseif opts.parent then
        gui = Instance.new("ScreenGui")
        gui.Name = opts.name or "Settings"
        gui.ResetOnSpawn = false
        gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 120
        gui.Parent = opts.parent
        ownsScreenGui = true
        self.toastParent = gui
    else
        error("[KontraAudit] VapeV3 requires guiHost or parent (no gethui)")
    end

    self.screenGui = gui
    self._ownsScreenGui = ownsScreenGui

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.Size = UDim2.new(0, 0, 0, 0)
    main.BackgroundColor3 = BG_MAIN
    main.BorderSizePixel = 0
    main.ClipsDescendants = true
    main.ZIndex = 20
    local mountParent = (host and host.parent) or gui
    main.Parent = mountParent
    self.toastParent = self.toastParent or mountParent
    corner(main, 6)
    self.main = main
    self._openDropdown = nil

    local drag = Instance.new("Frame")
    drag.Name = "Drag"
    drag.BackgroundTransparency = 1
    drag.Size = UDim2.new(1, 0, 0, 40)
    drag.Parent = main
    draggable(drag, main)

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Position = UDim2.new(0, 19, 0, 16)
    title.Size = UDim2.new(0, 220, 0, 20)
    title.Font = Enum.Font.GothamSemibold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = TEXT_TITLE
    title.Text = string.upper(opts.title or "Kontra")
    title.Parent = main

    local subtitle = Instance.new("TextLabel")
    subtitle.Name = "Subtitle"
    subtitle.BackgroundTransparency = 1
    subtitle.Position = UDim2.new(0, 19, 0, 30)
    subtitle.Size = UDim2.new(0, 200, 0, 16)
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextSize = 11
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.TextColor3 = TEXT_DIM
    subtitle.Text = opts.subtitle or "security audit"
    subtitle.Parent = main

    local tabHold = Instance.new("Frame")
    tabHold.Name = "TabHold"
    tabHold.BackgroundTransparency = 1
    tabHold.Position = UDim2.new(0, 19, 0, 52)
    tabHold.Size = UDim2.new(0, 112, 0, 280)
    tabHold.Parent = main
    self.tabHold = tabHold

    local tabList = Instance.new("UIListLayout")
    tabList.Padding = UDim.new(0, 11)
    tabList.SortOrder = Enum.SortOrder.LayoutOrder
    tabList.Parent = tabHold

    local tabFolder = Instance.new("Folder")
    tabFolder.Name = "TabFolder"
    tabFolder.Parent = main
    self.tabFolder = tabFolder

    local targetSize = opts.size or Vector2.new(580, 360)
    self._targetSize = targetSize
    local startHidden = opts.startHidden ~= false
    local collapsed = startHidden
    self.visible = not collapsed

    local menuKeys = self._menuKeys
    if type(menuKeys) ~= "table" or #menuKeys == 0 then
        menuKeys = { self.toggleKey }
    end
    self._menuKeys = menuKeys

    local function keyIsMenu(key)
        for _, mk in ipairs(menuKeys) do
            if mk == key then
                return true
            end
        end
        return false
    end

    main.Size = startHidden and UDim2.fromOffset(0, 0) or UDim2.fromOffset(targetSize.X, targetSize.Y)
    main.Visible = not startHidden
    if ownsScreenGui and gui then
        gui.Enabled = true
    end

    local function setMenuOpen(open)
        collapsed = not open
        self.visible = open
        if not open then
            TweenService:Create(main, TWEEN_OPEN, { Size = UDim2.fromOffset(0, 0) }):Play()
            task.delay(0.45, function()
                if collapsed then
                    main.Visible = false
                end
            end)
        else
            main.Visible = true
            if ownsScreenGui and gui then
                gui.Enabled = true
            end
            TweenService:Create(main, TWEEN_OPEN, { Size = UDim2.fromOffset(targetSize.X, targetSize.Y) }):Play()
        end
    end

    self._inputConn = UserInputService.InputBegan:Connect(function(io, _processed)
        if self._destroyed then
            return
        end
        if io.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        if not keyIsMenu(io.KeyCode) then
            return
        end
        setMenuOpen(collapsed)
    end)

    function self:setMenuVisible(open)
        if self._destroyed then
            return
        end
        setMenuOpen(open == true)
    end

    return self
end

function VapeV3:setAccent(color)
    self.accent = color
end

function VapeV3:_refreshCanvas(scroll)
    local layout = scroll:FindFirstChildOfClass("UIListLayout")
    if layout then
        task.defer(function()
            scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
        end)
    end
end

function VapeV3:_selectTab(tabBtn, tabFrame, tabTitle, indicator)
    for _, child in self.tabFolder:GetChildren() do
        if child:IsA("ScrollingFrame") then
            child.Visible = child == tabFrame
        end
    end
    for _, btn in self.tabHold:GetChildren() do
        if btn:IsA("TextButton") and btn:FindFirstChild("TabTitle") then
            local ind = btn:FindFirstChild("TabBtnIndicator")
            local ttl = btn.TabTitle
            TweenService:Create(ttl, TWEEN_HOVER, {
                TextColor3 = btn == tabBtn and Color3.new(1, 1, 1) or TEXT_DIM,
            }):Play()
            if ind then
                local goal = btn == tabBtn and UDim2.new(0, 14, 0, 2) or UDim2.new(0, 0, 0, 2)
                TweenService:Create(ind, TWEEN_FAST, { Size = goal }):Play()
            end
        end
    end
    indicator.BackgroundColor3 = self.accent
end

function VapeV3:addTab(name)
    local tabBtn = Instance.new("TextButton")
    tabBtn.Name = "TabBtn"
    tabBtn.BackgroundTransparency = 1
    tabBtn.Size = UDim2.new(1, 0, 0, 22)
    tabBtn.Text = ""
    tabBtn.Parent = self.tabHold

    local tabTitle = Instance.new("TextLabel")
    tabTitle.Name = "TabTitle"
    tabTitle.BackgroundTransparency = 1
    tabTitle.Size = UDim2.new(1, 0, 1, 0)
    tabTitle.Font = Enum.Font.Gotham
    tabTitle.TextSize = 14
    tabTitle.TextXAlignment = Enum.TextXAlignment.Left
    tabTitle.Text = name
    tabTitle.TextColor3 = TEXT_DIM
    tabTitle.Parent = tabBtn

    local indicator = Instance.new("Frame")
    indicator.Name = "TabBtnIndicator"
    indicator.BorderSizePixel = 0
    indicator.Position = UDim2.new(0, 0, 1, -2)
    indicator.Size = UDim2.new(0, 0, 0, 2)
    indicator.BackgroundColor3 = self.accent
    indicator.Parent = tabBtn
    corner(indicator, 2)

    local tab = Instance.new("ScrollingFrame")
    tab.Name = "Tab"
    tab.BackgroundTransparency = 1
    tab.BorderSizePixel = 0
    tab.Position = UDim2.new(0, 148, 0, 52)
    tab.Size = UDim2.new(1, -164, 1, -64)
    tab.ScrollBarThickness = 3
    tab.ScrollBarImageColor3 = self.accent
    tab.CanvasSize = UDim2.new()
    tab.ClipsDescendants = true
    tab.Visible = false
    tab.Parent = self.tabFolder

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = tab
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        self:_refreshCanvas(tab)
    end)

    if self.firstTab then
        self.firstTab = false
        tab.Visible = true
        tabTitle.TextColor3 = Color3.new(1, 1, 1)
        indicator.Size = UDim2.new(0, 14, 0, 2)
    end

    tabBtn.MouseButton1Click:Connect(function()
        self:_selectTab(tabBtn, tab, tabTitle, indicator)
    end)

    local api = { _scroll = tab, _ui = self, _mount = tab }

    function api:Label(text)
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1
        lbl.Size = UDim2.new(1, -4, 0, 18)
        lbl.Font = Enum.Font.GothamMedium
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextColor3 = TEXT_DIM
        lbl.Text = text
        lbl.Parent = self._mount
        self._ui:_refreshCanvas(tab)
        return lbl
    end

    function api:Button(text, callback)
        local btn = Instance.new("TextButton")
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = BG_CARD
        btn.Size = UDim2.new(1, -4, 0, 42)
        btn.Text = ""
        btn.Parent = self._mount
        corner(btn, 5)

        local t = Instance.new("TextLabel")
        t.BackgroundTransparency = 1
        t.Size = UDim2.new(1, -16, 1, 0)
        t.Position = UDim2.new(0, 12, 0, 0)
        t.Font = Enum.Font.Gotham
        t.TextSize = 14
        t.TextXAlignment = Enum.TextXAlignment.Left
        t.TextColor3 = Color3.new(1, 1, 1)
        t.Text = text
        t.Parent = btn

        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TWEEN_HOVER, { BackgroundColor3 = BG_CARD_HOVER }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TWEEN_HOVER, { BackgroundColor3 = BG_CARD }):Play()
        end)
        btn.MouseButton1Click:Connect(function()
            pcall(callback)
        end)
        self._ui:_refreshCanvas(tab)
        return btn
    end

    function api:Toggle(text, default, callback)
        local on = default == true
        local row = Instance.new("TextButton")
        row.AutoButtonColor = false
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Text = ""
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.7, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local track = Instance.new("Frame")
        track.Name = "Track"
        track.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        track.Position = UDim2.new(1, -52, 0.5, -9)
        track.Size = UDim2.new(0, 37, 0, 18)
        track.Parent = row
        corner(track, 9)

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = self._ui.accent
        fill.BackgroundTransparency = on and 0 or 1
        fill.Size = UDim2.fromScale(1, 1)
        fill.Parent = track
        corner(fill, 9)

        local knob = Instance.new("Frame")
        knob.BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(50, 50, 50)
        knob.Position = on and UDim2.new(0.58, 0, 0.22, 0) or UDim2.new(0.13, 0, 0.22, 0)
        knob.Size = UDim2.new(0, 10, 0, 10)
        knob.Parent = track
        corner(knob, 5)

        local function paintVisual()
            fill.BackgroundColor3 = self._ui.accent
            TweenService:Create(fill, TWEEN_HOVER, { BackgroundTransparency = on and 0 or 1 }):Play()
            TweenService:Create(knob, TWEEN_FAST, {
                Position = on and UDim2.new(0.58, 0, 0.22, 0) or UDim2.new(0.13, 0, 0.22, 0),
                BackgroundColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(50, 50, 50),
            }):Play()
        end

        local function fireChange()
            pcall(callback, on)
        end

        row.MouseButton1Click:Connect(function()
            on = not on
            paintVisual()
            fireChange()
        end)

        paintVisual()

        self._ui:_refreshCanvas(tab)
        return {
            Set = function(_, value)
                local nextOn = value == true
                if nextOn == on then
                    return
                end
                on = nextOn
                paintVisual()
                fireChange()
            end,
            Get = function()
                return on
            end,
        }
    end

    function api:Slider(text, min, max, default, callback, decimals)
        min = min or 0
        max = max or 100
        decimals = tonumber(decimals) or 0
        local value = math.clamp(tonumber(default) or min, min, max)

        local function formatVal(v)
            if decimals > 0 then
                return string.format("%." .. decimals .. "f", v)
            end
            return tostring(math.floor(v + 0.5))
        end

        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 52)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 4)
        ttl.Size = UDim2.new(0.65, 0, 0, 18)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 13
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local valLbl = Instance.new("TextLabel")
        valLbl.BackgroundTransparency = 1
        valLbl.Position = UDim2.new(1, -48, 0, 4)
        valLbl.Size = UDim2.new(0, 40, 0, 18)
        valLbl.Font = Enum.Font.GothamMedium
        valLbl.TextSize = 13
        valLbl.TextXAlignment = Enum.TextXAlignment.Right
        valLbl.TextColor3 = self._ui.accent
        valLbl.Text = formatVal(value)
        valLbl.Parent = row

        -- Visible track
        local track = Instance.new("Frame")
        track.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        track.Position = UDim2.new(0, 12, 0, 30)
        track.Size = UDim2.new(1, -24, 0, 6)
        track.Parent = row
        corner(track, 3)

        local fill = Instance.new("Frame")
        fill.BackgroundColor3 = self._ui.accent
        fill.Size = UDim2.new((value - min) / math.max(max - min, 0.001), 0, 1, 0)
        fill.Parent = track
        corner(fill, 3)

        local knob = Instance.new("Frame")
        knob.AnchorPoint = Vector2.new(0.5, 0.5)
        knob.BackgroundColor3 = Color3.new(1, 1, 1)
        knob.Size = UDim2.fromOffset(14, 14)
        knob.Position = UDim2.new((value - min) / math.max(max - min, 0.001), 0, 0.5, 0)
        knob.Parent = track
        corner(knob, 7)

        -- Tall invisible hit target so drag isn't fiddly
        local hit = Instance.new("TextButton")
        hit.AutoButtonColor = false
        hit.Text = ""
        hit.BackgroundTransparency = 1
        hit.Position = UDim2.new(0, 8, 0, 20)
        hit.Size = UDim2.new(1, -16, 0, 28)
        hit.ZIndex = 2
        hit.Parent = row

        local function setValue(v, fire)
            value = math.clamp(v, min, max)
            if decimals > 0 then
                local m = 10 ^ decimals
                value = math.floor(value * m + 0.5) / m
            else
                value = math.floor(value + 0.5)
            end
            value = math.clamp(value, min, max)
            local alpha = (value - min) / math.max(max - min, 0.001)
            fill.Size = UDim2.new(alpha, 0, 1, 0)
            knob.Position = UDim2.new(alpha, 0, 0.5, 0)
            valLbl.Text = formatVal(value)
            if fire then
                pcall(callback, value)
            end
        end

        local function valueFromX(x)
            local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            return min + (max - min) * rel
        end

        local dragging = false
        hit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                setValue(valueFromX(input.Position.X), true)
            end
        end)
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        -- Global move so drag keeps working when cursor leaves the thin bar
        UserInputService.InputChanged:Connect(function(input)
            if not dragging then
                return
            end
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                setValue(valueFromX(input.Position.X), true)
            end
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Set = function(_, v)
                setValue(v, false)
            end,
            Get = function()
                return value
            end,
        }
    end

    function api:Dropdown(text, values, default, callback)
        values = values or {}
        local selected = default or values[1] or "—"
        local open = false

        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.55, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local pickBtn = Instance.new("TextButton")
        pickBtn.AutoButtonColor = false
        pickBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        pickBtn.Position = UDim2.new(1, -148, 0.5, -12)
        pickBtn.Size = UDim2.new(0, 136, 0, 24)
        pcall(function()
            pickBtn.TextTruncate = Enum.TextTruncate.AtEnd
        end)
        pickBtn.Font = Enum.Font.GothamMedium
        pickBtn.TextSize = 12
        pickBtn.TextColor3 = Color3.new(1, 1, 1)
        pickBtn.Text = tostring(selected)
        pickBtn.Parent = row
        corner(pickBtn, 5)

        -- Float outside the clipped window so options aren't covered by rows below.
        local floatParent = self._ui.toastParent or self._ui.screenGui or row
        local list = Instance.new("ScrollingFrame")
        list.Name = "DropdownList"
        list.Visible = false
        list.BackgroundColor3 = BG_CARD
        list.BorderSizePixel = 0
        list.Position = UDim2.fromOffset(0, 0)
        list.Size = UDim2.fromOffset(120, 0)
        list.ScrollBarThickness = 2
        list.ZIndex = 500
        list.ClipsDescendants = true
        list.Parent = floatParent
        corner(list, 5)

        local function positionList()
            local parentAbs = floatParent.AbsolutePosition
            local btnAbs = pickBtn.AbsolutePosition
            local btnSize = pickBtn.AbsoluteSize
            local ox = btnAbs.X - parentAbs.X
            local oy = btnAbs.Y - parentAbs.Y + btnSize.Y + 2
            list.Position = UDim2.fromOffset(ox, oy)
            list.Size = UDim2.fromOffset(math.max(btnSize.X, 160), list.Size.Y.Offset)
        end

        local function closeList()
            open = false
            list.Visible = false
            if self._ui._openDropdown == closeList then
                self._ui._openDropdown = nil
            end
        end

        local listLayout = Instance.new("UIListLayout")
        listLayout.Padding = UDim.new(0, 0)
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Parent = list

        local function setListItems(items)
            for _, c in ipairs(list:GetChildren()) do
                if c:IsA("TextButton") then
                    c:Destroy()
                end
            end
            values = items or {}
            if not table.find(values, selected) and values[1] then
                selected = values[1]
                pickBtn.Text = tostring(selected)
            end
            local h = 0
            for _, v in ipairs(values) do
                local opt = Instance.new("TextButton")
                opt.AutoButtonColor = false
                opt.BackgroundColor3 = BG_CARD_HOVER
                opt.BackgroundTransparency = 1
                opt.Size = UDim2.new(1, 0, 0, 22)
                opt.Font = Enum.Font.Gotham
                opt.TextSize = 11
                opt.TextColor3 = Color3.new(1, 1, 1)
                opt.Text = tostring(v)
                opt.ZIndex = 202
                opt.Parent = list
                opt.MouseButton1Click:Connect(function()
                    selected = v
                    pickBtn.Text = tostring(v)
                    closeList()
                    pcall(callback, v)
                end)
                h += 22
            end
            list.CanvasSize = UDim2.new(0, 0, 0, h)
            list.Size = UDim2.fromOffset(math.max(pickBtn.AbsoluteSize.X, 160), math.min(h, 180))
        end

        setListItems(values)

        pickBtn.MouseButton1Click:Connect(function()
            if open then
                closeList()
                return
            end
            if self._ui._openDropdown and self._ui._openDropdown ~= closeList then
                self._ui._openDropdown()
            end
            open = true
            positionList()
            list.Visible = #values > 0
            if #values == 0 then
                list.Visible = false
                open = false
            end
            self._ui._openDropdown = closeList
        end)

        tab:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
            if open then
                closeList()
            end
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Set = function(_, v)
                selected = v
                pickBtn.Text = tostring(v)
            end,
            Get = function()
                return selected
            end,
            SetValues = function(_, items)
                setListItems(items)
            end,
        }
    end

    function api:Keybind(text, defaultKey, callback)
        local keyName = tostring(defaultKey or "None")
        if typeof(defaultKey) == "EnumItem" then
            keyName = defaultKey.Name
        end
        if keyName == "" or keyName == "Unknown" then
            keyName = "None"
        end
        local listening = false

        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.55, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local btn = Instance.new("TextButton")
        btn.AutoButtonColor = false
        btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        btn.Position = UDim2.new(1, -148, 0.5, -12)
        btn.Size = UDim2.new(0, 136, 0, 24)
        btn.Font = Enum.Font.GothamMedium
        btn.TextSize = 12
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.Text = keyName
        btn.Parent = row
        corner(btn, 5)

        local function setKey(name, fire)
            keyName = name or "None"
            btn.Text = keyName
            btn.TextColor3 = Color3.new(1, 1, 1)
            listening = false
            if fire then
                pcall(callback, keyName)
            end
        end

        btn.MouseButton1Click:Connect(function()
            if listening then
                setKey("None", true)
                return
            end
            listening = true
            btn.Text = "…"
            btn.TextColor3 = self._ui.accent
        end)

        UserInputService.InputBegan:Connect(function(input, gp)
            if not listening then
                return
            end
            if input.UserInputType == Enum.UserInputType.Keyboard then
                if input.KeyCode == Enum.KeyCode.Escape then
                    setKey("None", true)
                    return
                end
                setKey(input.KeyCode.Name, true)
            elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
                setKey("MouseButton2", true)
            elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
                setKey("MouseButton3", true)
            end
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Get = function()
                return keyName
            end,
            Set = function(_, name)
                setKey(tostring(name or "None"), false)
            end,
        }
    end

    function api:Fold(title, defaultOpen)
        local open = defaultOpen == true
        local wrap = Instance.new("Frame")
        wrap.Name = "Fold"
        wrap.BackgroundTransparency = 1
        wrap.Size = UDim2.new(1, -4, 0, 36)
        wrap.ClipsDescendants = true
        wrap.Parent = self._mount

        local header = Instance.new("TextButton")
        header.AutoButtonColor = false
        header.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        header.Size = UDim2.new(1, 0, 0, 34)
        header.Text = ""
        header.Parent = wrap
        corner(header, 5)

        local chevron = Instance.new("TextLabel")
        chevron.BackgroundTransparency = 1
        chevron.Position = UDim2.fromOffset(10, 0)
        chevron.Size = UDim2.new(0, 18, 1, 0)
        chevron.Font = Enum.Font.GothamBold
        chevron.TextSize = 12
        chevron.TextColor3 = self._ui.accent
        chevron.Text = open and "▾" or "▸"
        chevron.Parent = header

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.fromOffset(30, 0)
        ttl.Size = UDim2.new(1, -40, 1, 0)
        ttl.Font = Enum.Font.GothamMedium
        ttl.TextSize = 13
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.fromRGB(220, 220, 220)
        ttl.Text = tostring(title or "More")
        ttl.Parent = header

        local body = Instance.new("Frame")
        body.Name = "Body"
        body.BackgroundTransparency = 1
        body.Position = UDim2.fromOffset(0, 36)
        body.Size = UDim2.new(1, 0, 0, 0)
        body.Visible = open
        body.Parent = wrap

        local bodyLayout = Instance.new("UIListLayout")
        bodyLayout.Padding = UDim.new(0, 6)
        bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
        bodyLayout.Parent = body

        local function syncSize()
            local h = open and bodyLayout.AbsoluteContentSize.Y or 0
            body.Size = UDim2.new(1, 0, 0, h)
            body.Visible = open
            wrap.Size = UDim2.new(1, -4, 0, 36 + (open and (h + 2) or 0))
            chevron.Text = open and "▾" or "▸"
            self._ui:_refreshCanvas(tab)
        end

        bodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            if open then
                syncSize()
            end
        end)

        header.MouseButton1Click:Connect(function()
            open = not open
            syncSize()
        end)

        self._ui:_refreshCanvas(tab)
        return setmetatable({
            _scroll = tab,
            _ui = self._ui,
            _mount = body,
            _wrap = wrap,
            _sync = syncSize,
        }, { __index = api })
    end

    function api:Textbox(text, default, callback)
        local row = Instance.new("Frame")
        row.BackgroundColor3 = BG_CARD
        row.Size = UDim2.new(1, -4, 0, 42)
        row.Parent = self._mount
        corner(row, 5)

        local ttl = Instance.new("TextLabel")
        ttl.BackgroundTransparency = 1
        ttl.Position = UDim2.new(0, 12, 0, 0)
        ttl.Size = UDim2.new(0.45, 0, 1, 0)
        ttl.Font = Enum.Font.Gotham
        ttl.TextSize = 14
        ttl.TextXAlignment = Enum.TextXAlignment.Left
        ttl.TextColor3 = Color3.new(1, 1, 1)
        ttl.Text = text
        ttl.Parent = row

        local box = Instance.new("TextBox")
        box.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
        box.Position = UDim2.new(1, -148, 0.5, -12)
        box.Size = UDim2.new(0, 136, 0, 24)
        box.Font = Enum.Font.Gotham
        box.TextSize = 12
        box.TextColor3 = Color3.new(1, 1, 1)
        box.Text = tostring(default or "")
        box.ClearTextOnFocus = false
        box.Parent = row
        corner(box, 5)

        -- Always sync — previously only fired when Enter was pressed, so Save never saw typed names.
        box.FocusLost:Connect(function()
            pcall(callback, box.Text)
        end)
        box:GetPropertyChangedSignal("Text"):Connect(function()
            pcall(callback, box.Text)
        end)

        self._ui:_refreshCanvas(tab)
        return {
            Get = function()
                return box.Text
            end,
            Set = function(_, v)
                box.Text = tostring(v or "")
                pcall(callback, box.Text)
            end,
        }
    end

    return api
end

function VapeV3:notify(title, desc)
    local hold = Instance.new("TextButton")
    hold.BackgroundTransparency = 1
    hold.Size = UDim2.fromScale(1, 1)
    hold.Text = ""
    hold.ZIndex = 100
    hold.Parent = self.toastParent or self.screenGui

    local frame = Instance.new("Frame")
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.new(0.5, 0, 0.5, 0)
    frame.Size = UDim2.fromOffset(320, 0)
    frame.BackgroundColor3 = BG_CARD
    frame.Parent = hold
    corner(frame, 6)

    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Position = UDim2.new(0, 14, 0, 12)
    t.Size = UDim2.new(1, -28, 0, 20)
    t.Font = Enum.Font.GothamSemibold
    t.TextSize = 14
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextColor3 = Color3.new(1, 1, 1)
    t.Text = title
    t.Parent = frame

    local d = Instance.new("TextLabel")
    d.BackgroundTransparency = 1
    d.Position = UDim2.new(0, 14, 0, 34)
    d.Size = UDim2.new(1, -28, 0, 40)
    d.Font = Enum.Font.Gotham
    d.TextSize = 13
    d.TextWrapped = true
    d.TextXAlignment = Enum.TextXAlignment.Left
    d.TextYAlignment = Enum.TextYAlignment.Top
    d.TextColor3 = TEXT_DIM
    d.Text = desc
    d.Parent = frame

    TweenService:Create(frame, TWEEN_OPEN, { Size = UDim2.fromOffset(320, 120) }):Play()
    task.delay(4, function()
        if hold.Parent then
            hold:Destroy()
        end
    end)
    hold.MouseButton1Click:Connect(function()
        hold:Destroy()
    end)
end

function VapeV3:destroy()
    self._destroyed = true
    self.visible = false
    if self._inputConn then
        self._inputConn:Disconnect()
        self._inputConn = nil
    end
    if self._openDropdown then
        pcall(self._openDropdown)
        self._openDropdown = nil
    end
    local teardown = self._guiTeardown
    if teardown then
        pcall(teardown, self.guiHost)
        return
    end
    if self.main then
        pcall(function()
            self.main:Destroy()
        end)
        self.main = nil
    end
    if self.guiHost and self.guiHost.layerRoot then
        pcall(function()
            self.guiHost.layerRoot:Destroy()
        end)
    elseif self._ownsScreenGui and self.screenGui then
        pcall(function()
            self.screenGui:Destroy()
        end)
        self.screenGui = nil
    end
end

return VapeV3