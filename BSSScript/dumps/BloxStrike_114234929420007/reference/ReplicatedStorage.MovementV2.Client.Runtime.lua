-- ReplicatedStorage.MovementV2.Client.Runtime
-- Decompiled with Potassium's decompiler.

local Players = game:GetService("Players");
local RunService = game:GetService("RunService");
local Workspace = game:GetService("Workspace");
local Catalog = require(script.Parent.Parent.Collision.Catalog);
local TopologyBuilder = require(script.Parent.Parent.Collision.TopologyBuilder);
local Config = require(script.Parent.Parent.Config);
local ControlCodec = require(script.Parent.Parent.ControlCodec);
local DamageTag = require(script.Parent.Parent.DamageTag);
local ActionLockTimeline = require(script.Parent.Parent.ActionLockTimeline);
local DiagnosticProtocol = require(script.Parent.Parent.DiagnosticProtocol);
local Enums = require(script.Parent.Parent.Enums);
local Mapping = require(script.Parent.Parent.Mapping);
local OwnerSnapshotCodec = require(script.Parent.Parent.OwnerSnapshotCodec);
local RemoteSnapshotCodec = require(script.Parent.Parent.RemoteSnapshotCodec);
local Serial = require(script.Parent.Parent.Serial);
local Simulation = require(script.Parent.Parent.Simulation);
local Config2 = require(script.Parent.Parent.Simulation.Config);
local DeterminismTrace = require(script.Parent.Parent.Simulation.DeterminismTrace);
local PlayerContacts = require(script.Parent.Parent.Simulation.PlayerContacts);
local RuntimeSettings = require(script.Parent.Parent.Simulation.RuntimeSettings);
require(script.Parent.Parent.Simulation.Types);
local Transport = require(script.Parent.Parent.Transport);
require(script.Parent.Parent.Types);
local WorldComposer = require(script.Parent.WorldComposer);
local CommandState = require(script.Parent.CommandState);
local CommandStream = require(script.Parent.CommandStream);
local CommandUplink = require(script.Parent.CommandUplink);
local DestructibleTimeline = require(script.Parent.DestructibleTimeline);
local DeterminismTraceCapture = require(script.Parent.DeterminismTraceCapture);
local PlayerContactAdapter = require(script.Parent.PlayerContactAdapter);
local PredictionErrorSmoother = require(script.Parent.PredictionErrorSmoother);
local RootFrame = require(script.Parent.Parent.RootFrame);
local CourseStartSpeedClamp = require(script.Parent.Parent.CourseStartSpeedClamp);
local CourseTeleportPrediction = require(script.Parent.Parent.CourseTeleportPrediction);
local HullVolumes = require(script.Parent.Parent.HullVolumes);
local TeleportState = require(script.Parent.Parent.TeleportState);
local PredictionPacing = require(script.Parent.PredictionPacing);
local CommandClock = require(script.Parent.CommandClock);
local OwnerCommandFeedback = require(script.Parent.OwnerCommandFeedback);
local OwnerReplay = require(script.Parent.OwnerReplay);
local OwnerRecovery = require(script.Parent.OwnerRecovery);
local DamageTagReplay = require(script.Parent.DamageTagReplay);
local ActionLockReplay = require(script.Parent.ActionLockReplay);
local PredictionRing = require(script.Parent.PredictionRing);
local Reconciler = require(script.Parent.Reconciler);
local RemoteBuffer = require(script.Parent.RemoteBuffer);
local RemoteClock = require(script.Parent.RemoteClock);
local RuntimeDiagnostics = require(script.Parent.RuntimeDiagnostics);
require(script.Parent.RuntimeTypes);
local u1 = {};
u1.__index = u1;
local Vector3_new_ret = Vector3.new(0, HullVolumes.HULL_CENTER_HEIGHT - RootFrame.DefaultRootHeightFromFeet, 0);

local function newReconciliationReplayBudget() -- Line: 110
    return {
        MinimumSteps = 1,
        MaximumSteps = 16,
        MaximumSeconds = 0.0005
    };
end;

local function beginReconciliationTiming() -- Line: 118
    return {
        WorkSeconds = 0,
        SliceCount = 0,
        MaximumSliceSeconds = 0,
        StartedAt = os.clock()
    };
end;

local function recordReconciliationSlice(p2: any, p3: number) -- Line: 127
    local v4 = os.clock() - p3;
    local math_max_ret = math.max(v4, 0);
    p2.WorkSeconds = p2.WorkSeconds + math_max_ret;
    p2.SliceCount = p2.SliceCount + 1;
    p2.MaximumSliceSeconds = math.max(p2.MaximumSliceSeconds, math_max_ret);
end;

local function applyReconciliationTiming(p5, p6) -- Line: 134
    p5.ReconciliationWorkSeconds = p6.WorkSeconds;
    local v7 = os.clock() - p6.StartedAt;
    p5.ReconciliationElapsedSeconds = math.max(v7, p6.WorkSeconds);
    p5.ReconciliationSliceCount = p6.SliceCount;
    p5.ReconciliationMaximumSliceSeconds = p6.MaximumSliceSeconds;
end;

local function cloneMapping(p8) -- Line: 141
    -- upvalues: Mapping (copy)
    return table.freeze(Mapping.clone(p8));
end;

local function sameMappingIdentity(p9, p10) -- Line: 145
    local v11;

    if p9.Generation == p10.Generation and (p9.ActorId == p10.ActorId and (p9.SimulationHz == p10.SimulationHz and p9.TopologyEpoch == p10.TopologyEpoch)) then
        v11 = p9.TopologyFingerprint == p10.TopologyFingerprint;
    else
        v11 = false;
    end;

    return v11;
end;

local function isPlayerCollisionPolicyRemap(p12, p13) -- Line: 153
    local v14;

    if p12.Generation == p13.Generation and (p12.ActorId == p13.ActorId and (p12.SimulationHz == p13.SimulationHz and p12.TopologyEpoch == p13.TopologyEpoch)) then
        v14 = p12.TopologyFingerprint == p13.TopologyFingerprint;
    else
        v14 = false;
    end;

    if v14 then
        v14 = p12.PlayerCollisionsEnabled ~= p13.PlayerCollisionsEnabled;
    end;

    return v14;
end;

local clone = Simulation.State.clone;
local cloneSupport = Simulation.State.cloneSupport;

local function finiteSpeed(p15) -- Line: 160
    local v16;

    if type(p15) == "number" and p15 == p15 then
        v16 = math.abs(p15) < (1 / 0);
    else
        v16 = false;
    end;

    return v16;
end;

local forCommand = CommandState.forCommand;
local serverTimeAtTick = CommandState.serverTimeAtTick;
local CombatFrame = require(script.Parent.CombatFrame);

local function defaultMapRoot(p17) -- Line: 168
    -- upvalues: Catalog (copy), Workspace (copy)
    return Catalog.FindReplica(p17.TopologyEpoch, p17.TopologyFingerprint) or Workspace:FindFirstChild("Map");
end;

local function stanceHalfSize(p18) -- Line: 173
    -- upvalues: Config2 (copy)
    local Default = Config2.Default;
    local v19;

    if p18 == "Ducking" then
        v19 = Default.PlayerSizeDucking;
    else
        v19 = Default.PlayerSizeStanding;
    end;

    return v19 * 0.5;
end;

local function withinPlayerContactMargin(p20, p21) -- Line: 178
    -- upvalues: Config2 (copy), PlayerContacts (copy)
    local Default = Config2.Default;
    local v22;

    if p20.Stance == "Ducking" then
        v22 = Default.PlayerSizeDucking;
    else
        v22 = Default.PlayerSizeStanding;
    end;

    local Default2 = Config2.Default;
    local v23;

    if p21.Stance == "Ducking" then
        v23 = Default2.PlayerSizeDucking;
    else
        v23 = Default2.PlayerSizeStanding;
    end;

    local v24 = v22 * 0.5 + v23 * 0.5;
    local v25 = PlayerContacts.DefaultContactEpsilon + PlayerContacts.DefaultSeparationSkin;
    local v26 = p20.Position - p21.Position;
    local v27;

    if math.abs(v26.X) <= v24.X + v25 and math.abs(v26.Y) <= v24.Y + v25 then
        v27 = math.abs(v26.Z) <= v24.Z + v25;
    else
        v27 = false;
    end;

    return v27;
end;

function u1.new(p28) -- Line: 187
    -- upvalues: RunService (copy), u1 (copy), CommandUplink (copy), RuntimeDiagnostics (copy), DeterminismTraceCapture (copy)
    local v29 = RunService:IsClient();
    assert(v29, "MovementV2 Client.Runtime is client-only");
    local v30;

    if type(p28) == "table" then
        v30 = type(p28.SampleInput) == "function";
    else
        v30 = false;
    end;

    assert(v30, "SampleInput callback is required");
    local u31 = setmetatable({
        _started = false,
        _status = "Stopped",
        _statusFromPredictionFailure = false,
        _accumulatorSeconds = 0,
        _topologyRetrySeconds = 0,
        _pendingActionLockReplay = false,
        _lastHistoryRecoveryRequestAt = 0,
        _lastOwnerAppliedAt = 0,
        _lastPredictionHitchAt = 0,
        _commandResyncRequestedAt = 0,
        _discardNextAdvanceDelta = false,
        _options = p28,
        _connections = {},
        _collisionComposer = p28.CollisionComposer,
        _presentationContextScratch = {
            Mapping = nil,
            ServerTick = nil,
            TickFraction = 0,
            LocalPlayerContactCritical = false,
            Status = "Stopped",
            Reason = nil
        },
        _localPresentationContextScratch = {
            Mapping = nil,
            ServerTick = nil,
            TickFraction = 0,
            LocalPlayerContactCritical = false,
            Status = "Stopped",
            Reason = nil
        },
        _remotePresentationPool = {},
        _remotePresentations = {},
        _pendingDeltas = {},
        _pendingMoverDeltas = {},
        _pendingMoverReplayIds = {},
        _damageTagsByMovementTick = {},
        _reconciliationReplayBudget = {
            MinimumSteps = 1,
            MaximumSteps = 16,
            MaximumSeconds = 0.0005
        },
        _contactActorIds = {},
        _seenJumpCommands = {},
        _seenJumpOrder = {},
        _lastWarningAtByMessage = {}
    }, u1);
    u31._uplink = CommandUplink.new({
        OnPacketSent = function(p32: number, p33: boolean) -- Line: 237, Name: OnPacketSent
            -- upvalues: u31 (copy)
            local _mapping = u31._mapping;
            local OnCommandPacketSent = u31._options.OnCommandPacketSent;

            if _mapping ~= nil and OnCommandPacketSent ~= nil then
                OnCommandPacketSent(_mapping.Generation, p32, p33);
            end;
        end,

        Warn = function(p34: string) -- Line: 244, Name: Warn
            -- upvalues: u31 (copy)
            u31:_warn(p34);
        end
    });
    u31._diagnostics = RuntimeDiagnostics.new(u31);
    u31._traceCapture = DeterminismTraceCapture.new({
        Report = function(p35, p36, p37) -- Line: 250, Name: Report
            -- upvalues: u31 (copy)
            u31._diagnostics:reportIssue(p35, p36, p37);
        end,

        Warn = function(p38: string) -- Line: 253, Name: Warn
            -- upvalues: u31 (copy)
            u31:_warn(p38);
        end
    });

    return u31;
end;

local function annotateReconciliation(p39: any, p40: any, p41: any, p42: any, p43: any, p44: any, p45: number?, p46: any) -- Line: 260
    -- upvalues: Serial (copy)
    p39.ReconciliationMode = p40.ReplayCount == 0 and p39.ReplayBarrier == "AcknowledgementHeld" and "Reuse" or (p41.LastProcessedCommand == Serial.UInt32Max and "Initial" or (p42 == nil and "Reanchor" or (p40.ReplayCount > 0 and "Replay" or "Reuse")));
    p39.ReplayCount = p40.ReplayCount;
    p39.DroppedCommandCount = p40.DroppedCommandCount;

    if p46 ~= nil and (p46.LastProcessedCommand ~= Serial.UInt32Max and p41.LastProcessedCommand ~= Serial.UInt32Max) then
        local v47 = Serial.deltaUInt32(p41.LastProcessedCommand, p46.LastProcessedCommand);
        p39.AcknowledgedCommandDelta = math.max(v47, 0);
        local v48 = Serial.deltaUInt32(p41.ServerTick, p46.ServerTick);
        p39.ServerTickDelta = math.max(v48, 0);
        p39.ServerHeldTickCount = math.max(p39.ServerTickDelta - p39.AcknowledgedCommandDelta, 0);
    end;

    if p43 == nil or p44 == nil then
        return;
    end;

    p39.TailCompared = true;

    if p45 ~= nil then
        p39.TailServerTickDelta = Serial.deltaUInt32(p40.TailServerTick, p45);
    end;

    local v49 = p40.State.Position - p43.Position;
    local v50 = p40.State.Velocity - p43.Velocity;
    p39.TailPosition = v49.Magnitude;
    p39.TailHorizontalPosition = Vector2.new(v49.X, v49.Z).Magnitude;
    p39.TailVerticalPosition = v49.Y;
    p39.TailVelocity = v50.Magnitude;
    p39.TailVerticalVelocity = v50.Y;
    p39.TailSupportAnchor = (p40.Support.Anchor - p44.Anchor).Magnitude;
    p39.TailSupportVelocity = (p40.Support.Velocity - p44.Velocity).Magnitude;
    p39.TailSupportKindMismatch = p40.Support.Kind == p44.Kind and 0 or 1;
    p39.TailSupportSourceMismatch = p40.Support.SourceId == p44.SourceId and 0 or 1;
    p39.TailGroundMismatch = p40.State.OnGround ~= p43.OnGround;
    p39.TailStanceMismatch = p40.State.Stance ~= p43.Stance;
end;

function u1._warn(p51: table, p52: string) -- Line: 313
    -- upvalues: DiagnosticProtocol (copy)
    local os_clock_ret = os.clock();

    if os_clock_ret - (p51._lastWarningAtByMessage[p52] or (-1 / 0)) < 5 then
        return;
    end;

    p51._lastWarningAtByMessage[p52] = os_clock_ret;
    p51._diagnostics:reportWarning(p52);
    local OnWarning = p51._options.OnWarning;

    if OnWarning == nil then
        DiagnosticProtocol.outputWarning((`[MovementV2.Client] {p52}`));

        return;
    end;

    OnWarning(p52);
end;

function u1._setStatus(p53: table, p54: any, p55: string?) -- Line: 329
    p53._statusFromPredictionFailure = false;

    if p53._status == p54 and p53._reason == p55 then
        return;
    end;

    p53._diagnostics:recordStatusChange(p53._status);
    p53._status = p54;
    p53._reason = p55;
    local OnStatusChanged = p53._options.OnStatusChanged;

    if OnStatusChanged ~= nil then
        OnStatusChanged(p54, p55);
    end;
end;

function u1.getStatus(p56) -- Line: 343
    return p56._status, p56._reason;
end;

function u1.getMapping(p57) -- Line: 347
    return p57._mapping;
end;

function u1._refreshPresentedState(p58, p59) -- Line: 351
    -- upvalues: clone (copy), cloneSupport (copy)
    if p58._state == nil or p58._support == nil then
        p58._presentedState = nil;
        p58._previousPresentedState = nil;
        p58._presentedSupport = nil;

        return;
    end;

    local v60 = clone(p58._state);
    p58._presentedState = v60;

    if p59 ~= nil then
        v60 = clone(p59);
    end;

    p58._previousPresentedState = v60;
    p58._presentedSupport = cloneSupport(p58._support);
end;

function u1.getPredictedState(p61) -- Line: 364
    -- upvalues: clone (copy), cloneSupport (copy)
    if p61._state == nil or p61._support == nil then
        return nil, nil, p61._lastPredictedServerTick;
    end;

    return clone(p61._state), cloneSupport(p61._support), p61._lastPredictedServerTick;
end;

function u1.getRemoteViewTick(p62) -- Line: 372
    local v63, v64 = p62:_presentationClock();
    local _config = p62._config;

    if v63 == nil or _config == nil then
        return nil;
    end;

    return v63 + v64 - _config.RenderInterpolationTicks;
end;

function u1.rejectDoorPrediction(p65: table, p66: number, p67: number) -- Line: 382
    -- upvalues: OwnerReplay (copy), Serial (copy)
    local _collisionComposer = p65._collisionComposer;

    if _collisionComposer == nil or type(_collisionComposer.RejectDoorUse) ~= "function" then
        return false, "MoverComposerUnavailable";
    end;

    local v68, v69 = _collisionComposer:RejectDoorUse(p66, p67);

    if v69 ~= nil then
        return false, v69;
    end;

    if v68 == nil then
        return true, nil;
    end;

    OwnerReplay.invalidateWorld(p65);
    local _reconciler = p65._reconciler;

    if p65._pendingReconciliationInstall ~= nil and _reconciler ~= nil then
        _reconciler:invalidatePendingReplayFromTick(v68);
    end;

    local _pendingMoverReplayTick = p65._pendingMoverReplayTick;

    if _pendingMoverReplayTick == nil or Serial.deltaUInt32(v68, _pendingMoverReplayTick) < 0 then
        p65._pendingMoverReplayTick = v68;
    end;

    p65._pendingMoverReplayIds[p66] = true;

    return true, nil;
end;

function u1._localClockAnchor(p70) -- Line: 408
    local _lastPredictedServerTick = p70._lastPredictedServerTick;
    local _config = p70._config;

    if _lastPredictedServerTick == nil or _config == nil then
        return _lastPredictedServerTick, 0;
    end;

    return _lastPredictedServerTick, math.clamp(p70._accumulatorSeconds / _config.StepSeconds, 0, 0.999999);
end;

function u1._presentationClock(p71) -- Line: 417
    local _remoteClock = p71._remoteClock;

    if _remoteClock == nil then
        return nil, 0;
    end;

    return _remoteClock:current();
end;

function u1._localPlayerContactCritical(p72) -- Line: 425
    -- upvalues: Enums (copy)
    local _mapping = p72._mapping;

    if _mapping == nil or not _mapping.PlayerCollisionsEnabled then
        return false;
    end;

    local _support = p72._support;

    return _support ~= nil and (_support.Kind == Enums.SupportKind.Player and _support.SourceId ~= 0) and true or next(p72._contactActorIds) ~= nil;
end;

function u1._playerContactNearStateAtTick(p73: table, p74: any, p75: number) -- Line: 437
    -- upvalues: PlayerContacts (copy), Config2 (copy), withinPlayerContactMargin (copy)
    local _mapping = p73._mapping;
    local _remoteBuffer = p73._remoteBuffer;

    if _mapping == nil or (not _mapping.PlayerCollisionsEnabled or _remoteBuffer == nil) then
        return false;
    end;

    local v76 = PlayerContacts.DefaultContactEpsilon + PlayerContacts.DefaultSeparationSkin;
    local v77 = Config2.Default.PlayerSizeStanding + Vector3.new(v76, v76, v76);

    for _, v in _remoteBuffer:queryCollisionActorKeys(p74.Position - v77, p74.Position + v77) do
        local CollisionPose = _remoteBuffer:getCollisionPose(v, p75, 0);

        if CollisionPose ~= nil and (CollisionPose.ActorId ~= _mapping.ActorId and withinPlayerContactMargin(p74, CollisionPose)) then
            return true;
        end;
    end;

    return false;
end;

function u1._presentationContext(p78) -- Line: 455
    local v79, v80 = p78:_presentationClock();

    return {
        Mapping = p78._mapping,
        ServerTick = v79,
        TickFraction = v80,
        LocalPlayerContactCritical = p78:_localPlayerContactCritical(),
        Status = p78._status,
        Reason = p78._reason
    };
end;

function u1._sendBaselineRequest(p81: table, p82: number, p83: number, p84: string) -- Line: 467
    -- upvalues: ControlCodec (copy)
    local _channels = p81._channels;

    if _channels == nil then
        return;
    end;

    local v85, v86 = ControlCodec.encodeBaselineRequest(p82, p83);

    if v85 == nil then
        p81:_warn((`failed to encode destructible baseline request: {v86}`));

        return;
    end;

    p81:_sendDueCommands(true);
    _channels.Control:FireServer(v85);
    p81:_setStatus("WaitingForBaseline", p84);
end;

function u1._sendMappingRequest(p87: table, p88: number) -- Line: 482
    -- upvalues: ControlCodec (copy)
    if p87._retiredGeneration == p88 then
        return;
    end;

    if p87._requestedMappingGeneration == p88 then
        return;
    end;

    local _channels = p87._channels;

    if _channels == nil then
        return;
    end;

    local v89, v90 = ControlCodec.encodeMappingRequest(p88);

    if v89 == nil then
        p87:_warn((`failed to encode mapping request: {v90}`));

        return;
    end;

    p87:_sendDueCommands(true);
    p87._diagnostics:recordMappingRequest();
    p87._requestedMappingGeneration = p88;
    _channels.Control:FireServer(v89);
end;

function u1._sendCommandResyncRequest(p91: table, p92: number, p93: boolean?) -- Line: 504
    -- upvalues: Serial (copy), ControlCodec (copy)
    local _mapping = p91._mapping;
    local _channels = p91._channels;

    if _mapping == nil or (_channels == nil or not Serial.isUInt32(p92)) then
        return false;
    end;

    local v94 = p91._pendingCommandResyncThrough or p92;

    if p91._pendingCommandResyncThrough == v94 and p93 ~= true then
        return true;
    end;

    local v95, v96 = ControlCodec.encodeCommandResyncRequest(_mapping.Generation, v94);

    if v95 == nil then
        p91:_warn((`failed to encode command resync request: {v96}`));

        return false;
    end;

    p91:_sendDueCommands(true);
    p91._diagnostics:recordResyncRequest();
    p91._pendingCommandResyncThrough = v94;
    p91._commandResyncRequestedAt = os.clock();
    _channels.Control:FireServer(v95);

    return true;
end;

function u1._canPredict(p97) -- Line: 528
    local v98;

    if p97._status ~= "Running" and (p97._status ~= "WaitingForInput" and (p97._status ~= "WaitingForAuthority" and p97._status ~= "WaitingForBaseline")) or (p97._mapping == nil or (p97._topology == nil or (p97._timeline == nil or (p97._state == nil or (p97._support == nil or p97._lastPredictedServerTick == nil))))) then
        v98 = false;
    else
        v98 = p97._lastAcceptedOwnerSnapshot ~= nil;
    end;

    return v98;
end;

function u1._sendGrenadeTransitionRequest(p99, p100) -- Line: 544
    -- upvalues: ControlCodec (copy)
    local _mapping = p99._mapping;
    local _channels = p99._channels;
    local WeaponSelectRequestId = p100.WeaponSelectRequestId;
    local WeaponSelectIdentifier = p100.WeaponSelectIdentifier;
    local GrenadeThrowIdentifier = p100.GrenadeThrowIdentifier;
    local GrenadeThrowAnimation = p100.GrenadeThrowAnimation;

    if _mapping == nil or (_channels == nil or (WeaponSelectRequestId == nil or (WeaponSelectIdentifier == nil or (GrenadeThrowIdentifier == nil or GrenadeThrowAnimation == nil)))) then
        return false;
    end;

    local v101, v102 = ControlCodec.encodeGrenadeTransitionRequest(_mapping.Generation, p100.CommandNumber, WeaponSelectRequestId, WeaponSelectIdentifier, GrenadeThrowIdentifier, GrenadeThrowAnimation, p100.LookYaw, p100.VerticalLook);

    if v101 == nil then
        p99:_warn((`failed to encode grenade transition: {v102}`));

        return false;
    end;

    _channels.Control:FireServer(v101);

    return true;
end;

function u1.requestMapping(p103: table, p104: number) -- Line: 579
    -- upvalues: Serial (copy)
    if not Serial.isNonZeroUInt16(p104) then
        return false, "InvalidGeneration";
    end;

    if p103._retiredGeneration == p104 then
        if not p103._retiredLocally then
            return false, "GenerationRetired";
        end;

        p103._retiredGeneration = nil;
        p103._retiredLocally = nil;
    end;

    if p103._channels == nil then
        p103._queuedMappingGeneration = p104;

        return true, nil;
    end;

    p103._queuedMappingGeneration = nil;
    local _mapping = p103._mapping;

    if _mapping == nil or _mapping.Generation ~= p104 then
        p103:_setStatus("WaitingForMapping", "RequestedCharacterGeneration");
    end;

    p103._requestedMappingGeneration = nil;
    p103:_sendMappingRequest(p104);

    return true, nil;
end;

function u1._disposeTimeline(p105) -- Line: 606
    if p105._timelineConnection ~= nil then
        p105._timelineConnection:Disconnect();
        p105._timelineConnection = nil;
    end;

    if p105._timeline ~= nil then
        p105._timeline:destroy();
        p105._timeline = nil;
    end;
end;

function u1._clearGenerationState(p106) -- Line: 618
    -- upvalues: CombatFrame (copy)
    CombatFrame.Clear();
    p106:_disposeTimeline();
    p106._commandStream = nil;
    p106._predictionRing = nil;
    p106._traceCapture:reset(nil);
    p106._reconciler = nil;
    p106._state = nil;
    p106._support = nil;
    p106:_refreshPresentedState();
    p106._lastPredictedServerTick = nil;
    p106._lastWeaponSelectionCommand = nil;
    p106._accumulatorSeconds = 0;
    p106._cachedStaticFrame = nil;
    p106._cachedStaticWorld = nil;
    p106._pendingBaseline = nil;
    table.clear(p106._pendingDeltas);
    p106._pendingMoverBaseline = nil;
    table.clear(p106._pendingMoverDeltas);
    p106._pendingMoverReplayTick = nil;
    p106._pendingMoverReplayRevision = nil;
    table.clear(p106._pendingMoverReplayIds);
    table.clear(p106._damageTagsByMovementTick);
    p106._pendingDamageTagReplayMovementTick = nil;
    p106._actionLocks = nil;
    p106._pendingActionLockReplay = false;
    p106._pendingDiscontinuity = nil;
    p106._pendingOwnerSnapshot = nil;
    p106._pendingReconciliationInstall = nil;
    p106._lastHistoryRecoveryRequestAt = 0;
    p106._lastAcceptedOwnerSnapshot = nil;
    p106._requestedMappingGeneration = nil;
    p106._queuedMappingGeneration = nil;
    table.clear(p106._contactActorIds);
    table.clear(p106._seenJumpCommands);
    table.clear(p106._seenJumpOrder);
    p106._lastAuthoritativeJumpCommand = nil;
    p106._uplink:resetGeneration();
    p106._pendingCommandResyncThrough = nil;
    p106._commandResyncRequestedAt = 0;
    local _collisionComposer = p106._collisionComposer;

    if _collisionComposer ~= nil then
        _collisionComposer:Reset();
    end;
end;

function u1.retireGeneration(p107: table, p108: number, p109: boolean?) -- Line: 666
    -- upvalues: Serial (copy)
    if not Serial.isNonZeroUInt16(p108) then
        return false, "InvalidGeneration";
    end;

    local _mapping = p107._mapping;

    if _mapping ~= nil and _mapping.Generation ~= p108 then
        return false, "GenerationMismatch";
    end;

    p107._retiredGeneration = p108;
    p107._retiredLocally = p109 == true;
    p107._mapping = nil;
    p107._config = nil;
    p107._predictionPacingPolicy = nil;
    p107._commandClock = nil;
    p107._topologyRetrySeconds = 0;
    p107:_clearGenerationState();
    p107:_setStatus("WaitingForMapping", "GenerationUnbound");

    return true, nil;
end;

function u1._bindCollisionSources(p110, p111, p112) -- Line: 689
    p110._timeline = p111;
    p110._collisionComposer = p112;
end;

function u1._ensureTopology(u113, p114) -- Line: 694
    -- upvalues: defaultMapRoot (copy), TopologyBuilder (copy), Catalog (copy), Config2 (copy)
    local _topology = u113._topology;

    if _topology ~= nil and (_topology.Epoch == p114.TopologyEpoch and _topology.Fingerprint == p114.TopologyFingerprint) then
        return true, nil;
    end;

    local u115 = (u113._options.ResolveMapRoot or defaultMapRoot)(p114);

    if u115 == nil then
        return false, "ReplicatedMapUnavailable";
    end;

    local _topologyBuild = u113._topologyBuild;

    if _topologyBuild ~= nil and (_topologyBuild.Epoch == p114.TopologyEpoch and _topologyBuild.Fingerprint == p114.TopologyFingerprint) then
        if _topologyBuild.Result == nil and _topologyBuild.Error == nil then
            return false, "TopologyBuilding";
        end;

        u113._topologyBuild = nil;

        if _topologyBuild.Result == nil then
            return false, _topologyBuild.Error;
        end;

        u113._topology = _topologyBuild.Result;

        return true, nil;
    end;

    local Barriers = u115:FindFirstChild("Barriers");

    if Barriers ~= nil and #Barriers:GetDescendants() >= TopologyBuilder.LargeSourceCount then
        local u116 = {
            Result = nil,
            Error = nil,
            Epoch = p114.TopologyEpoch,
            Fingerprint = p114.TopologyFingerprint
        };
        u113._topologyBuild = u116;
        task.spawn(function() -- Line: 734
            -- upvalues: TopologyBuilder (ref), u113 (copy), u116 (copy), Catalog (ref), u115 (copy), Config2 (ref)
            local u117 = TopologyBuilder.createFrameYielder(0.008);

            local function yieldIfNeeded() -- Line: 736
                -- upvalues: u117 (copy), u113 (ref), u116 (ref)
                u117();

                if u113._topologyBuild ~= u116 then
                    error("TopologyBuildSuperseded");
                end;
            end;

            local success, result = pcall(function() -- Line: 743
                -- upvalues: Catalog (ref), u115 (ref), u113 (ref), yieldIfNeeded (copy), u116 (ref), TopologyBuilder (ref), Config2 (ref)
                local v118, v119 = Catalog.ReadPublished(u115, u113._options.OnWarning, yieldIfNeeded);

                if v118 == nil then
                    return v119;
                end;

                return (v118.Manifest.Epoch ~= u116.Epoch or v118.Manifest.Fingerprint ~= u116.Fingerprint) and "ReplicatedManifestDoesNotMatchMapping" or TopologyBuilder.Build(v118, Config2.Default, nil, yieldIfNeeded);
            end);

            if not success then
                u116.Error = `TopologyBuildFailed: {result}`;

                return;
            end;

            if typeof(result) == "string" then
                u116.Error = result;

                return;
            end;

            if result.Epoch == u116.Epoch and result.Fingerprint == u116.Fingerprint then
                u116.Result = result;

                return;
            end;

            u116.Error = "BuiltTopologyDoesNotMatchMapping";
        end);

        return false, "TopologyBuilding";
    end;

    local v120, v121 = Catalog.ReadPublished(u115, u113._options.OnWarning);

    if v120 == nil then
        return false, v121;
    end;

    if v120.Manifest.Epoch ~= p114.TopologyEpoch or v120.Manifest.Fingerprint ~= p114.TopologyFingerprint then
        return false, "ReplicatedManifestDoesNotMatchMapping";
    end;

    local v122 = TopologyBuilder.Build(v120, Config2.Default);

    if v122.Epoch ~= p114.TopologyEpoch or v122.Fingerprint ~= p114.TopologyFingerprint then
        return false, "BuiltTopologyDoesNotMatchMapping";
    end;

    u113._topology = v122;

    return true, nil;
end;

function u1._initializeGeneration(u123, p124) -- Line: 784
    -- upvalues: DestructibleTimeline (copy), Config (copy), PredictionPacing (copy), CommandClock (copy), CommandStream (copy), PredictionRing (copy), Reconciler (copy)
    u123._lastResyncOwnerSnapshot = nil;
    local v125, v126 = u123:_ensureTopology(p124);

    if not v125 then
        u123:_setStatus("WaitingForTopology", v126);

        return false, v126;
    end;

    local v127 = assert(u123._topology);
    u123:_disposeTimeline();
    local u128 = DestructibleTimeline.new(p124.SimulationHz, v127.Epoch, v127.DestructibleCount);
    u123._timeline = u128;
    u123._timelineConnection = u128.BaselineNeeded:Connect(function(p129, p130, p131) -- Line: 795
        -- upvalues: u123 (copy), u128 (copy)
        if u123._timeline == u128 then
            u123:_sendBaselineRequest(p129, p130, p131);
        end;
    end);
    u123._config = Config.derive(p124.SimulationHz);
    u123._predictionPacingPolicy = PredictionPacing.policyFromConfig(u123._config);
    u123._commandClock = CommandClock.new(u123._config);
    u123._lastOwnerCommandFeedback = nil;
    u123._commandStream = CommandStream.new(p124);
    u123._uplink:fillBudget(u123._config);
    u123._predictionRing = PredictionRing.new(p124);
    u123._traceCapture:reset(u123._config);
    u123._reconciler = Reconciler.new(p124, u123._predictionRing);
    u123._observerMapping = nil;
    u123:_ensureRemoteStreams(p124, false);
    u123._state = nil;
    u123._support = nil;
    u123:_refreshPresentedState();
    u123._lastPredictedServerTick = nil;
    u123._lastWeaponSelectionCommand = nil;
    u123._pendingReconciliationInstall = nil;
    u123._lastHistoryRecoveryRequestAt = 0;
    u123._accumulatorSeconds = 0;
    u123._topologyRetrySeconds = 0;
    table.clear(u123._contactActorIds);
    table.clear(u123._seenJumpCommands);
    table.clear(u123._seenJumpOrder);
    u123._lastAuthoritativeJumpCommand = nil;
    u123:_setStatus("WaitingForBaseline", "InitialDestructibleBaseline");

    return true, nil;
end;

function u1.retryTopology(p132) -- Line: 829
    local _mapping = p132._mapping;

    if _mapping == nil then
        return false, "MappingUnavailable";
    end;

    if p132._timeline ~= nil then
        return true, nil;
    end;

    local v133, v134 = p132:_initializeGeneration(_mapping);

    if v133 then
        p132:_drainPendingCollisionControls();
        p132:_tryInstallDiscontinuity();
    end;

    return v133, v134;
end;

function u1._applyMapping(p135, p136) -- Line: 845
    -- upvalues: Mapping (copy), Serial (copy), Enums (copy), clone (copy), PlayerContacts (copy), RuntimeSettings (copy), Config (copy), PredictionPacing (copy)
    local v137, v138 = Mapping.validate(p136);

    if not v137 then
        p135:_warn((`rejected movement mapping: {v138}`));

        return;
    end;

    if p135._retiredGeneration == p136.Generation then
        return;
    end;

    local _mapping = p135._mapping;

    if _mapping ~= nil then
        local v139 = Serial.deltaUInt16(p136.Generation, _mapping.Generation);

        if v139 < 0 then
            return;
        end;

        if v139 == 0 then
            local v140;

            if p136.Generation == _mapping.Generation and (p136.ActorId == _mapping.ActorId and (p136.SimulationHz == _mapping.SimulationHz and p136.TopologyEpoch == _mapping.TopologyEpoch)) then
                v140 = p136.TopologyFingerprint == _mapping.TopologyFingerprint;
            else
                v140 = false;
            end;

            if v140 then
                v140 = p136.PlayerCollisionsEnabled ~= _mapping.PlayerCollisionsEnabled;
            end;

            if not v140 then
                local v141;

                if p136.Generation == _mapping.Generation and (p136.ActorId == _mapping.ActorId and (p136.SimulationHz == _mapping.SimulationHz and p136.TopologyEpoch == _mapping.TopologyEpoch)) then
                    v141 = p136.TopologyFingerprint == _mapping.TopologyFingerprint;
                else
                    v141 = false;
                end;

                if not v141 then
                    p135:_warn("received conflicting mapping for the active generation");
                    p135:_sendMappingRequest(p136.Generation);

                    return;
                end;

                p135._requestedMappingGeneration = nil;
                p135._queuedMappingGeneration = nil;

                if p135._timeline == nil then
                    p135:retryTopology();
                end;

                local _lastAcceptedOwnerSnapshot = p135._lastAcceptedOwnerSnapshot;

                if _lastAcceptedOwnerSnapshot == nil or _lastAcceptedOwnerSnapshot.Generation ~= p136.Generation then
                    p135:_sendDueCommands(true);

                    return;
                end;

                p135:_sendRecoveryCommands(_lastAcceptedOwnerSnapshot.LastProcessedCommand);

                return;
            end;

            local _commandStream = p135._commandStream;
            local _reconciler = p135._reconciler;

            if _commandStream == nil or _reconciler == nil then
                p135._mapping = nil;
                p135:_applyMapping(p136);

                return;
            end;

            p135._mapping = table.freeze(Mapping.clone(p136));
            _commandStream:reconfigure(p136);
            _reconciler:reconfigure(p136);
            p135._traceCapture:reset(p135._config);
            table.clear(p135._contactActorIds);
            p135._pendingReconciliationInstall = nil;
            p135._lastHistoryRecoveryRequestAt = 0;
            p135._requestedMappingGeneration = nil;
            p135._queuedMappingGeneration = nil;
            p135._pendingDiscontinuity = nil;
            p135._pendingOwnerSnapshot = nil;
            local _state = p135._state;
            local _support = p135._support;

            if not (p136.PlayerCollisionsEnabled or (_state == nil or (_support == nil or _support.Kind ~= Enums.SupportKind.Player))) then
                local v142 = clone(_state);
                v142.Velocity = PlayerContacts.toWorldVelocity(_state.Velocity, _support);
                v142.OnGround = false;
                v142.GroundNormal = Vector3.new(0, 1, 0);
                v142.GroundSurfaceFriction = RuntimeSettings.getMovementConfig(p136.SimulationHz).SurfaceFrictionDefault;
                p135._state = v142;
                p135._support = {
                    SourceId = 0,
                    Anchor = Vector3.new(0, 0, 0),
                    Velocity = Vector3.new(0, 0, 0),
                    Kind = Enums.SupportKind.None
                };
            end;

            if p135:_canPredict() then
                p135:_setStatus("Running", nil);

                return;
            end;

            p135:_setStatus("WaitingForAuthority", "PlayerCollisionPolicyChanged");

            return;
        end;
    end;

    p135:_clearGenerationState();
    p135._config = Config.derive(p136.SimulationHz);
    p135._predictionPacingPolicy = PredictionPacing.policyFromConfig(p135._config);

    if p135._commandClock ~= nil then
        p135._commandClock:reset();
        p135._lastOwnerCommandFeedback = nil;
    end;

    p135._observerMapping = nil;
    p135._mapping = table.freeze(Mapping.clone(p136));
    p135._retiredGeneration = nil;
    p135._retiredLocally = nil;
    p135._lastPredictionHitchAt = 0;
    p135._lastOwnerAppliedAt = 0;
    table.clear(p135._lastWarningAtByMessage);
    p135._uplink:resetCounters();
    p135._diagnostics:resetGeneration();
    p135:_initializeGeneration(p136);
end;

function u1._applyBaseline(p143, p144) -- Line: 948
    -- upvalues: OwnerReplay (copy)
    local _timeline = p143._timeline;

    if _timeline == nil then
        p143._pendingBaseline = p144;

        return false;
    end;

    local v145, v146, v147 = _timeline:consumeBaseline(p144.ServerTick, p144.Frame);

    if not v145 then
        p143:_warn((`rejected destructible baseline: {v146}`));

        return false;
    end;

    if v147 then
        OwnerReplay.invalidateWorld(p143);
    end;

    p143._pendingBaseline = nil;

    return true;
end;

function u1._deferDestructibleDelta(p148: table, p149: any, p150: number) -- Line: 967
    -- upvalues: Config (copy)
    if #p148._pendingDeltas < (p148._config or Config.Default).PredictionReplayTicks then
        p148._pendingDeltas[#p148._pendingDeltas + 1] = p149;

        return;
    end;

    table.clear(p148._pendingDeltas);
    p148:_sendBaselineRequest(p149.Epoch, p150, "PendingDestructibleHistoryOverflow");
end;

function u1._deferMoverDelta(p151, p152) -- Line: 978
    -- upvalues: Config (copy)
    if #p151._pendingMoverDeltas < (p151._config or Config.Default).PredictionReplayTicks then
        p151._pendingMoverDeltas[#p151._pendingMoverDeltas + 1] = p152;

        return;
    end;

    table.clear(p151._pendingMoverDeltas);
    local _mapping = p151._mapping;

    if _mapping ~= nil then
        p151:_sendMappingRequest(_mapping.Generation);
    end;
end;

function u1._applyDelta(p153, p154) -- Line: 991
    -- upvalues: OwnerReplay (copy), Serial (copy)
    OwnerReplay.invalidateWorld(p153);
    local _timeline = p153._timeline;

    if _timeline == nil then
        p153:_deferDestructibleDelta(p154, 0);

        return false;
    end;

    local v155, v156 = _timeline:consumeDelta(p154.Epoch, p154.Revision, p154.ServerTick, p154.Indices);

    if not v155 then
        p153:_warn((`rejected destructible delta: {v156}`));

        return false;
    end;

    local v157;

    if p153._predictionRing == nil then
        v157 = nil;
    else
        v157 = p153._predictionRing:newestCommandNumber();
    end;

    local v158;

    if v157 == nil then
        v158 = nil;
    else
        v158 = p153._predictionRing:get(v157);
    end;

    local v159;

    if v158 == nil then
        v159 = false;
    else
        v159 = Serial.deltaUInt32(v158.ServerTick, p154.ServerTick) >= 0;
    end;

    local v160 = p153._pendingDiscontinuity ~= nil;
    p153:_tryInstallDiscontinuity();

    if p153._pendingReconciliationInstall ~= nil then
        return true;
    end;

    if v160 then
        v160 = p153._pendingDiscontinuity == nil;
    end;

    local _pendingOwnerSnapshot = p153._pendingOwnerSnapshot;

    if _pendingOwnerSnapshot ~= nil and p153._state ~= nil then
        p153._pendingOwnerSnapshot = nil;
        v160 = p153:_handleOwnerSnapshot(_pendingOwnerSnapshot) or v160;
    end;

    if v159 and not v160 then
        p153:_setStatus("WaitingForAuthority", "DestructibleChangedInsidePrediction");
        local _mapping = p153._mapping;

        if _mapping ~= nil then
            p153:_sendMappingRequest(_mapping.Generation);
        end;
    end;

    return true;
end;

function u1._applyMoverBaseline(p161, p162) -- Line: 1029
    -- upvalues: OwnerReplay (copy)
    local _collisionComposer = p161._collisionComposer;
    local _mapping = p161._mapping;

    if _collisionComposer == nil or _mapping == nil then
        return false;
    end;

    if p162.Epoch ~= _mapping.TopologyEpoch then
        return false;
    end;

    local v163, v164, v165, v166, v167 = _collisionComposer:ConsumeBaseline(p162.Epoch, p162.Revision, p162.ServerTick, p162.Descriptors, p162.ProgressAnchors);

    if not v163 then
        p161:_warn((`rejected mover baseline: {v164}`));

        return false;
    end;

    if v167 ~= false then
        OwnerReplay.invalidateWorld(p161);
    end;

    if v165 ~= nil then
        p161:_queueMoverReplay(v165, p162.Revision, v166);
    end;

    p161:_applyPendingMoverDeltas();

    if v165 ~= nil and p161._state ~= nil then
        return true;
    end;

    p161:_tryInstallDiscontinuity();
    p161:_installOwnerSnapshotAfterControls();

    return true;
end;

function u1._applyPendingMoverDeltas(p168) -- Line: 1065
    local _pendingMoverDeltas = p168._pendingMoverDeltas;
    p168._pendingMoverDeltas = {};

    for i, v in _pendingMoverDeltas do
        if not p168:_applyMoverDelta(v) then
            for i2 = i + 1, #_pendingMoverDeltas do
                p168._pendingMoverDeltas[#p168._pendingMoverDeltas + 1] = _pendingMoverDeltas[i2];
                local _ = i2;
            end;

            return;
        end;
    end;
end;

function u1._markMoverRevisionValidated(p169: table, p170: number) -- Line: 1078
    local _reconciler = p169._reconciler;

    if _reconciler == nil then
        return false;
    end;

    local v171, v172 = _reconciler:markMoverRevisionValidated(p170);

    if not v171 then
        p169:_warn((`could not validate mover revision: {v172 or "unknown"}`));
    end;

    return v171;
end;

function u1._applyMoverDelta(p173, p174) -- Line: 1090
    local _collisionComposer = p173._collisionComposer;
    local _mapping = p173._mapping;

    if _collisionComposer == nil or _mapping == nil then
        p173:_deferMoverDelta(p174);

        return false;
    end;

    if p174.Epoch ~= _mapping.TopologyEpoch then
        return false;
    end;

    local v175, v176, v177, v178;

    if p174.Kind == "MoverProgress" then
        v175, v176, v177, v178 = _collisionComposer:ConsumeProgress(p174.Epoch, p174.Revision, p174.ServerTick, p174.Streams);
    else
        v175, v176, v177, v178 = _collisionComposer:ConsumeDelta(p174.Epoch, p174.Revision, p174.ServerTick, p174.Descriptors);
    end;

    if v176 == "MoverBaselineRequired" then
        p173:_deferMoverDelta(p174);

        return false;
    end;

    if v176 == nil then
        if v175 == nil then
            if v177 then
                if p173._pendingMoverReplayTick == nil then
                    p173:_markMoverRevisionValidated(p174.Revision);
                else
                    p173._pendingMoverReplayRevision = p174.Revision;
                end;
            end;

            return true;
        end;

        p173:_queueMoverReplay(v175, p174.Revision, v178);

        return true;
    end;

    p173:_warn((`rejected mover delta: {v176}`));
    p173:_sendMappingRequest(_mapping.Generation);

    return false;
end;

function u1._queueMoverReplay(p179: table, p180: number, p181: number, p182: table?) -- Line: 1133
    -- upvalues: OwnerReplay (copy), Serial (copy)
    OwnerReplay.invalidateWorldFromTick(p179, p180, p181);
    local _pendingMoverReplayTick = p179._pendingMoverReplayTick;

    if _pendingMoverReplayTick == nil or Serial.deltaUInt32(p180, _pendingMoverReplayTick) < 0 then
        p179._pendingMoverReplayTick = p180;
    end;

    local _pendingMoverReplayRevision = p179._pendingMoverReplayRevision;

    if _pendingMoverReplayRevision == nil or Serial.deltaUInt32(p181, _pendingMoverReplayRevision) > 0 then
        p179._pendingMoverReplayRevision = p181;
    end;

    if p182 ~= nil then
        for i in p182 do
            p179._pendingMoverReplayIds[i] = true;
        end;
    end;
end;

function u1._flushPendingMoverReplay(p183) -- Line: 1151
    -- upvalues: Serial (copy)
    local _pendingMoverReplayTick = p183._pendingMoverReplayTick;

    if _pendingMoverReplayTick == nil then
        return false;
    end;

    local _pendingMoverReplayRevision = p183._pendingMoverReplayRevision;
    local _pendingMoverReplayIds = p183._pendingMoverReplayIds;
    p183._pendingMoverReplayTick = nil;
    p183._pendingMoverReplayRevision = nil;
    p183._pendingMoverReplayIds = {};
    local _mapping = p183._mapping;

    if _mapping == nil then
        return false;
    end;

    local _predictionRing = p183._predictionRing;
    local v184;

    if _predictionRing == nil then
        v184 = nil;
    else
        v184 = _predictionRing:newestCommandNumber();
    end;

    local v185;

    if v184 == nil then
        v185 = nil;
    else
        v185 = _predictionRing:get(v184);
    end;

    local _collisionComposer = p183._collisionComposer;
    local v186;

    if _predictionRing == nil or (v185 == nil or Serial.deltaUInt32(v185.ServerTick, _pendingMoverReplayTick) < 0) then
        v186 = false;
    else
        v186 = (next(_pendingMoverReplayIds) == nil or (_collisionComposer == nil or type(_collisionComposer.IsPredictionStateAffected) ~= "function")) and true or _predictionRing:anyEntryAtOrAfterServerTick(_pendingMoverReplayTick, function(p187) -- Line: 1174
            -- upvalues: _collisionComposer (copy), _pendingMoverReplayIds (copy)
            return _collisionComposer:IsPredictionStateAffected(_pendingMoverReplayIds, p187.PostState, p187.PostSupport);
        end);
    end;

    if not v186 then
        if _pendingMoverReplayRevision ~= nil then
            p183:_markMoverRevisionValidated(_pendingMoverReplayRevision);
        end;

        return false;
    end;

    local v188 = p183._pendingDiscontinuity ~= nil;
    p183:_tryInstallDiscontinuity();

    if v188 then
        v188 = p183._pendingDiscontinuity == nil;
    end;

    local _pendingOwnerSnapshot = p183._pendingOwnerSnapshot;

    if _pendingOwnerSnapshot ~= nil and p183._state ~= nil then
        p183._pendingOwnerSnapshot = nil;
        v188 = p183:_handleOwnerSnapshot(_pendingOwnerSnapshot, true);

        if p183._pendingReconciliationInstall ~= nil then
            p183._pendingReconciliationInstall.MoverRevisionToValidate = _pendingMoverReplayRevision;

            return true;
        end;
    end;

    if v186 and not v188 then
        local _lastAcceptedOwnerSnapshot = p183._lastAcceptedOwnerSnapshot;

        if _lastAcceptedOwnerSnapshot ~= nil then
            local v189;
            v188, v189 = p183:_installSnapshot(_lastAcceptedOwnerSnapshot, false, true, nil, nil, _pendingMoverReplayTick);

            if v189 == "ReplayPending" then
                local _pendingReconciliationInstall = p183._pendingReconciliationInstall;

                if _pendingReconciliationInstall ~= nil then
                    _pendingReconciliationInstall.MoverRevisionToValidate = _pendingMoverReplayRevision;
                end;

                return true;
            end;
        end;

        if not v188 then
            p183:_setStatus("WaitingForAuthority", "MoverChangedBeforePredictedTail");
            p183:_sendMappingRequest(_mapping.Generation);
        end;
    end;

    if v188 and _pendingMoverReplayRevision ~= nil then
        p183:_markMoverRevisionValidated(_pendingMoverReplayRevision);
    end;

    return v188;
end;

function u1._applyDamageTagForStep(p190, p191) -- Line: 1222
    -- upvalues: Serial (copy), clone (copy), DamageTag (copy)
    local v192 = Serial.addUInt32(p191.MovementTick, 1);
    local v193 = p190._damageTagsByMovementTick[v192];

    if v193 == nil then
        return p191;
    end;

    local v194 = clone(p191);
    v194.VelocityModifier = DamageTag.apply(v194.VelocityModifier, v193);

    return v194;
end;

function u1._stateForCommand(p195: table, p196: any, p197: any, p198: number, p199: boolean) -- Line: 1233
    -- upvalues: forCommand (copy), ActionLockTimeline (copy)
    return forCommand(p196, p197, p198, p195._options.ResolveBaseMoveSpeed, p199, ActionLockTimeline.isLockedAt(p195._actionLocks, p198));
end;

function u1._pruneDamageTagsThrough(p200: table, p201: number) -- Line: 1249
    -- upvalues: Serial (copy)
    for i in p200._damageTagsByMovementTick do
        if Serial.deltaUInt32(p201, i) >= 0 then
            p200._damageTagsByMovementTick[i] = nil;
        end;
    end;

    local _pendingDamageTagReplayMovementTick = p200._pendingDamageTagReplayMovementTick;

    if _pendingDamageTagReplayMovementTick ~= nil and Serial.deltaUInt32(p201, _pendingDamageTagReplayMovementTick) >= 0 then
        p200._pendingDamageTagReplayMovementTick = nil;
    end;
end;

function u1._queueDamageTag(p202, p203) -- Line: 1261
    -- upvalues: Serial (copy), DamageTag (copy)
    local _mapping = p202._mapping;

    if _mapping == nil or p203.Generation ~= _mapping.Generation then
        if p202._retiredGeneration ~= p203.Generation then
            p202:_sendMappingRequest(p203.Generation);
        end;

        return;
    end;

    local _lastAcceptedOwnerSnapshot = p202._lastAcceptedOwnerSnapshot;

    if _lastAcceptedOwnerSnapshot ~= nil and Serial.deltaUInt32(_lastAcceptedOwnerSnapshot.State.MovementTick, p203.ApplyMovementTick) >= 0 then
        return;
    end;

    local v204 = p202._damageTagsByMovementTick[p203.ApplyMovementTick];
    local v205;

    if v204 == nil then
        v205 = p203.VelocityModifier;
    else
        v205 = DamageTag.apply(v204, p203.VelocityModifier);
    end;

    if v204 == v205 then
        return;
    end;

    p202._damageTagsByMovementTick[p203.ApplyMovementTick] = v205;
    local _reconciler = p202._reconciler;

    if _reconciler ~= nil then
        _reconciler:invalidatePendingReplayFromMovementTick(p203.ApplyMovementTick);
    end;

    local v206;

    if p202._state == nil then
        v206 = nil;
    else
        v206 = p202._state.MovementTick;
    end;

    if v206 == nil or Serial.deltaUInt32(v206, p203.ApplyMovementTick) < 0 then
        return;
    end;

    local _pendingDamageTagReplayMovementTick = p202._pendingDamageTagReplayMovementTick;
    local v207;

    if _lastAcceptedOwnerSnapshot == nil then
        v207 = _pendingDamageTagReplayMovementTick;
    else
        v207 = _lastAcceptedOwnerSnapshot.State.MovementTick;
    end;

    if _pendingDamageTagReplayMovementTick == nil or (v207 == nil or Serial.deltaUInt32(p203.ApplyMovementTick, v207) < Serial.deltaUInt32(_pendingDamageTagReplayMovementTick, v207)) then
        p202._pendingDamageTagReplayMovementTick = p203.ApplyMovementTick;
    end;
end;

function u1._flushPendingDamageTagReplay(p208) -- Line: 1306
    -- upvalues: DamageTagReplay (copy)
    return DamageTagReplay.flush(p208);
end;

function u1._drainPendingCollisionControls(p209) -- Line: 1310
    if p209._pendingReconciliationInstall ~= nil then
        return;
    end;

    local _pendingBaseline = p209._pendingBaseline;

    if _pendingBaseline ~= nil and not p209:_applyBaseline(_pendingBaseline) then
        return;
    end;

    if p209._timeline == nil or p209._timeline:needsBaseline() then
        return;
    end;

    local _pendingDeltas = p209._pendingDeltas;
    p209._pendingDeltas = {};

    for i, v in _pendingDeltas do
        if not p209:_applyDelta(v) or p209._pendingReconciliationInstall ~= nil then
            for i2 = i + 1, #_pendingDeltas do
                p209._pendingDeltas[#p209._pendingDeltas + 1] = _pendingDeltas[i2];
                local _ = i2;
            end;

            if p209._pendingReconciliationInstall ~= nil then
                return;
            end;

            break;
        end;
    end;

    local _pendingMoverBaseline = p209._pendingMoverBaseline;

    if _pendingMoverBaseline ~= nil then
        p209._pendingMoverBaseline = nil;
        p209:_applyMoverBaseline(_pendingMoverBaseline);

        if p209._pendingReconciliationInstall ~= nil then
            return;
        end;
    end;

    p209:_applyPendingMoverDeltas();
    p209:_flushPendingMoverReplay();
    p209:_tryInstallDiscontinuity();
    p209:_installOwnerSnapshotAfterControls();
end;

function u1._installOwnerSnapshotAfterControls(p210) -- Line: 1350
    local _pendingOwnerSnapshot = p210._pendingOwnerSnapshot;

    if _pendingOwnerSnapshot ~= nil and (p210._state ~= nil and p210:_remoteContactFrameReady(_pendingOwnerSnapshot)) then
        p210._pendingOwnerSnapshot = nil;
        p210:_handleOwnerSnapshot(_pendingOwnerSnapshot);
    end;
end;

function u1._remoteContactFrameReady(p211, p212) -- Line: 1359
    -- upvalues: Serial (copy)
    local _mapping = p211._mapping;

    if _mapping == nil or not _mapping.PlayerCollisionsEnabled then
        return true;
    end;

    local _remoteBuffer = p211._remoteBuffer;
    local v213;

    if _remoteBuffer == nil then
        v213 = nil;
    else
        v213 = _remoteBuffer:latestCompleteServerTick();
    end;

    local v214;

    if v213 == nil then
        v214 = false;
    else
        v214 = Serial.deltaUInt32(v213, p212.ServerTick) >= 0;
    end;

    return v214;
end;

function u1._composeWorld(p215: table, p216: number, p217: number?, p218: number?, p219: any, p220: boolean?, p221: any, p222: any) -- Line: 1369
    -- upvalues: WorldComposer (copy)
    return WorldComposer.compose(p215, p216, p217, p218, p219, p220, p221, p222);
end;

function u1._resolveSupportMotion(p223, p224, p225, p226, p227) -- Line: 1390
    -- upvalues: Enums (copy), PlayerContactAdapter (copy)
    local v228 = p227 or p223._remoteBuffer;

    if v228 ~= nil and p226.Kind == Enums.SupportKind.Player then
        return PlayerContactAdapter.resolvePlayerSupportMotion(p225, p226, v228, p224.ServerTick, assert(p223._config).StepSeconds);
    end;

    local ResolveSupportMotion = p224.Composed.ResolveSupportMotion;

    if ResolveSupportMotion == nil then
        return nil;
    end;

    return ResolveSupportMotion(p226);
end;

function u1._predictCourseTeleport(p229, p230, p231, p232, p233, p234) -- Line: 1413
    -- upvalues: RootFrame (copy), Vector3_new_ret (copy), CourseTeleportPrediction (copy), Players (copy), TeleportState (copy)
    local v235 = RootFrame.stateToRootPosition(p230, nil, p234) + Vector3_new_ret;
    local v236 = RootFrame.stateToRootPosition(p231, nil, p234) + Vector3_new_ret;

    if (v236 - v235).Magnitude > 64 then
        return p231, p232, nil;
    end;

    local v237 = CourseTeleportPrediction.firstCrossed(v235, v236, Players.LocalPlayer:GetAttribute("Team"));

    if v237 == nil then
        return p231, p232, nil;
    end;

    local v238, v239 = TeleportState.place(p231, v237.Feet, true, p234, p233.Composed.Query);

    return v238, v239, v237;
end;

function u1._simulate(p240, p241, p242, p243, p244, p245, p246) -- Line: 1435
    -- upvalues: RuntimeSettings (copy), PlayerContactAdapter (copy), Simulation (copy), CourseStartSpeedClamp (copy), DeterminismTrace (copy)
    local v247 = assert(p240._config);
    local v248 = assert(p240._mapping);
    local v249 = p246 or assert(p240._remoteBuffer);
    local v250 = p240:_resolveSupportMotion(p244, p241, p242, p246);
    local MovementConfig = RuntimeSettings.getMovementConfig(v247.SimulationHz);
    local v251, v252 = PlayerContactAdapter.bindStanceProbe(v248, p244.ServerTick, v249, MovementConfig);
    local v253, v254, v255 = Simulation.step(p241, p242, p243, v247.StepSeconds, p244.Composed.Query, v250, MovementConfig, p245, v251);
    CourseStartSpeedClamp.apply(p241.Position, v253);

    if not v248.PlayerCollisionsEnabled then
        DeterminismTrace.checkpoint(p245, "runtime.playerContacts.final", v253, v254, nil);
        p240._traceCapture:finish(p245);
        local v256, v257, v258 = p240:_predictCourseTeleport(p241, v253, v254, p244, MovementConfig);

        return v256, v257, v255, {}, 0, false, Vector3.new(0, 0, 0), v258;
    end;

    local Position = v253.Position;
    local v259 = PlayerContactAdapter.solve(p241, p242, v253, v254, v255, v248, p244.ServerTick, v249, p244.Composed.Query, p244.Composed.CanOccupyAtEnd, MovementConfig, p245);

    if v252 ~= nil then
        for i in v252 do
            v259.ContactActorIds[i] = true;
            v259.NearbyPlayer = true;
        end;
    end;

    DeterminismTrace.checkpoint(p245, "runtime.playerContacts.final", v259.State, v259.Support, nil);
    p240._traceCapture:finish(p245);
    local v260, v261, v262 = p240:_predictCourseTeleport(p241, v259.State, v259.Support, p244, MovementConfig);

    return v260, v261, v259.Events, v259.ContactActorIds, v259.ExternalDisplacement, v259.NearbyPlayer, v259.State.Position - Position, v262;
end;

local function predictionDependencyMask(p263: any, p264: any, p265: any, p266: any, p267: any, p268: table, p269: boolean) -- Line: 1505
    -- upvalues: Enums (copy), PredictionRing (copy)
    local v270 = 0;

    if p266.Kind == Enums.SupportKind.Player or (p267.Kind == Enums.SupportKind.Player or (next(p268) ~= nil or p269)) then
        v270 = bit32.bor(v270, PredictionRing.Dependency.Player);
    end;

    local MoverSensitiveAt = p263.Composed.MoverSensitiveAt;

    if MoverSensitiveAt ~= nil and (MoverSensitiveAt(p264.Position, p264.Stance) or MoverSensitiveAt(p265.Position, p265.Stance)) then
        v270 = bit32.bor(v270, PredictionRing.Dependency.Mover);
    end;

    return v270;
end;

function u1._rememberJumpEvent(p271: table, p272: number) -- Line: 1536
    -- upvalues: Serial (copy)
    if not Serial.isUInt32(p272) or p272 == Serial.UInt32Max then
        return false;
    end;

    if p271._seenJumpCommands[p272] then
        return false;
    end;

    p271._seenJumpCommands[p272] = true;
    local _seenJumpOrder = p271._seenJumpOrder;
    _seenJumpOrder[#_seenJumpOrder + 1] = p272;

    if #_seenJumpOrder > 64 then
        local table_remove_ret = table.remove(_seenJumpOrder, 1);

        if table_remove_ret ~= p271._lastAuthoritativeJumpCommand then
            p271._seenJumpCommands[table_remove_ret] = nil;
        end;
    end;

    return true;
end;

function u1._dispatchStepEvents(p273: table, p274: any, p275: number) -- Line: 1555
    if p274.Jumped and not p273:_rememberJumpEvent(p275) then
        p274.Jumped = false;
    end;

    local OnStepEvents = p273._options.OnStepEvents;

    if OnStepEvents ~= nil then
        OnStepEvents(p274, p273:_presentationContext());
    end;
end;

function u1._recoverAuthoritativeJump(p276, p277) -- Line: 1566
    -- upvalues: Serial (copy)
    local LastJumpCommandNumber = p277.State.LastJumpCommandNumber;

    if LastJumpCommandNumber == Serial.UInt32Max or LastJumpCommandNumber == p276._lastAuthoritativeJumpCommand then
        return;
    end;

    p276._lastAuthoritativeJumpCommand = LastJumpCommandNumber;

    if p276._seenJumpCommands[LastJumpCommandNumber] then
        return;
    end;

    p276:_dispatchStepEvents({
        Jumped = true,
        Landed = false,
        LeftGround = true,
        ImpactVelocityY = nil,
        Blocked = false,
        StartSolid = false
    }, LastJumpCommandNumber);
end;

local function simulateReplayStep(p278: any, p279: number, p280: any, p281: any, p282: any, p283: any, p284: any, p285: any) -- Line: 1586
    -- upvalues: serverTimeAtTick (copy), predictionDependencyMask (copy)
    local v286 = p278._traceCapture:begin(p279, p283.CommandNumber, p284.ServerTick);
    local v287 = serverTimeAtTick(p280, p284.ServerTick, assert(p278._config).StepSeconds);
    local v288 = p278:_stateForCommand(p278:_applyDamageTagForStep(p281), p283, v287, true);
    local v289, v290, _, v291, _, v292 = p278:_simulate(v288, p282, p283, p284, v286, p285);

    return v289, v290, predictionDependencyMask(p284, v288, v289, p282, v290, v291, v292), v291;
end;

function u1._commitSnapshotInstall(p293: table, p294: any, p295: any, p296: any, p297: boolean, p298: table) -- Line: 1608
    -- upvalues: annotateReconciliation (copy), RootFrame (copy), clone (copy), cloneSupport (copy), Serial (copy)
    local _state = p293._state;
    local _support = p293._support;
    local _lastPredictedServerTick = p293._lastPredictedServerTick;
    local _lastAcceptedOwnerSnapshot = p293._lastAcceptedOwnerSnapshot;
    p295.Metrics.PlayerContactCorrection = p297;
    annotateReconciliation(p295.Metrics, p295, p294, p296, _state, _support, _lastPredictedServerTick, _lastAcceptedOwnerSnapshot);
    p293._traceCapture:onSnapshotCommitted(p294, p296, p295.Metrics, p293._diagnostics:reportingEnabled());
    local v299 = p293:_canPredict();
    local v300 = p293._accumulatorSeconds / assert(p293._config).StepSeconds;
    local math_clamp_ret = math.clamp(v300, 0, 1);
    local v301;

    if p293._presentedState == nil or p293._previousPresentedState == nil then
        v301 = nil;
    else
        v301 = RootFrame.cframe(p293._previousPresentedState):Lerp(RootFrame.cframe(p293._presentedState), math_clamp_ret).Position;
    end;

    p293._state = p295.State;
    p293._support = p295.Support;
    local v302;

    if _state == nil then
        v302 = (1 / 0);
    else
        local math_sin_ret = math.sin(p295.State.LookYaw - _state.LookYaw);
        local math_cos_ret = math.cos(p295.State.LookYaw - _state.LookYaw);
        local math_atan2_ret = math.atan2(math_sin_ret, math_cos_ret);
        v302 = math.abs(math_atan2_ret);
    end;

    local v303 = (_state == nil or ((p295.State.Position - _state.Position).Magnitude > 0.0001 or p295.State.Stance ~= _state.Stance)) and true or v302 > 0.0001;

    if _state == nil or (p293._presentedState == nil or p293._previousPresentedState == nil) then
        p293:_refreshPresentedState();
    elseif v303 then
        local v304 = clone(p293._previousPresentedState);
        v304.Position = v304.Position + (p295.State.Position - _state.Position);
        v304.LookYaw = v304.LookYaw + (p295.State.LookYaw - _state.LookYaw);
        p293:_refreshPresentedState(v304);
    elseif p295.Metrics.ReconciliationMode ~= "Reuse" then
        p293._presentedState = clone(p295.State);
        p293._presentedSupport = cloneSupport(p295.Support);
    end;

    if v301 ~= nil then
        local Position = RootFrame.cframe(assert(p293._previousPresentedState)):Lerp(RootFrame.cframe(assert(p293._presentedState)), math_clamp_ret).Position;
        p295.Metrics.PresentationPositionDelta = Position - v301;
    end;

    p293._lastPredictedServerTick = p295.TailServerTick;
    p293._contactActorIds = p298;
    p293._lastAcceptedOwnerSnapshot = p294;
    p293:_pruneDamageTagsThrough(p294.State.MovementTick);
    local _pendingDamageTagReplayMovementTick = p293._pendingDamageTagReplayMovementTick;

    if p295.ReplayCount > 0 and (_pendingDamageTagReplayMovementTick ~= nil and Serial.deltaUInt32(p295.State.MovementTick, _pendingDamageTagReplayMovementTick) >= 0) then
        p293._pendingDamageTagReplayMovementTick = nil;
    end;

    local _pendingCommandResyncThrough = p293._pendingCommandResyncThrough;

    if _pendingCommandResyncThrough ~= nil and Serial.deltaUInt32(p294.LastProcessedCommand, _pendingCommandResyncThrough) >= 0 then
        p293._pendingCommandResyncThrough = nil;
        p293._commandResyncRequestedAt = 0;
    end;

    p293:_recoverAuthoritativeJump(p294);
    p293._lastOwnerAppliedAt = os.clock();
    p293._uplink:onOwnerApplied(p294.LastProcessedCommand);
    p293._diagnostics:recordOwnerApplied(p294, p295, p296);

    if not v299 then
        local v305 = assert(p293._config);
        p293._accumulatorSeconds = math.min(p293._accumulatorSeconds, v305.StepSeconds * 0.999999);
        p293._discardNextAdvanceDelta = true;
    end;

    p293:_setStatus("Running", nil);
    local OnReconciled = p293._options.OnReconciled;

    if OnReconciled ~= nil then
        OnReconciled(p295.Metrics, p293:_presentationContext());
    end;

    return true, nil;
end;

function u1._installSnapshot(u306: table, u307: any, p308: boolean, p309: boolean?, p310: boolean?, p311: function?, p312: number?) -- Line: 1711
    -- upvalues: OwnerRecovery (copy), OwnerReplay (copy), Serial (copy), simulateReplayStep (copy), serverTimeAtTick (copy)
    local _mapping = u306._mapping;
    local _reconciler = u306._reconciler;
    local _commandStream = u306._commandStream;

    if _mapping == nil or (u306._timeline == nil or (_reconciler == nil or _commandStream == nil)) then
        return false, "GenerationContextUnavailable";
    end;

    if u307.Generation ~= _mapping.Generation then
        return false, "GenerationMismatch";
    end;

    if u307.Topology.Epoch ~= _mapping.TopologyEpoch or u307.Topology.Fingerprint ~= _mapping.TopologyFingerprint then
        return false, "TopologyMismatch";
    end;

    if not (p308 or p309) then
        local v313, v314 = OwnerRecovery.prepare(u306, u307);

        if not v313 then
            return false, v314;
        end;
    end;

    if p309 and p312 == nil then
        _reconciler:discardReplayContinuation();
    end;

    local v315;

    if p309 then
        v315 = p312;
    else
        v315 = nil;
    end;

    local v316 = OwnerReplay.checkWorld(u306, u307, v315);

    if v316 ~= nil then
        return false, v316;
    end;

    if p308 then
        if u307.LastProcessedCommand ~= Serial.UInt32Max then
            u306:_sendMappingRequest(_mapping.Generation);

            return false, "InitialDiscontinuityDoesNotPrecedeCommandZero";
        end;

        _commandStream:reset(_mapping);
        _reconciler:reset(_mapping);
    end;

    local v317;

    if u306._predictionRing then
        v317 = u306._predictionRing:get(u307.LastProcessedCommand) or nil;
    else
        v317 = nil;
    end;

    local v318 = u306:_playerContactNearStateAtTick(u307.State, u307.ServerTick);

    if not v318 then
        if v317 == nil then
            v318 = false;
        else
            v318 = u306:_playerContactNearStateAtTick(v317.PostState, u307.ServerTick);
        end;
    end;

    local u319 = {};
    local u320 = nil;
    local u321 = nil;
    local v322 = {
        WorkSeconds = 0,
        SliceCount = 0,
        MaximumSliceSeconds = 0,
        StartedAt = os.clock()
    };
    local StartedAt = v322.StartedAt;
    debug.profilebegin("MovementV2.Client.ReconciliationReplay");
    local v342, v343 = _reconciler:accept(u307, function(p323, p324, p325) -- Line: 1768
        -- upvalues: u320 (ref), _mapping (copy), u306 (copy), u321 (ref)
        if u320 == nil and (_mapping.PlayerCollisionsEnabled or u306._collisionComposer ~= nil) then
            u320 = assert(u306._remoteBuffer):captureCollisionFrame();
        end;

        local _collisionComposer = u306._collisionComposer;

        if u321 == nil and (_collisionComposer ~= nil and type(_collisionComposer.ForkPrediction) == "function") then
            u321 = _collisionComposer:ForkPrediction();
        end;

        local v326, v327 = u306:_composeWorld(p323, nil, nil, p325, nil, u320, u321);

        if v326 == nil then
            return nil, nil, v327;
        end;

        return v326, v326.Destructibles.Revision, nil;
    end, function(p328, p329, p330, p331, p332, p333, p334) -- Line: 1784
        -- upvalues: simulateReplayStep (ref), u306 (copy), _mapping (copy), u307 (copy), u320 (ref), u319 (ref)
        local v335, v336, v337, v338 = simulateReplayStep(u306, _mapping.Generation, u307, p328, p329, p330, p334, u320);
        u319 = v338;

        return v335, v336, v337;
    end, p309, v318, u306._reconciliationReplayBudget, p310, p312, function(p339, p340, p341) -- Line: 1803
        -- upvalues: serverTimeAtTick (ref), u307 (copy), u306 (copy)
        return u306:_stateForCommand(p339, p340, serverTimeAtTick(u307, p341, assert(u306._config).StepSeconds), true) == p339;
    end);
    debug.profileend();
    local v344 = os.clock() - StartedAt;
    local math_max_ret = math.max(v344, 0);
    v322.WorkSeconds = v322.WorkSeconds + math_max_ret;
    v322.SliceCount = v322.SliceCount + 1;
    v322.MaximumSliceSeconds = math.max(v322.MaximumSliceSeconds, math_max_ret);

    if v342 == nil then
        if v343 == "ReplayPending" then
            u306._pendingReconciliationInstall = {
                MoverRevisionToValidate = nil,
                Snapshot = u307,
                PredictedAtAck = v317,
                PlayerContactAtAck = v318,
                Timing = v322,
                CollisionFrame = u320,
                CollisionComposer = u321,
                FreshCollisionFrames = {}
            };

            if p311 ~= nil then
                p311();
            end;
        end;

        return false, v343;
    end;

    if u321 ~= nil then
        u306._collisionComposer:CommitPrediction(u321);
    end;

    if p311 ~= nil then
        p311();
    end;

    local Metrics = v342.Metrics;
    Metrics.ReconciliationWorkSeconds = v322.WorkSeconds;
    local v345 = os.clock() - v322.StartedAt;
    Metrics.ReconciliationElapsedSeconds = math.max(v345, v322.WorkSeconds);
    Metrics.ReconciliationSliceCount = v322.SliceCount;
    Metrics.ReconciliationMaximumSliceSeconds = v322.MaximumSliceSeconds;

    return u306:_commitSnapshotInstall(u307, v342, v317, v318, u319);
end;

function u1._resumePendingReconciliation(u346) -- Line: 1838
    -- upvalues: OwnerReplay (copy), simulateReplayStep (copy), Serial (copy)
    local v347, v348, v349 = OwnerReplay.tryAdvance(u346);

    if v347 then
        return v348 == true, v349;
    end;

    local _pendingReconciliationInstall = u346._pendingReconciliationInstall;
    local _reconciler = u346._reconciler;
    local _mapping = u346._mapping;

    if _pendingReconciliationInstall == nil or (_reconciler == nil or _mapping == nil) then
        return false, "ReconciliationReplayUnavailable";
    end;

    if _pendingReconciliationInstall.Snapshot.Generation ~= _mapping.Generation then
        _reconciler:cancelPendingReplay();
        u346._pendingReconciliationInstall = nil;

        return false, "GenerationMismatch";
    end;

    local u350 = {};
    local os_clock_ret = os.clock();
    debug.profilebegin("MovementV2.Client.ReconciliationReplay");
    local v369, v370 = _reconciler:resume(function(p351, p352, p353, p354, p355) -- Line: 1858
        -- upvalues: _pendingReconciliationInstall (copy), u346 (copy)
        local v356, v357 = u346:_composeWorld(p351, nil, nil, p353, nil, _pendingReconciliationInstall.FreshCollisionFrames[p355] or _pendingReconciliationInstall.CollisionFrame, _pendingReconciliationInstall.CollisionComposer);

        if v356 == nil then
            return nil, nil, v357;
        end;

        return v356, v356.Destructibles.Revision, nil;
    end, function(p358, p359, p360, p361, p362, p363, p364) -- Line: 1866
        -- upvalues: simulateReplayStep (ref), u346 (copy), _mapping (copy), _pendingReconciliationInstall (copy), u350 (ref)
        local v365, v366, v367, v368 = simulateReplayStep(u346, _mapping.Generation, _pendingReconciliationInstall.Snapshot, p358, p359, p360, p364, _pendingReconciliationInstall.FreshCollisionFrames[p360.CommandNumber] or _pendingReconciliationInstall.CollisionFrame);
        u350 = v368;

        return v365, v366, v367;
    end, u346._reconciliationReplayBudget);
    debug.profileend();
    local Timing = _pendingReconciliationInstall.Timing;
    local v371 = os.clock() - os_clock_ret;
    local math_max_ret = math.max(v371, 0);
    Timing.WorkSeconds = Timing.WorkSeconds + math_max_ret;
    Timing.SliceCount = Timing.SliceCount + 1;
    Timing.MaximumSliceSeconds = math.max(Timing.MaximumSliceSeconds, math_max_ret);

    if v369 == nil then
        if v370 == "ReplayPending" then
            local v372 = _reconciler:retiredReplayCommandNumber();

            if v372 ~= nil and v372 ~= _pendingReconciliationInstall.CollisionFramesRetiredThrough then
                for i in _pendingReconciliationInstall.FreshCollisionFrames do
                    if Serial.deltaUInt32(i, v372) <= 0 then
                        _pendingReconciliationInstall.FreshCollisionFrames[i] = nil;
                    end;
                end;

                _pendingReconciliationInstall.CollisionFramesRetiredThrough = v372;
            end;

            return false, v370;
        end;

        _reconciler:cancelPendingReplay();
        u346._pendingReconciliationInstall = nil;

        return false, v370;
    end;

    u346._pendingReconciliationInstall = nil;

    if _pendingReconciliationInstall.CollisionComposer ~= nil then
        u346._collisionComposer:CommitPrediction(_pendingReconciliationInstall.CollisionComposer);
    end;

    local Metrics = v369.Metrics;
    local Timing2 = _pendingReconciliationInstall.Timing;
    Metrics.ReconciliationWorkSeconds = Timing2.WorkSeconds;
    local v373 = os.clock() - Timing2.StartedAt;
    Metrics.ReconciliationElapsedSeconds = math.max(v373, Timing2.WorkSeconds);
    Metrics.ReconciliationSliceCount = Timing2.SliceCount;
    Metrics.ReconciliationMaximumSliceSeconds = Timing2.MaximumSliceSeconds;
    local v374, v375 = u346:_commitSnapshotInstall(_pendingReconciliationInstall.Snapshot, v369, _pendingReconciliationInstall.PredictedAtAck, _pendingReconciliationInstall.PlayerContactAtAck, u350);

    if v374 and u346._pendingDiscontinuity == _pendingReconciliationInstall.Snapshot then
        u346._pendingDiscontinuity = nil;
    end;

    if v374 and _pendingReconciliationInstall.MoverRevisionToValidate ~= nil then
        u346:_markMoverRevisionValidated(_pendingReconciliationInstall.MoverRevisionToValidate);
    end;

    return v374, v375;
end;

function u1._tryInstallDiscontinuity(p376) -- Line: 1921
    if p376._pendingReconciliationInstall ~= nil then
        return;
    end;

    local _pendingDiscontinuity = p376._pendingDiscontinuity;

    if _pendingDiscontinuity == nil then
        if p376._state == nil and (p376._timeline ~= nil and not p376._timeline:needsBaseline()) then
            p376:_setStatus("WaitingForState", "ReliableDiscontinuityUnavailable");
        end;

        return;
    end;

    local v377, v378 = p376:_installSnapshot(_pendingDiscontinuity, p376._state == nil);

    if v377 then
        p376._pendingDiscontinuity = nil;
        p376:_installOwnerSnapshotAfterControls();

        return;
    end;

    if v378 == "SnapshotNotNewer" then
        p376._pendingDiscontinuity = nil;

        return;
    end;

    if v378 == "ReplayPending" then
        return;
    end;

    if v378 ~= "CommandLeadResync" and (v378 ~= "BaselineRequired" and (v378 ~= "DestructibleFrameOutsideRetention" and (v378 ~= "DestructibleRevisionMismatch" and (v378 ~= "MoverBaselineRequired" and (v378 ~= "MoverRevisionUnavailable" and (v378 ~= "MoverFrameOutsideRetention" and v378 ~= "GenerationContextUnavailable")))))) then
        p376:_warn((`could not install reliable discontinuity: {v378}`));
    end;
end;

function u1._handleOwnerSnapshot(p379: table, p380: any, p381: boolean?) -- Line: 1954
    -- upvalues: OwnerCommandFeedback (copy)
    local _mapping = p379._mapping;

    if _mapping == nil or p380.Generation ~= _mapping.Generation then
        p379:_sendMappingRequest(p380.Generation);

        return false;
    end;

    OwnerCommandFeedback.observe(p379, p380, os.clock());

    if p379._pendingReconciliationInstall ~= nil then
        p379:_queueOwnerSnapshot(p380);

        return false;
    end;

    if p379._state == nil then
        p379._pendingOwnerSnapshot = p380;
        p379:_sendMappingRequest(p380.Generation);

        return false;
    end;

    local v382, v383 = p379:_installSnapshot(p380, false, nil, p381);

    if v382 then
        return true;
    end;

    if v383 == "SnapshotNotNewer" or (v383 == "CommandLeadResync" or (v383 == "DestructibleFrameOutsideRetention" or v383 == "ReplayPending")) then
        return false;
    end;

    if v383 == "BaselineRequired" then
        p379._pendingOwnerSnapshot = p380;
        p379:_setStatus("WaitingForBaseline", v383);
    elseif v383 == "DestructibleRevisionMismatch" then
        p379._pendingOwnerSnapshot = p380;
        p379:_setStatus("WaitingForAuthority", "AwaitingDestructibleDelta");
    elseif v383 == "MoverBaselineRequired" or v383 == "MoverRevisionUnavailable" then
        p379._pendingOwnerSnapshot = p380;
        p379:_setStatus("WaitingForAuthority", "AwaitingMoverDescriptor");
    elseif v383 == "MoverFrameOutsideRetention" then
        p379:_sendMappingRequest(_mapping.Generation);
    else
        p379:_warn((`rejected owner snapshot: {v383}`));
    end;

    return false;
end;

function u1._queueOwnerSnapshot(p384, p385) -- Line: 2000
    -- upvalues: OwnerCommandFeedback (copy), OwnerRecovery (copy), Serial (copy)
    OwnerCommandFeedback.observe(p384, p385, os.clock());
    OwnerRecovery.observe(p384, p385);
    local _pendingOwnerSnapshot = p384._pendingOwnerSnapshot;

    if _pendingOwnerSnapshot == nil or (_pendingOwnerSnapshot.Generation ~= p385.Generation or Serial.isNewerUInt32(p385.Sequence, _pendingOwnerSnapshot.Sequence)) then
        p384._pendingOwnerSnapshot = p385;
    end;
end;

local function observedSimulationHz() -- Line: 2014
    -- upvalues: Workspace (copy), Config (copy)
    local Attribute = Workspace:GetAttribute(Config.SimulationHzAttribute);

    if typeof(Attribute) == "number" then
        return Attribute;
    end;

    return Config.DefaultSimulationHz;
end;

function u1._ensureObserverRemoteStreams(p386, p387) -- Line: 2020
    -- upvalues: Workspace (copy), Config (copy), Mapping (copy)
    if p386._mapping ~= nil then
        return false;
    end;

    local _observerMapping = p386._observerMapping;
    local _remoteBuffer = p386._remoteBuffer;

    if _observerMapping ~= nil and (_remoteBuffer ~= nil and (p386._remoteClock ~= nil and (_remoteBuffer:sharesStream(_observerMapping) and (_observerMapping.TopologyEpoch == p387.Topology.Epoch and _observerMapping.TopologyFingerprint == p387.Topology.Fingerprint)))) then
        return true;
    end;

    local v388 = {
        Generation = 65535,
        ActorId = 4294967295,
        PlayerCollisionsEnabled = false
    };
    local Attribute = Workspace:GetAttribute(Config.SimulationHzAttribute);

    if typeof(Attribute) ~= "number" then
        Attribute = Config.DefaultSimulationHz;
    end;

    v388.SimulationHz = Attribute;
    v388.TopologyEpoch = p387.Topology.Epoch;
    v388.TopologyFingerprint = p387.Topology.Fingerprint;
    local v389, v390 = Mapping.validate(v388);

    if not v389 then
        p386:_warn((`could not derive observer remote mapping: {v390}`));

        return false;
    end;

    p386._observerMapping = table.freeze(v388);
    p386:_ensureRemoteStreams(v388, true);

    return true;
end;

function u1._ensureRemoteStreams(p391: table, p392: any, p393: boolean) -- Line: 2058
    -- upvalues: Players (copy), RemoteBuffer (copy), RemoteClock (copy), Config (copy)
    local _remoteBuffer = p391._remoteBuffer;
    local _remoteClock = p391._remoteClock;

    if _remoteBuffer == nil or (_remoteClock == nil or not _remoteBuffer:sharesStream(p392)) then
        p391._remoteBuffer = RemoteBuffer.new(p392);
        p391._remoteClock = RemoteClock.new(Config.derive(p392.SimulationHz), p393);

        return;
    end;

    _remoteBuffer:forgetActor(Players.LocalPlayer.UserId);
    _remoteClock:setSpectator(p393);
end;

function u1._applyRemoteSnapshot(p394, p395) -- Line: 2070
    local _mapping = p394._mapping;
    local _remoteBuffer = p394._remoteBuffer;

    if _mapping == nil then
        if not p394:_ensureObserverRemoteStreams(p395) then
            return;
        end;

        local v396 = assert(p394._remoteBuffer);
        local _, v397 = v396:pushDecoded(p395);
        local v398 = v396:latestServerTick();

        if v397 == nil and v398 ~= nil then
            local _remoteClock = p394._remoteClock;

            if _remoteClock ~= nil then
                _remoteClock:observe(v398, os.clock());
            end;
        end;

        return;
    end;

    if _remoteBuffer == nil or not (_remoteBuffer:sharesStream(_mapping) and (p395.Topology.Epoch == _mapping.TopologyEpoch and p395.Topology.Fingerprint == _mapping.TopologyFingerprint)) then
        return;
    end;

    local _, v399 = _remoteBuffer:pushDecoded(p395);

    if v399 == nil then
        local _remoteClock = p394._remoteClock;
        local v400 = _remoteBuffer:latestServerTick();

        if _remoteClock ~= nil and v400 ~= nil then
            _remoteClock:observe(v400, os.clock());
        end;
    end;

    if v399 == "RemoteBaselineRequired" then
        p394._diagnostics:recordRemoteRejected(v399);

        return;
    end;

    if v399 ~= nil and (v399 ~= "DuplicateRemoteChunk" and (v399 ~= "RemoteSnapshotTooOld" and v399 ~= "RemoteDeltaHeld")) then
        p394._diagnostics:recordRemoteRejected(v399);
        p394:_warn((`rejected remote snapshot: {v399}`));
    end;
end;

function u1._handleRemoteSnapshot(p401, p402) -- Line: 2120
    -- upvalues: RemoteSnapshotCodec (copy)
    local v403 = RemoteSnapshotCodec.decode(p402);

    if v403 == nil then
        return;
    end;

    p401._diagnostics:recordRemoteSnapshot(v403.Sequence);
    local _mapping = p401._mapping;

    if _mapping ~= nil then
        local OnRemoteSnapshotReceived = p401._options.OnRemoteSnapshotReceived;

        if OnRemoteSnapshotReceived ~= nil then
            OnRemoteSnapshotReceived(_mapping.Generation, v403.Sequence, {
                Bytes = buffer.len(p402),
                Kind = v403.Kind,
                FullActorCount = #v403.Actors,
                DeltaActorCount = #v403.Deltas,
                RemovedActorCount = #v403.RemovedActorIds,
                ChunkCount = v403.ChunkCount
            });
        end;
    end;

    p401:_applyRemoteSnapshot(v403);
end;

function u1._handleControl(p404, p405) -- Line: 2143
    -- upvalues: ControlCodec (copy), ActionLockReplay (copy), OwnerRecovery (copy)
    local v406, v407 = ControlCodec.decode(p405);

    if v406 == nil then
        p404:_warn((`rejected movement control: {v407}`));

        return;
    end;

    if v406.Kind == "Mapping" then
        p404:_applyMapping(v406.Mapping);

        return;
    end;

    if v406.Kind == "GenerationUnbound" then
        p404:retireGeneration(v406.Generation);

        return;
    end;

    if v406.Kind == "DamageTag" then
        p404:_queueDamageTag(v406);

        return;
    end;

    if v406.Kind == "ActionLocks" then
        ActionLockReplay.queue(p404, v406);

        return;
    end;

    local v408 = p404._pendingReconciliationInstall ~= nil;
    local v409 = v408 or (p404._pendingMoverBaseline ~= nil and true or #p404._pendingMoverDeltas > 0);

    if v406.Kind ~= "Discontinuity" then
        if v406.Kind == "DestructibleBaseline" then
            p404._pendingBaseline = {
                ServerTick = v406.ServerTick,
                Frame = v406.Frame
            };
            p404:_drainPendingCollisionControls();

            return;
        end;

        if v406.Kind == "DestructibleDelta" then
            local v410 = {
                Epoch = v406.Epoch,
                Revision = v406.Revision,
                ServerTick = v406.ServerTick,
                Indices = v406.Indices
            };

            if v408 or (p404._pendingBaseline ~= nil or #p404._pendingDeltas > 0) then
                p404:_deferDestructibleDelta(v410, v406.Revision);

                return;
            end;

            p404:_applyDelta(v410);

            return;
        end;

        if v406.Kind ~= "MoverBaseline" then
            if v406.Kind == "MoverDelta" or v406.Kind == "MoverProgress" then
                if v409 then
                    p404:_deferMoverDelta(v406);

                    return;
                end;

                p404:_applyMoverDelta(v406);
            end;

            return;
        end;

        if v409 then
            p404._pendingMoverBaseline = v406;

            return;
        end;

        p404:_applyMoverBaseline(v406);

        return;
    end;

    local _mapping = p404._mapping;
    local OnOwnerSnapshotReceived = p404._options.OnOwnerSnapshotReceived;

    if OnOwnerSnapshotReceived ~= nil and (_mapping ~= nil and v406.Snapshot.Generation == _mapping.Generation) then
        OnOwnerSnapshotReceived(v406.Snapshot.Generation, v406.Snapshot.Sequence, {
            Kind = "Discontinuity",
            Bytes = buffer.len(p405)
        });
    end;

    if _mapping == nil or v406.Snapshot.Generation ~= _mapping.Generation then
        p404._pendingDiscontinuity = v406.Snapshot;
        p404:_sendMappingRequest(v406.Snapshot.Generation);

        return;
    end;

    OwnerRecovery.observe(p404, v406.Snapshot);
    p404._pendingDiscontinuity = v406.Snapshot;
    p404:_tryInstallDiscontinuity();
end;

function u1._sendDueCommands(p411: table, p412: boolean?) -- Line: 2228
    p411._uplink:sendDue(p411._commandStream, p411._config, p411._channels, p412);
end;

function u1._sendRecoveryCommands(p413: table, p414: number) -- Line: 2232
    if p413._pendingCommandResyncThrough ~= nil then
        return;
    end;

    p413._uplink:sendRecovery(p413._commandStream, p413._config, p413._channels, p414);
end;

function u1._recoverStalledCommands(p415) -- Line: 2240
    -- upvalues: OwnerCommandFeedback (copy)
    local _pendingReconciliationInstall = p415._pendingReconciliationInstall;
    local v416;

    if _pendingReconciliationInstall then
        v416 = _pendingReconciliationInstall.Snapshot;
    else
        v416 = nil;
    end;

    local v417 = OwnerCommandFeedback.choose(p415._lastAcceptedOwnerSnapshot, p415._pendingOwnerSnapshot, v416);
    p415._uplink:recoverStalled(v417, p415._commandStream, p415._config, p415._channels, p415._lastOwnerAppliedAt, p415._pendingCommandResyncThrough ~= nil);
end;

function u1._buildCommandInput(p418: table, p419: any, p420: any, p421: number, p422: number, p423: any) -- Line: 2258
    -- upvalues: Enums (copy), Serial (copy), Config2 (copy)
    local ResolveScopedState = p418._options.ResolveScopedState;
    local v424;

    if ResolveScopedState == nil then
        v424 = p419;
    else
        v424 = table.clone(p419);
        v424.Buttons = Enums.Buttons.with(p419.Buttons, Enums.Buttons.Scoped, ResolveScopedState());
    end;

    local ConsumePendingWeaponSelection = p418._options.ConsumePendingWeaponSelection;
    local v425, v426;

    if ConsumePendingWeaponSelection == nil then
        v425 = nil;
        v426 = false;
    else
        v425 = ConsumePendingWeaponSelection();

        if v425 == nil then
            v426 = false;
        else
            v426 = true;
        end;
    end;

    if v425 == nil then
        local GetUnresolvedWeaponSelection = p418._options.GetUnresolvedWeaponSelection;
        local _lastWeaponSelectionCommand = p418._lastWeaponSelectionCommand;

        if GetUnresolvedWeaponSelection ~= nil and (_lastWeaponSelectionCommand == nil or Serial.deltaUInt32(p421, _lastWeaponSelectionCommand) >= p423.CommandPacketEveryTicks) then
            v425 = GetUnresolvedWeaponSelection();
        end;
    end;

    local WeaponMoveSpeed = p420.WeaponMoveSpeed;
    local WeaponScopedMoveSpeed = p420.WeaponScopedMoveSpeed;

    if v425 ~= nil then
        if v424 == p419 then
            v424 = table.clone(p419);
        end;

        v424.WeaponSelectRequestId = v425.RequestId;
        v424.WeaponSelectIdentifier = v425.Identifier;
        v424.GrenadeThrowIdentifier = v425.GrenadeThrowIdentifier;
        v424.GrenadeThrowAnimation = v425.GrenadeThrowAnimation;
        local ResolveWeaponSpeedProfile = p418._options.ResolveWeaponSpeedProfile;

        if ResolveWeaponSpeedProfile ~= nil then
            local v427, v428 = ResolveWeaponSpeedProfile(v425);
            local v429;

            if type(v427) == "number" and v427 == v427 then
                v429 = math.abs(v427) < (1 / 0);
            else
                v429 = false;
            end;

            if v429 then
                local v430;

                if type(v428) == "number" and v428 == v428 then
                    v430 = math.abs(v428) < (1 / 0);
                else
                    v430 = false;
                end;

                if v430 then
                    WeaponMoveSpeed = math.clamp(v427, 0, Config2.Default.MaxBaseMoveSpeed);
                    WeaponScopedMoveSpeed = math.clamp(v428, 0, Config2.Default.MaxBaseMoveSpeed);
                    v424.PredictedWeaponMoveSpeed = WeaponMoveSpeed;
                    v424.PredictedWeaponScopedMoveSpeed = WeaponScopedMoveSpeed;
                end;
            end;
        end;
    end;

    local ResolveBaseMoveSpeed = p418._options.ResolveBaseMoveSpeed;

    if ResolveBaseMoveSpeed ~= nil then
        local v431 = ResolveBaseMoveSpeed(p420.BaseMoveSpeed, p422, WeaponMoveSpeed, WeaponScopedMoveSpeed, Enums.Buttons.has(v424.Buttons, Enums.Buttons.Scoped));
        local v432;

        if type(v431) == "number" and v431 == v431 then
            v432 = math.abs(v431) < (1 / 0);
        else
            v432 = false;
        end;

        if v432 then
            if v424 == p419 then
                v424 = table.clone(p419);
            end;

            v424.PredictedBaseMoveSpeed = math.clamp(v431, 0, Config2.Default.MaxBaseMoveSpeed);
        end;
    end;

    return v424, v425, v426;
end;

function u1._stepPrediction(p433: table, p434: number) -- Line: 2335
    -- upvalues: Serial (copy), serverTimeAtTick (copy), predictionDependencyMask (copy), PlayerContacts (copy), PredictionErrorSmoother (copy)
    if not p433:_canPredict() then
        return false, p433._reason or p433._status;
    end;

    local v435 = assert(p433._mapping);
    local v436 = assert(p433._commandStream);
    local v437 = assert(p433._predictionRing);
    local v438 = assert(p433._state);
    local v439 = assert(p433._support);
    local v440 = assert(p433._config);

    if v437:isFull() and os.clock() - p433._lastHistoryRecoveryRequestAt >= 1 then
        p433._lastHistoryRecoveryRequestAt = os.clock();
        p433:_sendMappingRequest(v435.Generation);
    end;

    local v441 = v436:lastSampledCommandNumber();
    local v442 = v441 == nil and 0 or Serial.addUInt32(v441, 1);
    local _lastPredictedServerTick = p433._lastPredictedServerTick;

    if _lastPredictedServerTick == nil then
        return false, "AuthoritativeTickUnavailable";
    end;

    local v443 = Serial.addUInt32(_lastPredictedServerTick, 1);
    local _lastAcceptedOwnerSnapshot = p433._lastAcceptedOwnerSnapshot;

    if _lastAcceptedOwnerSnapshot == nil then
        return false, "AuthoritativeTimeUnavailable";
    end;

    local v444 = serverTimeAtTick(_lastAcceptedOwnerSnapshot, v443, v440.StepSeconds);
    local v445, v446 = assert(p433._timeline):predict(v443);

    if v445 == nil then
        return false, v446;
    end;

    debug.profilebegin("MovementV2.Client.ComposeWorld");
    local v447, v448 = p433:_composeWorld(v443, v445.Revision, nil, v438, true);
    debug.profileend();

    if v447 == nil then
        return false, v448;
    end;

    local v449 = p433._options.SampleInput({
        Mapping = v435,
        ServerTick = v443,
        ScheduledServerTime = v444,
        StepSeconds = v440.StepSeconds,
        FrameSampleAlpha = p434,
        State = assert(p433._presentedState),
        Support = assert(p433._presentedSupport)
    });

    if v449 == nil then
        return false, "InputUnavailable";
    end;

    local v450, v451, v452 = p433:_buildCommandInput(v449, v438, v442, v444, v440);
    local v453, v454 = v436:sample(v450);

    if v453 == nil then
        if v452 and v451 ~= nil then
            local RestorePendingWeaponSelection = p433._options.RestorePendingWeaponSelection;

            if RestorePendingWeaponSelection ~= nil then
                RestorePendingWeaponSelection(v451);
            end;
        end;

        return false, `InputRejected:{v454 or "Unknown"}`;
    end;

    if v451 ~= nil then
        p433._lastWeaponSelectionCommand = v453.CommandNumber;
    end;

    if v453.CommandNumber ~= v442 then
        return false, "SampledCommandOrderMismatch";
    end;

    local OnCommandCreated = p433._options.OnCommandCreated;

    if OnCommandCreated ~= nil then
        OnCommandCreated(v453, v435.Generation, v443, p434);
    end;

    local v455 = p433._traceCapture:begin(v435.Generation, v453.CommandNumber, v443);
    local v456 = p433:_stateForCommand(p433:_applyDamageTagForStep(v438), v453, v444, false);
    local _pendingReconciliationInstall = p433._pendingReconciliationInstall;

    if _pendingReconciliationInstall ~= nil and (v435.PlayerCollisionsEnabled or p433._collisionComposer ~= nil) then
        _pendingReconciliationInstall.FreshCollisionFrames[v453.CommandNumber] = assert(p433._remoteBuffer):captureCollisionFrame();
    end;

    local v457, v458, v459, v460, v461, v462, v463, v464 = p433:_simulate(v456, v439, v453, v447, v455);
    p433._traceCapture:observePredictedStep(v435.Generation, v453, v443, v456, v439, v457, v458, v459);
    assert(p433._reconciler):retainReplayPrefixBeforePush(v453.CommandNumber);
    local v465, v466 = v437:push(v453, v443, v457, v458, v445.Revision, true, (predictionDependencyMask(v447, v456, v457, v439, v458, v460, v462)));

    if not v465 then
        return false, v466;
    end;

    if v453.GrenadeThrowIdentifier ~= nil then
        p433:_sendGrenadeTransitionRequest(v453);
    end;

    p433._state = v457;
    p433._support = v458;

    if v464 ~= nil then
        v438 = nil;
    end;

    p433:_refreshPresentedState(v438);
    p433._lastPredictedServerTick = v443;
    p433._contactActorIds = v460;

    if v464 == nil and PlayerContacts.DefaultContactEpsilon < v461 then
        local OnPlayerContactCorrection = p433._options.OnPlayerContactCorrection;

        if OnPlayerContactCorrection ~= nil then
            if PredictionErrorSmoother.ContactMinDistance < v461 then
                local v467 = assert(p433._previousPresentedState);
                v467.Position = v467.Position + v463;
            end;

            OnPlayerContactCorrection(v461, p433:_presentationContext(), v463);
        end;
    end;

    p433:_dispatchStepEvents(v459, v453.CommandNumber);

    if v464 ~= nil then
        local OnPredictedTeleport = p433._options.OnPredictedTeleport;

        if OnPredictedTeleport ~= nil then
            OnPredictedTeleport(v464.Yaw, v464.Feet, v464.ToStart, p433:_presentationContext());
        end;
    end;

    p433._diagnostics:recordPredictedStep(v453, v443, p434, v456, v457, v458, v459);

    return true, nil;
end;

function u1._present(p468) -- Line: 2488
    -- upvalues: serverTimeAtTick (copy), CombatFrame (copy), Serial (copy), PlayerContacts (copy), RootFrame (copy), Players (copy), Enums (copy), withinPlayerContactMargin (copy)
    local _presentationContextScratch = p468._presentationContextScratch;
    local v469, v470 = p468:_presentationClock();
    local _lastAcceptedOwnerSnapshot = p468._lastAcceptedOwnerSnapshot;
    local _config = p468._config;
    local _mapping = p468._mapping;
    local _commandStream = p468._commandStream;

    if workspace:GetAttribute("Gamemode") ~= "Zombie Survival" and (v469 and (_lastAcceptedOwnerSnapshot and (_config and (_mapping and _commandStream)))) then
        local v471 = _commandStream:lastSampledCommandNumber();

        if v471 ~= nil then
            local v472 = serverTimeAtTick(_lastAcceptedOwnerSnapshot, v469, _config.StepSeconds) + (v470 - _config.RenderInterpolationTicks) * _config.StepSeconds;
            local Publish = CombatFrame.Publish;
            local Generation = _mapping.Generation;
            local v473 = Serial.addUInt32(v469, -_config.RenderInterpolationTicks);
            local v474;

            if p468._state and p468._support then
                v474 = PlayerContacts.toWorldVelocity(p468._state.Velocity, p468._support);
            else
                v474 = nil;
            end;

            local v475;

            if p468._state then
                v475 = require(script.Parent.Parent.CombatEye).Position(RootFrame.cframe(p468._state).Position, p468._state.DuckAmount);
            else
                v475 = nil;
            end;

            local v476;

            if p468._state then
                v476 = p468._state.OnGround;
            else
                v476 = nil;
            end;

            Publish(Generation, v471, v472, v473, v470, v474, v475, v476);
        end;
    end;

    _presentationContextScratch.Mapping = p468._mapping;
    _presentationContextScratch.ServerTick = v469;
    _presentationContextScratch.TickFraction = v470;
    _presentationContextScratch.LocalPlayerContactCritical = p468:_localPlayerContactCritical();
    _presentationContextScratch.Status = p468._status;
    _presentationContextScratch.Reason = p468._reason;
    local _state = p468._state;
    local _support = p468._support;
    local PresentRemotes = p468._options.PresentRemotes;
    local _remoteBuffer = p468._remoteBuffer;
    local _mapping2 = p468._mapping;
    local v477;

    if _mapping2 == nil then
        v477 = false;
    else
        v477 = _mapping2.PlayerCollisionsEnabled;
    end;

    local _remotePresentations = p468._remotePresentations;
    local _remotePresentationPool = p468._remotePresentationPool;
    local v478 = 0;
    local v479 = 0;
    local v480 = 0;
    local UserId = Players.LocalPlayer.UserId;
    table.clear(_remotePresentations);

    if _remoteBuffer ~= nil and _presentationContextScratch.ServerTick ~= nil then
        for _, v in _remoteBuffer:actorKeys() do
            local PresentationPoses, v481 = _remoteBuffer:getPresentationPoses(v, _presentationContextScratch.ServerTick, _presentationContextScratch.TickFraction);

            if PresentRemotes == nil then
                PresentationPoses = nil;
            end;

            if v ~= UserId and PresentRemotes ~= nil then
                v478 = v478 + 1;

                if PresentationPoses == nil then
                    if v481 == nil then
                        v480 = v480 + 1;
                    else
                        v479 = v479 + 1;
                    end;
                end;
            end;

            local v482 = v481 or PresentationPoses;

            if v482 ~= nil and (_mapping2 == nil or v482.ActorId ~= _mapping2.ActorId) then
                local v483;

                if v481 == nil then
                    v483 = false;
                elseif v477 then
                    if p468._contactActorIds[v482.ActorId] == true or _support ~= nil and (_support.Kind == Enums.SupportKind.Player and _support.SourceId == v482.ActorId) then
                        v483 = true;
                    elseif _state == nil then
                        v483 = false;
                    else
                        v483 = withinPlayerContactMargin(_state, v481);
                    end;
                else
                    v483 = v477;
                end;

                _presentationContextScratch.LocalPlayerContactCritical = _presentationContextScratch.LocalPlayerContactCritical or v483;

                if PresentRemotes ~= nil then
                    local v484 = #_remotePresentations + 1;
                    local v485 = _remotePresentationPool[v484];

                    if v485 == nil then
                        v485 = {
                            UserId = v482.UserId,
                            ActorId = v482.ActorId,
                            Generation = v482.Generation,
                            RenderPose = PresentationPoses
                        };
                        _remotePresentationPool[v484] = v485;
                    else
                        v485.UserId = v482.UserId;
                        v485.ActorId = v482.ActorId;
                        v485.Generation = v482.Generation;
                        v485.RenderPose = PresentationPoses;
                    end;

                    _remotePresentations[v484] = v485;
                end;
            end;
        end;
    end;

    p468._diagnostics:recordRemotePresentation(v478, v479, v480, v479 + v480 > 0);
    local PresentLocal = p468._options.PresentLocal;

    if PresentLocal ~= nil and (p468._presentedState ~= nil and p468._presentedSupport ~= nil) then
        local v486, v487 = p468:_localClockAnchor();
        local _localPresentationContextScratch = p468._localPresentationContextScratch;
        _localPresentationContextScratch.Mapping = _presentationContextScratch.Mapping;
        _localPresentationContextScratch.ServerTick = v486;
        _localPresentationContextScratch.TickFraction = v487;
        _localPresentationContextScratch.LocalPlayerContactCritical = _presentationContextScratch.LocalPlayerContactCritical;
        _localPresentationContextScratch.Status = _presentationContextScratch.Status;
        _localPresentationContextScratch.Reason = _presentationContextScratch.Reason;
        PresentLocal(p468._presentedState, p468._presentedSupport, _localPresentationContextScratch, p468._previousPresentedState or p468._presentedState);
    end;

    if PresentRemotes ~= nil then
        debug.profilebegin("MovementV2.Client.PresentRemotes");
        PresentRemotes(_remotePresentations, _presentationContextScratch);
        debug.profileend();
    end;
end;

function u1._updateReplayBudget(p488: table, p489: number) -- Line: 2614
    local _config = p488._config;
    local v490;

    if _config == nil then
        v490 = 1;
    else
        local v491 = math.min(p489, _config.MaxPredictionFrameTicks * _config.StepSeconds) / _config.StepSeconds * 1.1;
        v490 = math.ceil(v491);
    end;

    local v492;

    if _config == nil then
        v492 = 16;
    else
        local v493 = math.ceil(_config.MaxPredictionFrameTicks * 1.1) + 2;
        v492 = math.max(16, v493);
    end;

    p488._reconciliationReplayBudget.MaximumSteps = v492;
    p488._reconciliationReplayBudget.MinimumSteps = math.min(v492, v490 + 2);
end;

function u1._advanceReplayAndControls(p494) -- Line: 2631
    -- upvalues: ActionLockReplay (copy)
    local v495 = p494._pendingReconciliationInstall ~= nil;

    if v495 then
        local _, v496 = p494:_resumePendingReconciliation();

        if v496 ~= nil and (v496 ~= "ReplayPending" and v496 ~= "ReplayEventOutsideRetention") then
            p494:_warn((`could not resume reconciliation replay: {v496}`));
            local _mapping = p494._mapping;

            if _mapping ~= nil then
                p494:_sendMappingRequest(_mapping.Generation);
            end;
        end;
    end;

    if p494._pendingReconciliationInstall == nil and not v495 then
        p494:_drainPendingCollisionControls();
        p494:_flushPendingMoverReplay();
        p494:_flushPendingDamageTagReplay();
        ActionLockReplay.flush(p494);
    end;

    return v495;
end;

function u1._installQueuedOwnerSnapshot(p497: table, p498: boolean) -- Line: 2659
    local _pendingOwnerSnapshot = p497._pendingOwnerSnapshot;
    local v499;

    if p497._status == "WaitingForBaseline" then
        v499 = true;
    elseif p497._status == "WaitingForAuthority" and p497._reason ~= nil then
        v499 = string.sub(p497._reason, 1, 7) == "Awaiting";
    else
        v499 = false;
    end;

    if _pendingOwnerSnapshot ~= nil and (p497._pendingReconciliationInstall == nil and not (p498 or (v499 or not p497:_remoteContactFrameReady(_pendingOwnerSnapshot)))) then
        p497._pendingOwnerSnapshot = nil;
        p497:_handleOwnerSnapshot(_pendingOwnerSnapshot);
    end;
end;

function u1._enterPredictionFailureStatus(p500: table, p501: string?) -- Line: 2680
    if p501 == "InputUnavailable" or p501 ~= nil and string.sub(p501, 1, 14) == "InputRejected:" then
        p500._accumulatorSeconds = 0;
        p500:_setStatus("WaitingForInput", p501);
    elseif p501 == "BaselineRequired" or (p501 == "DestructibleRevisionMismatch" or p501 == "DestructibleFrameOutsideRetention") then
        p500:_setStatus("WaitingForBaseline", p501);
    else
        p500:_setStatus("WaitingForAuthority", p501);
    end;

    p500._statusFromPredictionFailure = true;
end;

function u1._drainPrediction(p502: table, p503: number, p504: boolean) -- Line: 2697
    -- upvalues: PredictionPacing (copy)
    local _config = p502._config;

    if not p502:_canPredict() or _config == nil then
        return;
    end;

    local _accumulatorSeconds = p502._accumulatorSeconds;
    local _commandClock = p502._commandClock;
    local v505 = _commandClock == nil and 1 or _commandClock:rate(os.clock());
    local v506 = PredictionPacing.plan(p502._accumulatorSeconds, p503, assert(p502._predictionPacingPolicy), v505);
    local AdmittedSeconds = v506.AdmittedSeconds;
    p502._accumulatorSeconds = v506.AccumulatorSeconds;
    local DiscardedSeconds = v506.DiscardedSeconds;
    local GuaranteedSteps = v506.GuaranteedSteps;
    local MaxSteps = v506.MaxSteps;
    local _accumulatorSeconds2 = p502._accumulatorSeconds;
    local v507 = DiscardedSeconds > 0 and true or GuaranteedSteps * _config.StepSeconds + _config.StepSeconds < _accumulatorSeconds2;
    local os_clock_ret = os.clock();
    local math_min_ret = math.min(0.00075, AdmittedSeconds * 0.15);
    debug.profilebegin("MovementV2.Client.PredictionDrain");
    local v508 = 0;
    local v509 = false;

    while p502._accumulatorSeconds >= _config.StepSeconds and MaxSteps > v508 do
        if v506.MinimumSteps <= v508 and os.clock() - os_clock_ret >= v506.WorkCeilingSeconds then
            v509 = true;
            break;
        end;

        if GuaranteedSteps <= v508 and (p504 or (p502._pendingReconciliationInstall ~= nil or math_min_ret <= os.clock() - os_clock_ret)) then
            break;
        end;

        local v510, v511 = p502:_stepPrediction(AdmittedSeconds <= 0 and 1 or math.clamp((_config.StepSeconds - _accumulatorSeconds + v508 * _config.StepSeconds) / AdmittedSeconds, 0, 1));

        if not v510 then
            p502:_sendDueCommands(true);
            p502:_enterPredictionFailureStatus(v511);
            break;
        end;

        if p502._statusFromPredictionFailure then
            p502:_setStatus("Running", nil);
        end;

        p502._accumulatorSeconds = p502._accumulatorSeconds - _config.StepSeconds;
        v508 = v508 + 1;
    end;

    debug.profileend();
    p502._diagnostics:recordPredictionFrame(v508, DiscardedSeconds, v509);
    local v512 = os.clock() - os_clock_ret;
    local os_clock_ret2 = os.clock();

    if v507 and os_clock_ret2 - p502._lastPredictionHitchAt >= 0.25 then
        p502._lastPredictionHitchAt = os_clock_ret2;
        local table_freeze_ret = table.freeze({
            FrameSeconds = p503,
            DiscardedSeconds = DiscardedSeconds,
            BacklogBeforeSeconds = _accumulatorSeconds2,
            BacklogAfterSeconds = p502._accumulatorSeconds,
            StepsDrained = v508,
            GuaranteedStepBudget = GuaranteedSteps,
            StepBudget = MaxSteps,
            PredictionWorkSeconds = v512,
            OwnerSnapshotAgeSeconds = p502._lastOwnerAppliedAt <= 0 and -1 or os_clock_ret2 - p502._lastOwnerAppliedAt,
            ServerTick = p502._lastPredictedServerTick,
            Status = p502._status
        });
        p502._diagnostics:reportPredictionHitch(table_freeze_ret);
        local OnPredictionHitch = p502._options.OnPredictionHitch;

        if OnPredictionHitch ~= nil then
            OnPredictionHitch(table_freeze_ret);
        end;
    end;
end;

function u1.advance(p513: table, p514: number) -- Line: 2785
    local v515;

    if typeof(p514) == "number" and (p514 == p514 and p514 >= 0) then
        v515 = p514 < (1 / 0);
    else
        v515 = false;
    end;

    assert(v515, "invalid delta");

    if p513._discardNextAdvanceDelta then
        p513._discardNextAdvanceDelta = false;
        p514 = 0;
    end;

    local _pendingCommandResyncThrough = p513._pendingCommandResyncThrough;

    if _pendingCommandResyncThrough ~= nil and os.clock() - p513._commandResyncRequestedAt >= 0.5 then
        p513:_sendCommandResyncRequest(_pendingCommandResyncThrough, true);
    end;

    p513:_updateReplayBudget(p514);
    local PrepareInputFrame = p513._options.PrepareInputFrame;

    if PrepareInputFrame ~= nil then
        PrepareInputFrame();
    end;

    local v516 = p513:_advanceReplayAndControls();
    p513:_installQueuedOwnerSnapshot(v516);

    if p513._status == "WaitingForTopology" then
        p513._topologyRetrySeconds = p513._topologyRetrySeconds + p514;

        if p513._topologyRetrySeconds >= 0.25 then
            p513._topologyRetrySeconds = p513._topologyRetrySeconds % 0.25;
            p513:retryTopology();
        end;
    end;

    p513:_drainPrediction(p514, v516);
    p513:_recoverStalledCommands();
    p513:_sendDueCommands();
    p513._diagnostics:emitNetcodeSummary();
end;

function u1.render(p517: table, p518: number?) -- Line: 2826
    local v519;

    if p518 == nil then
        v519 = true;
    elseif typeof(p518) == "number" and (p518 == p518 and p518 >= 0) then
        v519 = p518 < (1 / 0);
    else
        v519 = false;
    end;

    assert(v519, "invalid render delta");
    local _remoteClock = p517._remoteClock;

    if _remoteClock ~= nil then
        _remoteClock:advance(p518, os.clock());
    end;

    p517:_present();
end;

function u1.start(u520) -- Line: 2844
    -- upvalues: Transport (copy), OwnerSnapshotCodec (copy), RunService (copy)
    if u520._started then
        return;
    end;

    u520._started = true;
    u520._channels = Transport.getClientChannels();
    u520._requestedMappingGeneration = nil;
    local v521 = assert(u520._channels);
    u520._traceCapture:bind(v521);
    u520._connections[#u520._connections + 1] = v521.Control.OnClientEvent:Connect(function(p522) -- Line: 2853
        -- upvalues: u520 (copy)
        u520:_handleControl(p522);
    end);
    u520._connections[#u520._connections + 1] = v521.Diagnostics.OnClientEvent:Connect(function(p523) -- Line: 2857
        if typeof(p523) ~= "table" or (p523.Kind ~= "MovementFailure" or type(p523.Message) ~= "string") then
            return;
        end;

        warn((`[MovementV2] server movement simulation failed at tick {tostring(p523.ServerTick)}; your movement was held:\n{p523.Message}`));
    end);
    u520._connections[#u520._connections + 1] = v521.Trace.OnClientEvent:Connect(function(p524) -- Line: 2865
        -- upvalues: u520 (copy)
        local _lastAcceptedOwnerSnapshot = u520._lastAcceptedOwnerSnapshot;
        local v525;

        if _lastAcceptedOwnerSnapshot == nil then
            v525 = nil;
        else
            v525 = _lastAcceptedOwnerSnapshot.Sequence;
        end;

        u520._traceCapture:handleServerTrace(p524, v525);
    end);

    for _, v in u520._diagnostics:connectOutput(v521) do
        u520._connections[#u520._connections + 1] = v;
    end;

    u520._connections[#u520._connections + 1] = v521.OwnerSnapshot.OnClientEvent:Connect(function(p526) -- Line: 2873
        -- upvalues: OwnerSnapshotCodec (ref), u520 (copy)
        local v527 = OwnerSnapshotCodec.decode(p526);

        if v527 ~= nil then
            u520._diagnostics:recordOwnerSnapshotReceived();
            local _mapping = u520._mapping;
            local OnOwnerSnapshotReceived = u520._options.OnOwnerSnapshotReceived;

            if OnOwnerSnapshotReceived ~= nil and (_mapping ~= nil and v527.Generation == _mapping.Generation) then
                OnOwnerSnapshotReceived(v527.Generation, v527.Sequence, {
                    Kind = "OwnerSnapshot",
                    Bytes = buffer.len(p526)
                });
            end;

            u520:_queueOwnerSnapshot(v527);
        end;
    end);
    u520._connections[#u520._connections + 1] = v521.RemoteSnapshot.OnClientEvent:Connect(function(p528) -- Line: 2888
        -- upvalues: u520 (copy)
        u520:_handleRemoteSnapshot(p528);
    end);
    local v529 = `MovementV2.Client.Runtime.{tostring(u520)}`;
    u520._renderStepName = v529;
    RunService:BindToRenderStep(v529, Enum.RenderPriority.Camera.Value - 2, function(p530) -- Line: 2894
        -- upvalues: u520 (copy)
        debug.profilebegin("MovementV2.Client.Advance");
        u520:advance(p530);
        debug.profileend();
        debug.profilebegin("MovementV2.Client.Render");
        u520:render(p530);
        debug.profileend();
    end);
    local _queuedMappingGeneration = u520._queuedMappingGeneration;

    if _queuedMappingGeneration == nil and u520._options.ResolveGeneration ~= nil then
        _queuedMappingGeneration = u520._options.ResolveGeneration();
    end;

    if _queuedMappingGeneration == nil and u520._mapping ~= nil then
        _queuedMappingGeneration = u520._mapping.Generation;
    end;

    if u520._mapping == nil then
        u520:_setStatus("WaitingForMapping", nil);
    else
        u520:_setStatus("WaitingForAuthority", "RuntimeStarted");
    end;

    if _queuedMappingGeneration ~= nil then
        local v531, v532 = u520:requestMapping(_queuedMappingGeneration);

        if not v531 then
            u520:_warn((`could not request startup mapping: {v532}`));
        end;
    end;
end;

function u1.stop(p533) -- Line: 2922
    -- upvalues: RunService (copy)
    if not p533._started then
        return;
    end;

    p533:_sendDueCommands(true);
    p533._started = false;

    for _, v in p533._connections do
        v:Disconnect();
    end;

    table.clear(p533._connections);
    p533._diagnostics:clearOutput();
    p533._traceCapture:bind(nil);
    local _renderStepName = p533._renderStepName;

    if _renderStepName ~= nil then
        RunService:UnbindFromRenderStep(_renderStepName);
        p533._renderStepName = nil;
    end;

    p533._channels = nil;
    p533._pendingCommandResyncThrough = nil;
    p533._commandResyncRequestedAt = 0;
    p533:_setStatus("Stopped", nil);
end;

function u1.destroy(p534) -- Line: 2945
    p534:stop();
    p534:_disposeTimeline();
    local _collisionComposer = p534._collisionComposer;

    if _collisionComposer ~= nil then
        _collisionComposer:Reset();
    end;

    p534._mapping = nil;
    p534._topology = nil;
    p534._topologyBuild = nil;
    p534._cachedStaticFrame = nil;
    p534._cachedStaticWorld = nil;
    p534._state = nil;
    p534._support = nil;
    p534._traceCapture:reset(nil);
    table.clear(p534._damageTagsByMovementTick);
    p534._pendingDamageTagReplayMovementTick = nil;
    p534._actionLocks = nil;
    p534._pendingActionLockReplay = false;
    p534:_refreshPresentedState();
end;

return table.freeze(u1);