-- ReplicatedStorage.MovementV2.ShotReportClient
-- Decompiled with Potassium's decompiler.

local ReplicatedStorage = game:GetService("ReplicatedStorage");
local HttpService = game:GetService("HttpService");
local u1 = {};
local u2 = {};
local u3 = {};
local u4 = (-1 / 0);
local u5 = 0;

local function key(p6, p7, p8) -- Line: 10
    return tostring(p7) .. ":" .. tostring(p6) .. ":" .. tostring(p8);
end;

function u1.Compare(p9, p10) -- Line: 13
    if p10.Rejected then
        return "SERVER_REJECTED";
    end;

    local v11 = {};

    for _, v in p9 do
        if not v11[v.Target] then
            v11[v.Target] = true;
            local v12 = v;
            local v13 = false;
            local v14 = false;

            for _, v2 in p10.Hits or {} do
                if v2.Target == v12.Target and v2.Damage > 0 then
                    v13 = true;

                    if v2.Part == v12.Part then
                        v14 = true;
                    end;
                end;
            end;

            if not v13 then
                return "PREDICTED_CONTACT_NO_DAMAGE";
            end;

            if not v14 then
                return "HIT_PART_DIFFERENCE";
            end;
        end;
    end;

    for _, v in p10.Hits or {} do
        if v.Damage > 0 then
            local v15 = v;
            local v16 = false;

            for _, v2 in p9 do
                if v2.Target == v15.Target then
                    v16 = true;
                    break;
                end;
            end;

            if not v16 then
                return "SERVER_DAMAGE_WITHOUT_PREDICTED_CONTACT";
            end;
        end;
    end;

    return nil;
end;

local function emit(p17, p18, p19) -- Line: 43
    -- upvalues: u4 (ref), u5 (ref), HttpService (copy)
    if os.clock() - u4 < 2 then
        u5 = u5 + 1;

        return;
    end;

    u4 = os.clock();
    local l_warn = warn;
    local v20 = {
        Version = 1,
        Note = "Diagnostic discrepancy, not proof of a lost valid hit.",
        Kind = p17,
        Place = game.PlaceId,
        Job = game.JobId,
        Shot = p18.Key,
        Weapon = p18.Weapon,
        ShotTime = p18.ShotTime
    };
    local v21 = (os.clock() - p18.Start) * 1000;
    v20.ResponseMs = math.floor(v21);
    v20.Predicted = p18.Hits;
    v20.PredictedRay = p18.Ray;
    v20.Server = p19;
    v20.Suppressed = u5;
    l_warn("[ShotMismatch] " .. HttpService:JSONEncode(v20));
    u5 = 0;
end;

function u1.Begin(p22, p23, p24, p25, p26, p27) -- Line: 55
    -- upvalues: ReplicatedStorage (copy), u2 (copy), u3 (copy), emit (copy)
    if workspace:GetAttribute("ShotDiagnosticsEnabled") ~= true then
        return;
    end;

    local u28 = {};

    for _, v in require(ReplicatedStorage.MovementV2.CombatAudit).Casts(p27) do
        for _, v2 in v.Hits do
            if v2.Target and (not v2.Exit and #u28 < 16) then
                table.insert(u28, {
                    Target = v2.Target,
                    Part = v2.PartName,
                    Position = v2.Position
                });
            end;
        end;
    end;

    local u29 = tostring(p23) .. ":" .. tostring(p22) .. ":" .. tostring(p24);
    local v30 = p27[1];
    local Vector = require(ReplicatedStorage.MovementV2.CombatAudit).Vector;
    local u31 = {
        Key = u29,
        Weapon = p25,
        ShotTime = p26,
        Start = os.clock(),
        Hits = u28,
        Ray = v30 and {
            Origin = Vector(v30.Origin),
            Direction = Vector(v30.Direction)
        }
    };
    u2[u29] = u31;
    table.insert(u3, {
        Key = u29,
        Record = u31
    });

    while #u3 > 128 do
        local table_remove_ret = table.remove(u3, 1);

        if u2[table_remove_ret.Key] == table_remove_ret.Record then
            u2[table_remove_ret.Key] = nil;
        end;
    end;

    task.delay(3, function() -- Line: 76
        -- upvalues: u2 (ref), u29 (copy), u31 (copy), u28 (copy), emit (ref)
        if u2[u29] == u31 and #u28 > 0 then
            u31.TimedOut = true;
            emit("NO_SERVER_RESULT_AFTER_3S", u31, {
                Status = "Unknown; late, throttled, or missing result"
            });
        end;
    end);
    task.delay(10, function() -- Line: 82
        -- upvalues: u2 (ref), u29 (copy), u31 (copy)
        if u2[u29] == u31 then
            u2[u29] = nil;
        end;
    end);
end;

local function attach(p32) -- Line: 84
    -- upvalues: u2 (copy), u1 (copy), emit (copy)
    if not p32:IsA("RemoteEvent") or p32.Name ~= "ShotDiagnosticResult" then
        return;
    end;

    p32.OnClientEvent:Connect(function(p33) -- Line: 86
        -- upvalues: u2 (ref), u1 (ref), emit (ref)
        local Identifier = p33.Identifier;
        local Sequence = p33.Sequence;
        local v34 = tostring(p33.Generation) .. ":" .. tostring(Identifier) .. ":" .. tostring(Sequence);
        local v35 = u2[v34];

        if not v35 then
            return;
        end;

        u2[v34] = nil;
        local v36 = u1.Compare(v35.Hits, p33);

        if v36 or v35.TimedOut then
            emit(v36 or "LATE_SERVER_RESULT", v35, p33);
        end;
    end);
end;

if game:GetService("RunService"):IsClient() then
    local ShotDiagnosticResult = ReplicatedStorage:FindFirstChild("ShotDiagnosticResult");

    if ShotDiagnosticResult and (ShotDiagnosticResult:IsA("RemoteEvent") and ShotDiagnosticResult.Name == "ShotDiagnosticResult") then
        ShotDiagnosticResult.OnClientEvent:Connect(function(p37) -- Line: 86
            -- upvalues: u2 (copy), u1 (copy), emit (copy)
            local Identifier = p37.Identifier;
            local Sequence = p37.Sequence;
            local v38 = tostring(p37.Generation) .. ":" .. tostring(Identifier) .. ":" .. tostring(Sequence);
            local v39 = u2[v38];

            if not v39 then
                return;
            end;

            u2[v38] = nil;
            local v40 = u1.Compare(v39.Hits, p37);

            if v40 or v39.TimedOut then
                emit(v40 or "LATE_SERVER_RESULT", v39, p37);
            end;
        end);
    end;

    ReplicatedStorage.ChildAdded:Connect(attach);
end;

return u1;