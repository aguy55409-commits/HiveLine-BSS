-- ReplicatedStorage.MovementV2.Simulation
-- Decompiled with Potassium's decompiler.

local Buttons = require(script.Parent.Buttons);
local Serial = require(script.Parent.Serial);
local DamageTag = require(script.Parent.DamageTag);
local Enums = require(script.Parent.Enums);
require(script.Parent.Types);
local script_Config = require(script.Config);
local script_DeterminismTrace = require(script.DeterminismTrace);
local script_PlayerContacts = require(script.PlayerContacts);
require(script.PlayerHullClearance);
local script_PlayerSupportQuery = require(script.PlayerSupportQuery);
local script_ProvenCollisionAdapter = require(script.ProvenCollisionAdapter);
local script_ProvenSimulator = require(script.ProvenSimulator);
local script_Solver = require(script.Solver);
local script_State = require(script.State);
local script_Types = require(script.Types);
local v1 = {};

local function activeSupportVelocity(p2, p3) -- Line: 31
    -- upvalues: Enums (copy)
    if p2.Kind == 0 or p2.SourceId == 0 then
        return Vector3.new(0, 0, 0);
    end;

    local v4;

    if p3 == nil or (p3.Kind ~= p2.Kind or p3.SourceId ~= p2.SourceId) then
        v4 = p2.Velocity;
    else
        v4 = p3.Velocity;
    end;

    if p2.Kind == Enums.SupportKind.Player then
        return Vector3.new(v4.X, 0, v4.Z);
    end;

    return v4;
end;

local function applySupportCarry(p5: any, p6: any, p7: any, p8: any, p9: any, p10: number) -- Line: 44
    -- upvalues: Enums (copy), script_Solver (copy)
    if not (p5.OnGround and (p6.Kind ~= 0 and (p6.SourceId ~= 0 and (p7 ~= nil and (p7.Kind == p6.Kind and (p7.SourceId == p6.SourceId and p7.Delta.Magnitude > p9.PlaneEpsilon)))))) then
        return false, false, Vector3.new(0, 0, 0);
    end;

    local Delta = p7.Delta;

    if p6.Kind == Enums.SupportKind.Mover then
        local Velocity = p7.Velocity;
        Delta = Delta - Vector3.new(Velocity.X, 0, Velocity.Z) * p10;
    end;

    local v11 = script_Solver.slideDisplacement(p5.Position, Delta, p5.Stance, p8, p6, 1, 1, p9);
    p5.Position = v11.Position;

    return v11.Blocked, v11.StartSolid, v11.WallNormal;
end;

local u12 = {
    SourceId = 0,
    Anchor = Vector3.new(0, 0, 0),
    Velocity = Vector3.new(0, 0, 0),
    Kind = Enums.SupportKind.Mover
};

local function applyMoverPush(p13, p14, p15, p16) -- Line: 87
    -- upvalues: Enums (copy), u12 (copy), script_Solver (copy)
    local FindMoverPush = p15.FindMoverPush;
    local PenetratesMover = p15.PenetratesMover;

    if FindMoverPush == nil or PenetratesMover == nil then
        return nil;
    end;

    local v17 = 0;
    local v18 = nil;

    while true do
        local v19;
        v17, v19 = FindMoverPush(p15, p13.Position, p13.Stance, v17, 0.01);

        if v17 == nil then
            break;
        end;

        if p14.Kind ~= Enums.SupportKind.Mover or p14.SourceId ~= v17 then
            u12.SourceId = v17;
            local v20 = script_Solver.slideDisplacement(p13.Position, v19, p13.Stance, p15, u12, 1, 1, p16);

            if PenetratesMover(p15, v17, v20.Position, p13.Stance) then
                v18 = v18 or v17;
            else
                p13.Position = v20.Position;
            end;
        end;
    end;

    return v18;
end;

local u21 = {};
local u22 = {};
local u23 = {};

local function toProvenState(p24: any, p25: vector, p26: any, p27: any) -- Line: 136
    -- upvalues: Enums (copy), Buttons (copy)
    local v28;

    if p24.OnGround then
        v28 = p24.Velocity + p25;
    else
        v28 = p24.Velocity;
    end;

    local v29 = p27 or {};

    if p27 then
        table.clear(p27);
    end;

    v29.Position = p24.Position;
    v29.Velocity = v28;
    v29.OnGround = p24.OnGround;
    v29.GroundSupportIsDynamicPlayer = p24.OnGround and p26.Kind == Enums.SupportKind.Player;
    v29.GroundNormal = p24.GroundNormal;
    v29.GroundSurfaceFriction = p24.GroundSurfaceFriction;
    v29.WallNormal = p24.WallNormal;
    v29.DuckAmount = p24.DuckAmount;
    v29.DuckTimeMsecs = p24.DuckTimeMsecs;
    v29.IsDucking = p24.IsDucking;
    v29.DuckHeld = Buttons.has(p24.PreviousButtons, Buttons.Duck);
    v29.DuckFatigueLevel = p24.DuckSpeed * 10;
    v29.DuckFatigueTimerMsecs = p24.DuckCooldownSeconds * 1000;
    v29.MovementType = p24.MovementMode;
    v29.Stamina = p24.Stamina;
    v29.LastJumpTick = p24.LastJumpCommandNumber == 4294967295 and -1024 or p24.LastJumpCommandNumber;
    v29.JumpHeld = Buttons.has(p24.PreviousButtons, Buttons.Jump);
    v29.JumpBufferTicksRemaining = p24.JumpBufferTicksRemaining;
    v29.JumpHullActive = p24.JumpHullActive;
    v29.StuckStepTicks = p24.StuckStepTicks;
    v29.SlideTicks = p24.SlideTicks;
    v29.SlideCancelHeld = p24.SlideCancelHeld;
    v29.LandAgeTicks = p24.LandAgeTicks;
    v29.LandVelocity = p24.LandVelocity;
    v29.JumpArc = p24.JumpArc;
    v29.DuckedFlag = p24.DuckedFlag;
    v29.ZRemainder = p24.ZRemainder;

    return v29;
end;

local function toProvenInput(p30: any, p31: number, p32: number, p33: number, p34: any) -- Line: 172
    -- upvalues: Buttons (copy)
    local v35 = p34 or {};

    if p34 then
        table.clear(p34);
    end;

    v35.Tick = p30.CommandNumber;
    v35.MoveVector = p30.Move;
    v35.LookYaw = p30.LookYaw;
    v35.PreviousLookYaw = p31;
    v35.VerticalLook = p30.VerticalLook;
    v35.Jump = Buttons.has(p30.Buttons, Buttons.Jump);
    v35.Duck = Buttons.has(p30.Buttons, Buttons.Duck);
    v35.Walk = Buttons.has(p30.Buttons, Buttons.Walk);
    local v36 = Buttons.has(p30.Buttons, Buttons.Sprint) and not Buttons.has(p30.Buttons, Buttons.Scoped);
    v35.Sprint = v36;
    v35.BaseMoveSpeed = p32 * p33;

    return v35;
end;

local function outputStance(p37) -- Line: 198
    return (p37.DuckAmount >= 0.999 or p37.JumpHullActive == true) and "Ducking" or "Standing";
end;

function v1.step(p38: any, p39: any, p40: any, p41: number, p42: any, p43: any, p44: any, p45: any, p46: any) -- Line: 202
    -- upvalues: script_Config (copy), script_DeterminismTrace (copy), script_State (copy), Enums (copy), script_PlayerSupportQuery (copy), u21 (copy), applySupportCarry (copy), applyMoverPush (copy), activeSupportVelocity (copy), script_ProvenCollisionAdapter (copy), toProvenState (copy), u22 (copy), toProvenInput (copy), u23 (copy), script_ProvenSimulator (copy), DamageTag (copy), Serial (copy), Buttons (copy)
    local v47;

    if p41 == p41 and p41 > 0 then
        v47 = p41 < (1 / 0);
    else
        v47 = false;
    end;

    assert(v47, "MovementV2 simulation step must be finite and positive");
    assert(p39.Kind == 0 == (p39.SourceId == 0), "MovementV2 support identity is not canonical");
    assert(p38.OnGround == (p39.Kind ~= 0), "MovementV2 state/support ground invariant is broken");
    local v48 = p44 or script_Config.Default;
    script_DeterminismTrace.checkpoint(p45, "simulation.input", p38, p39, p40);
    local v49 = script_State.cloneSupport(p39);
    local v50;

    if v49.Kind == Enums.SupportKind.Player and (p43 ~= nil and (p43.Kind == v49.Kind and (p43.SourceId == v49.SourceId and (p43.Position ~= nil and p43.Stance ~= nil)))) then
        v50 = script_PlayerSupportQuery.new(p42, v49, p43, v48);
    else
        v50 = p42;
    end;

    local v51 = p45 == nil;
    local v52;

    if v51 then
        v52 = script_State.cloneInto(u21, p38);
    else
        v52 = script_State.clone(p38);
    end;

    local v53, v54, v55 = applySupportCarry(v52, v49, p43, v50, v48, p41);
    script_DeterminismTrace.checkpoint(p45, "simulation.supportCarry", v52, v49, p43);
    local v56 = applyMoverPush(v52, v49, p42, v48);
    script_DeterminismTrace.checkpoint(p45, "simulation.moverPush", v52, v49, nil);
    local v57 = activeSupportVelocity(v49, p43);
    local v58;

    if p38.OnGround then
        v58 = p38.Velocity + v57;
    else
        v58 = p38.Velocity;
    end;

    local v59;

    if p38.OnGround then
        v59 = v57;
    else
        v59 = nil;
    end;

    local v60 = script_ProvenCollisionAdapter.acquire(v50, v48, v49, p45, v59, p46);
    local v61;

    if v51 then
        v61 = u22;
    else
        v61 = nil;
    end;

    local v62 = toProvenState(v52, v57, v49, v61);
    local v63;

    if v51 then
        v63 = u23;
    else
        v63 = nil;
    end;

    local v64 = toProvenInput(p40, p38.LookYaw, p38.BaseMoveSpeed, p38.VelocityModifier, v63);
    script_DeterminismTrace.checkpoint(p45, "simulation.provenInput", v62, v49, p40);
    local v65, v66 = script_ProvenSimulator.step(v62, v64, p41, v60, v48, p45);
    script_DeterminismTrace.checkpoint(p45, "simulation.provenOutput", v65, nil, nil);
    local v67 = (v65.DuckAmount >= 0.999 or v65.JumpHullActive == true) and "Ducking" or "Standing";
    local v68 = script_State.noneSupport();
    local OnGround = v65.OnGround;
    local Velocity = v65.Velocity;
    local GroundNormal = v65.GroundNormal;
    local GroundSurfaceFriction = v65.GroundSurfaceFriction;

    if OnGround then
        local v69 = v60:ResolveGroundTrace(v66, v65.Position);

        if v69 == nil then
            v69 = v50:FindGround(v65.Position, v67, math.max(v48.GroundProbeDistance, v48.MaxStepHeight), 1, v49);
        end;

        if v69 == nil then
            GroundSurfaceFriction = v48.SurfaceFrictionDefault;
            OnGround = false;
        else
            v68 = script_State.cloneSupport(v69.Support);
            local v70 = v65.Velocity - v69.Support.Velocity;
            Velocity = Vector3.new(v70.X, 0, v70.Z);
            GroundNormal = v69.Normal;
            GroundSurfaceFriction = v69.SurfaceFriction;
        end;
    end;

    local v71 = {
        Position = v65.Position,
        Velocity = Velocity,
        LookYaw = p40.LookYaw,
        VerticalLook = p40.VerticalLook,
        BaseMoveSpeed = p38.BaseMoveSpeed,
        WeaponMoveSpeed = p38.WeaponMoveSpeed,
        WeaponScopedMoveSpeed = p38.WeaponScopedMoveSpeed,
        VelocityModifier = DamageTag.recover(p38.VelocityModifier, p41),
        MovementTick = Serial.addUInt32(p38.MovementTick, 1),
        MovementMode = v65.MovementType,
        Stance = v67,
        OnGround = OnGround,
        GroundNormal = not OnGround and Vector3.new(0, 1, 0) or GroundNormal
    };

    if v55.Magnitude <= 0 then
        v55 = v65.WallNormal;
    end;

    v71.WallNormal = v55;
    v71.GroundSurfaceFriction = GroundSurfaceFriction;
    v71.DuckAmount = v65.DuckAmount;
    v71.DuckTimeMsecs = v65.DuckTimeMsecs;
    v71.IsDucking = v65.IsDucking;
    v71.DuckSpeed = v65.DuckFatigueLevel / 10;
    v71.DuckCooldownSeconds = v65.DuckFatigueTimerMsecs / 1000;
    v71.Stamina = v65.Stamina;
    v71.LastJumpCommandNumber = v65.LastJumpTick < 0 and 4294967295 or v65.LastJumpTick;
    v71.PreviousButtons = p40.Buttons;
    v71.JumpBufferTicksRemaining = v65.JumpBufferTicksRemaining;
    v71.JumpHullActive = v65.JumpHullActive;
    v71.StuckStepTicks = v65.StuckStepTicks;
    v71.SlideTicks = v65.SlideTicks;
    v71.SlideCancelHeld = v65.SlideCancelHeld;
    v71.LandAgeTicks = v65.LandAgeTicks or p38.LandAgeTicks;
    v71.LandVelocity = v65.LandVelocity or p38.LandVelocity;
    v71.JumpArc = v65.JumpArc == true;
    v71.DuckedFlag = v65.DuckedFlag == true;
    v71.ZRemainder = v65.ZRemainder or p38.ZRemainder;
    script_DeterminismTrace.checkpoint(p45, "simulation.outputConversion", v71, v68, nil);
    local v72 = not p38.OnGround and v71.OnGround;
    local v73 = p38.OnGround and not v71.OnGround;
    local v74 = v73 and Buttons.has(p40.Buttons, Buttons.Jump) and v65.Velocity.Y > v48.VelocityEpsilon;
    local v75 = {
        Jumped = v74,
        Landed = v72,
        LeftGround = v73
    };
    local v76;

    if v72 then
        v76 = v58.Y;
    else
        v76 = nil;
    end;

    v75.ImpactVelocityY = v76;
    v75.Blocked = v53;
    v75.StartSolid = v54;
    v75.BlockedByMoverId = v56;

    return v71, v68, v75;
end;

v1.Config = script_Config;
v1.DeterminismTrace = script_DeterminismTrace;
v1.PlayerContacts = script_PlayerContacts;
v1.Solver = script_Solver;
v1.State = script_State;
v1.Types = script_Types;

return table.freeze(v1);