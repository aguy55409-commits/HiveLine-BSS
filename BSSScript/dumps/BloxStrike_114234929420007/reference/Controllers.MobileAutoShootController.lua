-- ReplicatedStorage.Controllers.MobileAutoShootController
-- Decompiled with Potassium's decompiler.

local v1 = {};
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local Players = game:GetService("Players");
local Workspace = game:GetService("Workspace");
local InventoryController = require(ReplicatedStorage.Controllers.InventoryController);
local DataController = require(ReplicatedStorage.Controllers.DataController);
local RunServiceController = require(ReplicatedStorage.Controllers.RunServiceController);
local HordeController = require(ReplicatedStorage.Controllers.HordeController);
local FlashEffect = require(ReplicatedStorage.Components.Common.VFXLibary.FlashEffect);
local CreateVoxelSmoke = require(ReplicatedStorage.Components.Common.VFXLibary.CreateVoxelSmoke);
local CharacterResolver = require(ReplicatedStorage.Components.Common.CharacterResolver);
local CharacterPresentationDescriptor = require(ReplicatedStorage.Components.Common.CharacterPresentationDescriptor);
local GetUserPlatform = require(ReplicatedStorage.Components.Common.GetUserPlatform);
local IsSurvivalMode = require(ReplicatedStorage.Components.Common.IsSurvivalMode);
local LocalPlayer = Players.LocalPlayer;
local v2 = GetUserPlatform();
local u3;

if table.find(v2, "Mobile") == nil then
    u3 = false;
else
    u3 = #v2 <= 1;
end;

local u4 = {
    ["Counter-Terrorists"] = true,
    Terrorists = true
};
local u5 = {
    CFrame.identity,
    CFrame.Angles(0.017453292519943295, 0, 0),
    CFrame.Angles(-0.017453292519943295, 0, 0),
    CFrame.Angles(0, 0.017453292519943295, 0),
    CFrame.Angles(0, -0.017453292519943295, 0),
    CFrame.Angles(0.012217304763960306, 0.012217304763960306, 0),
    CFrame.Angles(0.012217304763960306, -0.012217304763960306, 0),
    CFrame.Angles(-0.012217304763960306, 0.012217304763960306, 0),
    CFrame.Angles(-0.012217304763960306, -0.012217304763960306, 0)
};
local u6 = {
    UserInputType = Enum.UserInputType.Touch
};
local RaycastParams_new_ret = RaycastParams.new();
RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Exclude;
RaycastParams_new_ret.IgnoreWater = true;
local u7 = nil;
local u8 = nil;
local Random_new_ret = Random.new();
local u9 = 0;
local u10 = false;
local u11 = nil;
local u12 = 0;
local u13 = 0;
local u14 = nil;
local u15 = 0;
local u16 = 0;
local u17 = 0;
local u18 = nil;
local u19 = 0;

local function refreshRaycastFilter(p20: userdata?) -- Line: 110
    -- upvalues: Workspace (copy), RaycastParams_new_ret (copy)
    local v21 = {};

    if p20 then
        table.insert(v21, p20);
    end;

    if Workspace.CurrentCamera then
        table.insert(v21, Workspace.CurrentCamera);
    end;

    RaycastParams_new_ret.FilterDescendantsInstances = v21;
end;

local function isEnemyTeam(p22) -- Line: 124
    -- upvalues: LocalPlayer (copy), u4 (copy), Workspace (copy)
    local Attribute = LocalPlayer:GetAttribute("Team");

    if u4[Attribute] and u4[p22] then
        return Workspace:GetAttribute("Gamemode") == "Deathmatch" and true or p22 ~= Attribute;
    end;

    return false;
end;

local function getBotShell(p23: userdata) -- Line: 136
    while p23 and p23:IsA("Model") do
        if p23:GetAttribute("Bot") == true then
            return p23;
        end;

        p23 = p23.Parent;
    end;

    return nil;
end;

local function getEnemyCharacter(p24: userdata) -- Line: 151
    -- upvalues: IsSurvivalMode (copy), HordeController (copy), getBotShell (copy), CharacterPresentationDescriptor (copy), CharacterResolver (copy), LocalPlayer (copy), u4 (copy), Workspace (copy)
    if IsSurvivalMode() then
        return HordeController.GetLiveShell(p24);
    end;

    local v25 = p24:FindFirstAncestorOfClass("Model");

    if not v25 then
        return nil;
    end;

    local v26 = getBotShell(v25);

    if v26 then
        if v26:GetAttribute(CharacterPresentationDescriptor.VisibleAttribute) == false then
            return nil;
        end;

        if CharacterResolver.isAliveCharacter(v26) then
            local Attribute = v26:GetAttribute("Team");
            local Attribute2 = LocalPlayer:GetAttribute("Team");
            local v27;

            if u4[Attribute2] and u4[Attribute] then
                v27 = Workspace:GetAttribute("Gamemode") == "Deathmatch" and true or Attribute ~= Attribute2;
            else
                v27 = false;
            end;

            if v27 then
                return v26;
            end;
        end;

        return nil;
    end;

    if not CharacterResolver.isAliveCharacter(v25) then
        return nil;
    end;

    local PlayerFromCharacter = CharacterResolver.getPlayerFromCharacter(v25);

    if PlayerFromCharacter then
        local Attribute = PlayerFromCharacter:GetAttribute("Team");
        local Attribute2 = LocalPlayer:GetAttribute("Team");
        local v28;

        if u4[Attribute2] and u4[Attribute] then
            v28 = Workspace:GetAttribute("Gamemode") == "Deathmatch" and true or Attribute ~= Attribute2;
        else
            v28 = false;
        end;

        if v28 then
            return v25;
        end;
    end;

    return nil;
end;

local function getHoveredEnemy(p29: number) -- Line: 186
    -- upvalues: Workspace (copy), CharacterResolver (copy), u5 (copy), RaycastParams_new_ret (copy), getEnemyCharacter (copy), CreateVoxelSmoke (copy)
    local CurrentCamera = Workspace.CurrentCamera;

    if not (CurrentCamera and CharacterResolver.getLocalCharacter()) then
        return nil, 0;
    end;

    local CFrame2 = CurrentCamera.CFrame;
    local Position = CFrame2.Position;

    for _, v in u5 do
        local LookVector = (CFrame2 * v).LookVector;
        local v30 = Workspace:Raycast(Position, LookVector * p29, RaycastParams_new_ret);
        local v31;

        if v30 then
            v31 = getEnemyCharacter(v30.Instance);
        else
            v31 = v30;
        end;

        if v31 and not CreateVoxelSmoke.DoesRayIntersectActiveSmoke(Position, LookVector, v30.Distance) then
            return v31, v30.Distance;
        end;
    end;

    return nil, 0;
end;

local function pressFire(p32) -- Line: 209
    -- upvalues: u7 (ref), u14 (ref), u15 (ref), u16 (ref), u6 (copy)
    if not u7 then
        return;
    end;

    u14 = p32;
    u15 = os.clock();
    u16 = p32.Rounds;
    u7(Enum.UserInputState.Begin, u6);
end;

local function releaseFire() -- Line: 221
    -- upvalues: u14 (ref), u7 (ref), u6 (copy)
    if not u14 then
        return;
    end;

    u14 = nil;

    if u7 then
        u7(Enum.UserInputState.End, u6);
    end;
end;

local function clearTargetState() -- Line: 233
    -- upvalues: u11 (ref), u17 (ref), u18 (ref), u19 (ref), u9 (ref)
    u11 = nil;
    u17 = 0;
    u18 = nil;
    u19 = 0;
    u9 = 0;
end;

local function resetState() -- Line: 243
    -- upvalues: u14 (ref), u7 (ref), u6 (copy), u11 (ref), u17 (ref), u18 (ref), u19 (ref), u9 (ref)
    if u14 then
        u14 = nil;

        if u7 then
            u7(Enum.UserInputState.End, u6);
        end;
    end;

    u11 = nil;
    u17 = 0;
    u18 = nil;
    u19 = 0;
    u9 = 0;
end;

local function getBurstSize(p33: any, p34: number) -- Line: 252
    return p33.Properties.Automatic and (p34 <= 30 and (1 / 0) or (p34 <= 80 and 4 or 2)) or 1;
end;

local function isWeaponRecovered(p35: any, p36: number) -- Line: 265
    -- upvalues: u18 (ref)
    if not u18 or p36 - u18 >= 0.9 then
        return true;
    end;

    local Recoil = p35.Recoil;

    if Recoil and Recoil.Time > Recoil.ActiveFireRate * 0.25 then
        return false;
    end;

    local Spread = p35.Properties.Spread;

    if not Spread then
        return true;
    end;

    local Range = Spread.Range;

    return p35:getBaseSpread() <= Range.Min + (Range.Max - Range.Min) * 0.3;
end;

local function updatePendingPress(p37: any, p38: number) -- Line: 286
    -- upvalues: u14 (ref), u16 (ref), u7 (ref), u6 (copy), u17 (ref), u18 (ref), u15 (ref)
    if not u14 then
        return;
    end;

    if not (p37 and (p37 == u14 and p37.Rounds < u16)) then
        if p37 ~= u14 or p38 - u15 > 0.5 then
            if not u14 then
                return;
            end;

            u14 = nil;

            if u7 then
                u7(Enum.UserInputState.End, u6);
            end;
        end;

        return;
    end;

    if u14 then
        u14 = nil;

        if u7 then
            u7(Enum.UserInputState.End, u6);
        end;
    end;

    u17 = u17 + 1;
    u18 = p38;
end;

local function step() -- Line: 302
    -- upvalues: u10 (ref), InventoryController (copy), u14 (ref), u16 (ref), u7 (ref), u6 (copy), u17 (ref), u18 (ref), u15 (ref), FlashEffect (copy), u11 (ref), u19 (ref), u9 (ref), getHoveredEnemy (copy), u12 (ref), u13 (ref), Random_new_ret (copy)
    if u10 then
        return;
    end;

    local os_clock_ret = os.clock();
    local CurrentEquipped = InventoryController.getCurrentEquipped();

    if not CurrentEquipped or CurrentEquipped.Properties.Class ~= "Weapon" then
        CurrentEquipped = nil;
    end;

    if u14 then
        if CurrentEquipped and (CurrentEquipped == u14 and CurrentEquipped.Rounds < u16) then
            if u14 then
                u14 = nil;

                if u7 then
                    u7(Enum.UserInputState.End, u6);
                end;
            end;

            u17 = u17 + 1;
            u18 = os_clock_ret;
        elseif (CurrentEquipped ~= u14 or os_clock_ret - u15 > 0.5) and u14 then
            u14 = nil;

            if u7 then
                u7(Enum.UserInputState.End, u6);
            end;
        end;
    end;

    if not (CurrentEquipped and (CurrentEquipped.Rounds > 0 and not FlashEffect.IsFlashed())) then
        if u11 then
            if u14 then
                u14 = nil;

                if u7 then
                    u7(Enum.UserInputState.End, u6);
                end;
            end;

            u11 = nil;
            u17 = 0;
            u18 = nil;
            u19 = 0;
            u9 = 0;
        end;

        return;
    end;

    if not u11 and os_clock_ret < u9 then
        return;
    end;

    u9 = os_clock_ret + 0.03333333333333333;
    debug.profilebegin("MobileAutoShootController.Scan");
    local v39, v40 = getHoveredEnemy(CurrentEquipped.IsAiming and (CurrentEquipped.Properties.Range or 180) or 180);
    debug.profileend();

    if not v39 then
        if u11 and os_clock_ret - u12 > 0.12 then
            if u14 then
                u14 = nil;

                if u7 then
                    u7(Enum.UserInputState.End, u6);
                end;
            end;

            u11 = nil;
            u17 = 0;
            u18 = nil;
            u19 = 0;
            u9 = 0;
        end;

        return;
    end;

    u12 = os_clock_ret;

    if not u11 then
        u11 = os_clock_ret;
        u13 = Random_new_ret:NextNumber(0.12, 0.2);
    end;

    if u14 or (CurrentEquipped.IsShooting or os_clock_ret - u11 < u13) then
        return;
    end;

    if u17 >= (CurrentEquipped.Properties.Automatic and (v40 <= 30 and (1 / 0) or (v40 <= 80 and 4 or 2)) or 1) then
        local v41;

        if u18 and os_clock_ret - u18 < 0.9 then
            local Recoil = CurrentEquipped.Recoil;

            if Recoil and Recoil.Time > Recoil.ActiveFireRate * 0.25 then
                v41 = false;
            else
                local Spread = CurrentEquipped.Properties.Spread;

                if Spread then
                    local Range = Spread.Range;
                    v41 = CurrentEquipped:getBaseSpread() <= Range.Min + (Range.Max - Range.Min) * 0.3;
                else
                    v41 = true;
                end;
            end;
        else
            v41 = true;
        end;

        if not v41 then
            return;
        end;

        u17 = 0;
        u19 = os_clock_ret + Random_new_ret:NextNumber(0, 0.04);
    end;

    if u19 <= os_clock_ret then
        if not u7 then
            return;
        end;

        u14 = CurrentEquipped;
        u15 = os.clock();
        u16 = CurrentEquipped.Rounds;
        u7(Enum.UserInputState.Begin, u6);
    end;
end;

local function setEnabled(p42: boolean) -- Line: 371
    -- upvalues: u8 (ref), RunServiceController (copy), step (copy), u14 (ref), u7 (ref), u6 (copy), u11 (ref), u17 (ref), u18 (ref), u19 (ref), u9 (ref)
    if p42 and not u8 then
        u8 = RunServiceController.BindToRenderStep("MobileAutoShootController.Step", step);

        return;
    end;

    if not p42 and u8 then
        u8:Disconnect();
        u8 = nil;

        if u14 then
            u14 = nil;

            if u7 then
                u7(Enum.UserInputState.End, u6);
            end;
        end;

        u11 = nil;
        u17 = 0;
        u18 = nil;
        u19 = 0;
        u9 = 0;
    end;
end;

function v1.SetManualFireHeld(p43: boolean) -- Line: 386
    -- upvalues: u10 (ref), u14 (ref), u11 (ref), u17 (ref), u18 (ref), u19 (ref), u9 (ref)
    u10 = p43;

    if p43 then
        u14 = nil;
        u11 = nil;
        u17 = 0;
        u18 = nil;
        u19 = 0;
        u9 = 0;
    end;
end;

function v1.Start() -- Line: 398
    -- upvalues: u3 (copy), ReplicatedStorage (copy), u7 (ref), Workspace (copy), CharacterResolver (copy), RaycastParams_new_ret (copy), LocalPlayer (copy), u14 (ref), u6 (copy), u11 (ref), u17 (ref), u18 (ref), u19 (ref), u9 (ref), u8 (ref), RunServiceController (copy), step (copy), DataController (copy)
    if not u3 then
        return;
    end;

    u7 = require(ReplicatedStorage.Controllers.InputController.Actions.Fire).Callback;
    Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() -- Line: 407
        -- upvalues: CharacterResolver (ref), Workspace (ref), RaycastParams_new_ret (ref)
        local LocalCharacter = CharacterResolver.getLocalCharacter();
        local v44 = {};

        if LocalCharacter then
            table.insert(v44, LocalCharacter);
        end;

        if Workspace.CurrentCamera then
            table.insert(v44, Workspace.CurrentCamera);
        end;

        RaycastParams_new_ret.FilterDescendantsInstances = v44;
    end);
    CharacterResolver.observeCharacter(LocalPlayer, function(p45: userdata?) -- Line: 411
        -- upvalues: Workspace (ref), RaycastParams_new_ret (ref), u14 (ref), u7 (ref), u6 (ref), u11 (ref), u17 (ref), u18 (ref), u19 (ref), u9 (ref)
        local v46 = {};

        if p45 then
            table.insert(v46, p45);
        end;

        if Workspace.CurrentCamera then
            table.insert(v46, Workspace.CurrentCamera);
        end;

        RaycastParams_new_ret.FilterDescendantsInstances = v46;

        if u14 then
            u14 = nil;

            if u7 then
                u7(Enum.UserInputState.End, u6);
            end;
        end;

        u11 = nil;
        u17 = 0;
        u18 = nil;
        u19 = 0;
        u9 = 0;

        return function() -- Line: 414
        end;
    end);

    if not u8 then
        u8 = RunServiceController.BindToRenderStep("MobileAutoShootController.Step", step);
    end;

    DataController.CreateListener(LocalPlayer, "Settings.Game.Other.Mobile Auto Shoot", function(p47: boolean?) -- Line: 419
        -- upvalues: u8 (ref), RunServiceController (ref), step (ref), u14 (ref), u7 (ref), u6 (ref), u11 (ref), u17 (ref), u18 (ref), u19 (ref), u9 (ref)
        local v48 = p47 ~= false;

        if v48 and not u8 then
            u8 = RunServiceController.BindToRenderStep("MobileAutoShootController.Step", step);
        elseif not v48 and u8 then
            u8:Disconnect();
            u8 = nil;

            if u14 then
                u14 = nil;

                if u7 then
                    u7(Enum.UserInputState.End, u6);
                end;
            end;

            u11 = nil;
            u17 = 0;
            u18 = nil;
            u19 = 0;
            u9 = 0;
        end;

        return nil;
    end);
end;

return v1;