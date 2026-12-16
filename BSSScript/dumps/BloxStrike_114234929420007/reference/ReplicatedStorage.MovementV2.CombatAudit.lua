-- ReplicatedStorage.MovementV2.CombatAudit
-- Decompiled with Potassium's decompiler.

local RunService = game:GetService("RunService");
local HttpService = game:GetService("HttpService");
local v1 = {};

local function folder(p2: userdata) -- Line: 7
    -- upvalues: RunService (copy)
    if not RunService:IsStudio() then
        return nil;
    end;

    local v3;

    if RunService:IsServer() then
        v3 = game:GetService("ServerStorage");
    else
        v3 = p2;
    end;

    local CombatAudit = v3:FindFirstChild("CombatAudit");

    if not CombatAudit then
        CombatAudit = Instance.new("Folder");
        CombatAudit.Name = "CombatAudit";
        CombatAudit:SetAttribute("CaptureEnabled", true);
        CombatAudit:SetAttribute("Limit", 1000);
        CombatAudit:SetAttribute("Dropped", 0);
        CombatAudit.Parent = v3;
    end;

    if CombatAudit:GetAttribute("CaptureEnabled") == false then
        return nil;
    end;

    local v4 = CombatAudit:FindFirstChild((tostring(p2.UserId)));

    if not v4 then
        v4 = Instance.new("Folder");
        v4.Name = tostring(p2.UserId);
        v4.Parent = CombatAudit;
    end;

    return v4;
end;

function v1.Vector(p5) -- Line: 24
    return typeof(p5) == "Vector3" and { p5.X, p5.Y, p5.Z } or nil;
end;

function v1.Casts(p6) -- Line: 28
    local v7 = {};

    for _, v in p6 do
        local v8 = {};
        local Origin = v.Origin;
        v8.Origin = typeof(Origin) == "Vector3" and { Origin.X, Origin.Y, Origin.Z } or nil;
        local Direction = v.Direction;
        v8.Direction = typeof(Direction) == "Vector3" and { Direction.X, Direction.Y, Direction.Z } or nil;
        v8.Hits = {};

        for _, v2 in v.Hits or {} do
            local Instance2 = v2.Instance;
            local v9 = v2;
            local v10 = Instance2;

            while Instance2 and (Instance2 ~= workspace and not (Instance2:IsA("Model") and (Instance2:FindFirstChild("Humanoid") or (Instance2:GetAttribute("CharacterGeneration") or Instance2:GetAttribute("CombatantId"))))) do
                Instance2 = Instance2.Parent;
            end;

            local v11 = Instance2 and Instance2:IsA("Model") and game.Players:GetPlayerFromCharacter(Instance2);
            local Hits = v8.Hits;
            local v12 = {};
            local v13;

            if v10 then
                v13 = v10:GetFullName();
            else
                v13 = v10;
            end;

            v12.Part = v13;

            if v10 then
                v10 = v10.Name;
            end;

            v12.PartName = v10;
            local Position = v9.Position;
            v12.Position = typeof(Position) == "Vector3" and { Position.X, Position.Y, Position.Z } or nil;
            local Normal = v9.Normal;
            v12.Normal = typeof(Normal) == "Vector3" and { Normal.X, Normal.Y, Normal.Z } or nil;
            v12.Exit = v9.Exit == true;
            v12.Material = tostring(v9.Material);
            v12.Distance = v9.Distance;
            local v14;

            if Instance2 and Instance2 ~= workspace then
                v14 = Instance2.Name or nil;
            else
                v14 = nil;
            end;

            v12.Target = v14;
            v12.TargetUserId = v11 and v11.UserId or nil;
            local v15;

            if Instance2 then
                v15 = Instance2:GetAttribute("CharacterGeneration");
            else
                v15 = Instance2;
            end;

            v12.TargetGeneration = v15;

            if Instance2 then
                Instance2 = Instance2:GetAttribute("CombatantId");
            end;

            v12.CombatantId = Instance2;
            table.insert(Hits, v12);
        end;

        table.insert(v7, v8);
    end;

    return v7;
end;

local function update(p16, p17, p18, p19, p20, p21) -- Line: 54
    -- upvalues: folder (copy), HttpService (copy)
    local v22 = folder(p16);

    if not v22 then
        return;
    end;

    local v23 = tostring(p18) .. ":" .. tostring(p17) .. ":" .. tostring(p19);
    local v24 = v22:FindFirstChild(v23);
    local v25;

    if v24 then
        v25 = HttpService:JSONDecode(v24.Value);
    else
        local Children = v22:GetChildren();

        if #Children >= 1000 then
            table.sort(Children, function(p26, p27) -- Line: 63
                return (p26:GetAttribute("At") or 0) < (p27:GetAttribute("At") or 0);
            end);
            Children[1]:Destroy();
            local Parent = v22.Parent;
            Parent:SetAttribute("Dropped", (Parent:GetAttribute("Dropped") or 0) + 1);
        end;

        v24 = Instance.new("StringValue");
        v24.Name = v23;
        v24:SetAttribute("At", workspace:GetServerTimeNow());
        v25 = {
            Identifier = p17,
            Generation = p18,
            Sequence = p19,
            UserId = p16.UserId,
            Events = {}
        };
    end;

    if #v25.Events < 32 then
        local Events = v25.Events;
        local v28 = {
            Kind = p20,
            At = workspace:GetServerTimeNow(),
            Data = p21
        };
        table.insert(Events, v28);
    end;

    v24.Value = HttpService:JSONEncode(v25);
    v24.Parent = v22;
end;

function v1.Record(p29, p30, p31, p32, p33, p34) -- Line: 76
    -- upvalues: RunService (copy), update (copy)
    if not RunService:IsStudio() then
        return;
    end;

    local success, result = pcall(update, p29, p30, p31, p32, p33, p34);

    if not success then
        warn("[CombatAudit] " .. tostring(result));
    end;
end;

return table.freeze(v1);