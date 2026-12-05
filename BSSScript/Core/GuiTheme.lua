local GuiTheme = {}

GuiTheme.Colors = {
    bg = Color3.fromRGB(14, 12, 20),
    panel = Color3.fromRGB(24, 20, 32),
    panelHi = Color3.fromRGB(32, 26, 44),
    stroke = Color3.fromRGB(255, 186, 72),
    strokeSoft = Color3.fromRGB(90, 78, 110),
    text = Color3.fromRGB(248, 242, 230),
    textDim = Color3.fromRGB(180, 168, 155),
    honey = Color3.fromRGB(255, 196, 64),
    pollen = Color3.fromRGB(140, 210, 255),
    mint = Color3.fromRGB(120, 230, 170),
    danger = Color3.fromRGB(255, 95, 95),
}

function GuiTheme.applyPanel(frame, opts)
    opts = opts or {}
    frame.BackgroundColor3 = opts.bg or GuiTheme.Colors.panel
    frame.BorderSizePixel = 0
    frame.BackgroundTransparency = opts.transparency or 0.08

    local corner = frame:FindFirstChild("_HL_Corner")
    if not corner then
        corner = Instance.new("UICorner")
        corner.Name = "_HL_Corner"
        corner.Parent = frame
    end
    corner.CornerRadius = UDim.new(0, opts.radius or 10)

    local stroke = frame:FindFirstChild("_HL_Stroke")
    if opts.stroke ~= false then
        if not stroke then
            stroke = Instance.new("UIStroke")
            stroke.Name = "_HL_Stroke"
            stroke.Parent = frame
        end
        stroke.Color = opts.strokeColor or GuiTheme.Colors.strokeSoft
        stroke.Thickness = opts.strokeThickness or 1.2
        stroke.Transparency = opts.strokeTransparency or 0.35
    elseif stroke then
        stroke:Destroy()
    end

    local grad = frame:FindFirstChild("_HL_Gradient")
    if opts.gradient then
        if not grad then
            grad = Instance.new("UIGradient")
            grad.Name = "_HL_Gradient"
            grad.Parent = frame
        end
        grad.Color = opts.gradient
        grad.Rotation = opts.gradientRotation or 35
    elseif grad then
        grad:Destroy()
    end

    return frame
end

function GuiTheme.makeLabel(parent, props)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Font = props.font or Enum.Font.GothamMedium
    label.TextSize = props.textSize or 14
    label.TextColor3 = props.color or GuiTheme.Colors.text
    label.TextXAlignment = props.align or Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Text = props.text or ""
    label.Size = props.size or UDim2.new(1, 0, 0, 18)
    label.Position = props.position or UDim2.new()
    label.Parent = parent
    if props.stroke then
        label.TextStrokeTransparency = 0.65
        label.TextStrokeColor3 = Color3.new(0, 0, 0)
    end
    return label
end

function GuiTheme.formatNumber(n)
    n = tonumber(n) or 0
    if n >= 1e9 then
        return string.format("%.2fB", n / 1e9)
    end
    if n >= 1e6 then
        return string.format("%.2fM", n / 1e6)
    end
    if n >= 1e4 then
        return string.format("%.1fK", n / 1e3)
    end
    return tostring(math.floor(n + 0.5))
end

return GuiTheme