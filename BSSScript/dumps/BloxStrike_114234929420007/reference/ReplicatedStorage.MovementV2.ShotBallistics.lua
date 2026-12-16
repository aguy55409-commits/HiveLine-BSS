-- ReplicatedStorage.MovementV2.ShotBallistics
-- Decompiled with Potassium's decompiler.

local CombatEye = require(game.ReplicatedStorage.MovementV2.CombatEye);
local v1 = {};
local u2 = setmetatable({}, {
    __mode = "k"
});

local function finite(p3: number) -- Line: 11
    local v4;

    if p3 == p3 and p3 > (-1 / 0) then
        v4 = p3 < (1 / 0);
    else
        v4 = false;
    end;

    return v4;
end;

local function finitePoint(p5) -- Line: 15
    local v6;

    if typeof(p5) == "Vector3" then
        local X = p5.X;

        if X == X and X > (-1 / 0) then
            v6 = X < (1 / 0);
        else
            v6 = false;
        end;

        if v6 then
            local Y = p5.Y;

            if Y == Y and Y > (-1 / 0) then
                v6 = Y < (1 / 0);
            else
                v6 = false;
            end;

            if v6 then
                local Z = p5.Z;

                if Z == Z and Z > (-1 / 0) then
                    v6 = Z < (1 / 0);
                else
                    v6 = false;
                end;
            end;
        end;
    else
        v6 = false;
    end;

    return v6;
end;

local function finiteVector(p7) -- Line: 19
    local v8;

    if typeof(p7) == "Vector3" then
        local X = p7.X;

        if X == X and X > (-1 / 0) then
            v8 = X < (1 / 0);
        else
            v8 = false;
        end;

        if v8 then
            local Y = p7.Y;

            if Y == Y and Y > (-1 / 0) then
                v8 = Y < (1 / 0);
            else
                v8 = false;
            end;

            if v8 then
                local Z = p7.Z;

                if Z == Z and Z > (-1 / 0) then
                    v8 = Z < (1 / 0);
                else
                    v8 = false;
                end;
            end;
        end;
    else
        v8 = false;
    end;

    if v8 then
        if p7.Magnitude > 0.0001 then
            v8 = p7.Magnitude < 10000;
        else
            v8 = false;
        end;
    end;

    return v8;
end;

local function deterministicDirection(p9: vector, p10: number, p11: number, p12: number, p13: number) -- Line: 23
    local Random_new_ret = Random.new((p11 * 73856093 + p12 * 19349663 + p13 * 83492791) % 2147483647);
    local v14 = Random_new_ret:NextNumber(-3.141592653589793, 3.141592653589793);
    local v15 = math.min(p10, 69) * 0.5;
    local v16 = Random_new_ret:NextNumber(0, (math.rad(v15)));
    local Unit = p9.Unit;
    local v17 = math.abs(Unit.Y) > 0.9999 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0);

    return (CFrame.lookAlong(Vector3.new(0, 0, 0), Unit, v17) * CFrame.Angles(0, 0, v14) * CFrame.Angles(v16, 0, 0)).LookVector;
end;

local function resolveSpread(p18: any, p19: any, p20: number, p21: vector, p22: boolean, p23: boolean, p24: string?) -- Line: 33
    -- upvalues: u2 (copy)
    local FireModes = p19.FireModes;

    if FireModes then
        if p24 then
            p24 = p19.FireModes[p24];
        end;
    else
        p24 = FireModes;
    end;

    local v25 = p24 and p24.Spread or p19.Spread;

    if type(v25) ~= "table" or typeof(v25.Range) ~= "NumberRange" and type(v25.Range) ~= "table" then
        return 0;
    end;

    local Magnitude = p21.Magnitude;

    if not p22 then
        local v26;

        if p19.AimingOptions == "SniperScope" and (p19.MuzzleType == "Sniper" and (v25.Range.Min == 0 and v25.PerShot == 0)) then
            v26 = v25.MovementMultiplier == 2;
        else
            v26 = false;
        end;

        if v26 and math.abs(p21.Y) <= 3 then
            Magnitude = Vector3.new(p21.X, 0, p21.Z).Magnitude;
        else
            Magnitude = Magnitude + (tonumber(v25.JumpShotMinimum) or 100);
        end;
    end;

    local v27 = tonumber(v25.Range.Min) or 0;
    local v28 = tonumber(v25.Range.Max) or v27;

    if p19.AimingOptions == "SniperScope" and not p23 then
        local v29 = tonumber(v25.MovementMultiplier) or 1;
        v27 = v29 == 2 and 6 or (v29 == 3 and 12 or 15);
    end;

    local v30 = u2[p18];
    local v31;

    if v30 then
        local v32 = tonumber(v25.RecoverySpeed) or 1;
        local math_max_ret = math.max(v32, 0.01);
        local math_max_ret2 = math.max(p20 - v30.LastShotTime, 0);
        local v33 = 1 - math.exp(-math_max_ret * math_max_ret2);
        v31 = v30.Value + (v27 - v30.Value) * v33;
    else
        v31 = v27;
    end;

    local v34 = (Magnitude < 6.4 and 0 or Magnitude) * (tonumber(v25.MovementMultiplier) or 1);
    local math_max_ret = math.max(v28, v27);
    local math_clamp_ret = math.clamp(v31 + v34, 0, 69);
    local v35 = {};
    local v36 = v31 + (tonumber(v25.PerShot) or 0);
    v35.Value = math.clamp(v36, v27, math_max_ret);

    if v30 then
        p20 = math.max(v30.LastShotTime, p20);
    end;

    v35.LastShotTime = p20;
    u2[p18] = v35;

    return math_clamp_ret;
end;

function v1.BuildShotRays(p37: any, p38: userdata, p39: any, p40: number, p41: number, p42: vector, p43: vector, p44: vector?, p45: number, p46: boolean, p47: vector?, p48: string?, p49: boolean?) -- Line: 77
    -- upvalues: CombatEye (copy), resolveSpread (copy), deterministicDirection (copy)
    local v50;

    if typeof(p42) == "Vector3" then
        local X = p42.X;

        if X == X and X > (-1 / 0) then
            v50 = X < (1 / 0);
        else
            v50 = false;
        end;

        if v50 then
            local Y = p42.Y;

            if Y == Y and Y > (-1 / 0) then
                v50 = Y < (1 / 0);
            else
                v50 = false;
            end;

            if v50 then
                local Z = p42.Z;

                if Z == Z and Z > (-1 / 0) then
                    v50 = Z < (1 / 0);
                else
                    v50 = false;
                end;
            end;
        end;
    else
        v50 = false;
    end;

    if v50 then
        if p42.Magnitude > 0.0001 then
            v50 = p42.Magnitude < 10000;
        else
            v50 = false;
        end;
    end;

    if v50 then
        local v51;

        if typeof(p43) == "Vector3" then
            local X = p43.X;

            if X == X and X > (-1 / 0) then
                v51 = X < (1 / 0);
            else
                v51 = false;
            end;

            if v51 then
                local Y = p43.Y;

                if Y == Y and Y > (-1 / 0) then
                    v51 = Y < (1 / 0);
                else
                    v51 = false;
                end;

                if v51 then
                    local Z = p43.Z;

                    if Z == Z and Z > (-1 / 0) then
                        v51 = Z < (1 / 0);
                    else
                        v51 = false;
                    end;
                end;
            end;
        else
            v51 = false;
        end;

        if v51 then
            local v52 = p47 or CombatEye.Position(p43, 0);
            local v53;

            if typeof(v52) == "Vector3" then
                local X = v52.X;

                if X == X and X > (-1 / 0) then
                    v53 = X < (1 / 0);
                else
                    v53 = false;
                end;

                if v53 then
                    local Y = v52.Y;

                    if Y == Y and Y > (-1 / 0) then
                        v53 = Y < (1 / 0);
                    else
                        v53 = false;
                    end;

                    if v53 then
                        local Z = v52.Z;

                        if Z == Z and Z > (-1 / 0) then
                            v53 = Z < (1 / 0);
                        else
                            v53 = false;
                        end;
                    end;
                end;
            else
                v53 = false;
            end;

            if not v53 then
                return nil;
            end;

            local v54 = resolveSpread(p37, p39, p41, p44 or Vector3.new(0, 0, 0), p49 ~= false, p46, p48);
            local table_create_ret = table.create(p45);

            for i = 1, p45 do
                table_create_ret[i] = {
                    Origin = v52,
                    Direction = deterministicDirection(p42, v54, p38.UserId, p40, i)
                };
                local _ = i;
            end;

            return table_create_ret;
        end;
    end;

    return nil;
end;

function v1.Reset(p55) -- Line: 108
    -- upvalues: u2 (copy)
    u2[p55] = nil;
end;

return table.freeze(v1);