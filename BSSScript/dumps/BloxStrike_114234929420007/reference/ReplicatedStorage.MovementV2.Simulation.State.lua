-- ReplicatedStorage.MovementV2.Simulation.State
-- Decompiled with Potassium's decompiler.

require(script.Parent.Parent.Types);
local Config = require(script.Parent.Config);
local u1 = {
    NeverLandedTicks = 255,
    CanonicalFields = table.freeze({ "Position", "Velocity", "LookYaw", "VerticalLook", "BaseMoveSpeed", "MovementMode", "Stance", "OnGround", "GroundNormal", "WallNormal", "GroundSurfaceFriction", "DuckAmount", "DuckTimeMsecs", "IsDucking", "DuckSpeed", "DuckCooldownSeconds", "Stamina", "LastJumpCommandNumber", "PreviousButtons", "JumpBufferTicksRemaining", "JumpHullActive", "StuckStepTicks", "WeaponMoveSpeed", "WeaponScopedMoveSpeed", "VelocityModifier", "MovementTick", "SlideTicks", "SlideCancelHeld", "LandAgeTicks", "LandVelocity", "JumpArc", "DuckedFlag", "ZRemainder" })
};

local function fieldBit(p2: number) -- Line: 52
    local v3 = math.min(p2, 32) - 1;

    return bit32.lshift(1, v3);
end;

function u1.fieldMask(p4: string) -- Line: 56
    -- upvalues: u1 (copy)
    local table_find_ret = table.find(u1.CanonicalFields, p4);
    local v5 = `unknown canonical MovementState field {p4}`;
    assert(table_find_ret ~= nil, v5);
    local v6 = math.min(table_find_ret, 32) - 1;

    return bit32.lshift(1, v6);
end;

function u1.canonicalMismatch(p7, p8) -- Line: 63
    -- upvalues: u1 (copy)
    local v9 = 0;
    local v10 = 0;

    for i, v in u1.CanonicalFields do
        if p7[v] ~= p8[v] then
            v9 = v9 + 1;
            local v11 = math.min(i, 32) - 1;
            local bit32_lshift_ret = bit32.lshift(1, v11);
            v10 = bit32.bor(v10, bit32_lshift_ret);
        end;
    end;

    return v9, v10;
end;

function u1.mismatchLabel(p12: number) -- Line: 74
    -- upvalues: u1 (copy)
    if p12 == 0 then
        return "none";
    end;

    local v13 = {};

    for i, v in u1.CanonicalFields do
        local v14 = math.min(i, 32) - 1;
        local bit32_lshift_ret = bit32.lshift(1, v14);

        if bit32.band(p12, bit32_lshift_ret) ~= 0 then
            v13[#v13 + 1] = v;
        end;
    end;

    if #v13 == 0 then
        return string.format("unknown(0x%X)", p12);
    end;

    return table.concat(v13, ",");
end;

function u1.new(p15: vector, p16: number?, p17: number?, p18: number?, p19: number?, p20: number?) -- Line: 87
    -- upvalues: Config (copy), u1 (copy)
    local v21 = p19 or Config.Default.DefaultBaseMoveSpeed;

    return {
        Position = p15,
        Velocity = Vector3.new(0, 0, 0),
        LookYaw = p17 or 0,
        VerticalLook = p18 or 0,
        BaseMoveSpeed = p16 or Config.Default.DefaultBaseMoveSpeed,
        WeaponMoveSpeed = v21,
        WeaponScopedMoveSpeed = p20 or v21,
        VelocityModifier = 1,
        MovementTick = 0,
        MovementMode = "Walking",
        Stance = "Standing",
        OnGround = false,
        GroundNormal = Vector3.new(0, 1, 0),
        WallNormal = Vector3.new(0, 0, 0),
        GroundSurfaceFriction = 1,
        DuckAmount = 0,
        DuckTimeMsecs = 0,
        IsDucking = false,
        DuckSpeed = 8,
        DuckCooldownSeconds = 0,
        Stamina = 100,
        LastJumpCommandNumber = 4294967295,
        PreviousButtons = 0,
        JumpBufferTicksRemaining = 0,
        JumpHullActive = false,
        StuckStepTicks = 0,
        SlideTicks = 0,
        SlideCancelHeld = false,
        LandAgeTicks = u1.NeverLandedTicks,
        LandVelocity = Vector3.new(0, 0, 0),
        JumpArc = false,
        DuckedFlag = false,
        ZRemainder = 0
    };
end;

function u1.clone(p22) -- Line: 133
    return {
        Position = p22.Position,
        Velocity = p22.Velocity,
        LookYaw = p22.LookYaw,
        VerticalLook = p22.VerticalLook,
        BaseMoveSpeed = p22.BaseMoveSpeed,
        WeaponMoveSpeed = p22.WeaponMoveSpeed,
        WeaponScopedMoveSpeed = p22.WeaponScopedMoveSpeed,
        VelocityModifier = p22.VelocityModifier,
        MovementTick = p22.MovementTick,
        MovementMode = p22.MovementMode,
        Stance = p22.Stance,
        OnGround = p22.OnGround,
        GroundNormal = p22.GroundNormal,
        WallNormal = p22.WallNormal,
        GroundSurfaceFriction = p22.GroundSurfaceFriction,
        DuckAmount = p22.DuckAmount,
        DuckTimeMsecs = p22.DuckTimeMsecs,
        IsDucking = p22.IsDucking,
        DuckSpeed = p22.DuckSpeed,
        DuckCooldownSeconds = p22.DuckCooldownSeconds,
        Stamina = p22.Stamina,
        LastJumpCommandNumber = p22.LastJumpCommandNumber,
        PreviousButtons = p22.PreviousButtons,
        JumpBufferTicksRemaining = p22.JumpBufferTicksRemaining,
        JumpHullActive = p22.JumpHullActive,
        StuckStepTicks = p22.StuckStepTicks,
        SlideTicks = p22.SlideTicks,
        SlideCancelHeld = p22.SlideCancelHeld,
        LandAgeTicks = p22.LandAgeTicks,
        LandVelocity = p22.LandVelocity,
        JumpArc = p22.JumpArc,
        DuckedFlag = p22.DuckedFlag,
        ZRemainder = p22.ZRemainder
    };
end;

function u1.cloneInto(p23, p24) -- Line: 172
    table.clear(p23);
    p23.Position = p24.Position;
    p23.Velocity = p24.Velocity;
    p23.LookYaw = p24.LookYaw;
    p23.VerticalLook = p24.VerticalLook;
    p23.BaseMoveSpeed = p24.BaseMoveSpeed;
    p23.WeaponMoveSpeed = p24.WeaponMoveSpeed;
    p23.WeaponScopedMoveSpeed = p24.WeaponScopedMoveSpeed;
    p23.VelocityModifier = p24.VelocityModifier;
    p23.MovementTick = p24.MovementTick;
    p23.MovementMode = p24.MovementMode;
    p23.Stance = p24.Stance;
    p23.OnGround = p24.OnGround;
    p23.GroundNormal = p24.GroundNormal;
    p23.WallNormal = p24.WallNormal;
    p23.GroundSurfaceFriction = p24.GroundSurfaceFriction;
    p23.DuckAmount = p24.DuckAmount;
    p23.DuckTimeMsecs = p24.DuckTimeMsecs;
    p23.IsDucking = p24.IsDucking;
    p23.DuckSpeed = p24.DuckSpeed;
    p23.DuckCooldownSeconds = p24.DuckCooldownSeconds;
    p23.Stamina = p24.Stamina;
    p23.LastJumpCommandNumber = p24.LastJumpCommandNumber;
    p23.PreviousButtons = p24.PreviousButtons;
    p23.JumpBufferTicksRemaining = p24.JumpBufferTicksRemaining;
    p23.JumpHullActive = p24.JumpHullActive;
    p23.StuckStepTicks = p24.StuckStepTicks;
    p23.SlideTicks = p24.SlideTicks;
    p23.SlideCancelHeld = p24.SlideCancelHeld;
    p23.LandAgeTicks = p24.LandAgeTicks;
    p23.LandVelocity = p24.LandVelocity;
    p23.JumpArc = p24.JumpArc;
    p23.DuckedFlag = p24.DuckedFlag;
    p23.ZRemainder = p24.ZRemainder;

    return p23;
end;

function u1.noneSupport() -- Line: 210
    return {
        Kind = 0,
        SourceId = 0,
        Anchor = Vector3.new(0, 0, 0),
        Velocity = Vector3.new(0, 0, 0)
    };
end;

function u1.cloneSupport(p25) -- Line: 219
    return {
        Kind = p25.Kind,
        SourceId = p25.SourceId,
        Anchor = p25.Anchor,
        Velocity = p25.Velocity
    };
end;

return table.freeze(u1);