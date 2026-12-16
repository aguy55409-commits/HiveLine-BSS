-- ReplicatedStorage.Interface.Screens.Gameplay.Middle.MobileButtons
-- Decompiled with Potassium's decompiler.

local u1 = {};
local CollectionService = game:GetService("CollectionService");
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local UserInputService = game:GetService("UserInputService");
local TweenService = game:GetService("TweenService");
local RunService = game:GetService("RunService");
local Players = game:GetService("Players");
require(ReplicatedStorage.Database.Custom.Types);
require(script:WaitForChild("Types"));
local CharacterController = require(ReplicatedStorage.Controllers.CharacterController);
local InventoryController = require(ReplicatedStorage.Controllers.InventoryController);
local MobileAutoShootController = require(ReplicatedStorage.Controllers.MobileAutoShootController);
local CaseSceneController = require(ReplicatedStorage.Controllers.CaseSceneController);
local BlackMarketSceneController = require(ReplicatedStorage.Controllers.BlackMarketSceneController);
local SpectateController = require(ReplicatedStorage.Controllers.SpectateController);
local InspectController = require(ReplicatedStorage.Controllers.InspectController);
local DataController = require(ReplicatedStorage.Controllers.DataController);
local HintController = require(ReplicatedStorage.Controllers.HintController);
local RunServiceController = require(ReplicatedStorage.Controllers.RunServiceController);
local SurvivalDownedController = require(ReplicatedStorage.Controllers.SurvivalDownedController);
local SurvivalPowerController = require(ReplicatedStorage.Controllers.SurvivalPowerController);
local SurvivalDowned = require(ReplicatedStorage.Components.Common.SurvivalDowned);
local Skins = require(ReplicatedStorage.Database.Components.Libraries.Skins);
local GameState = require(ReplicatedStorage.Database.Components.GameState);
local CanPlayerUseChatService = require(ReplicatedStorage.Database.Components.Common.Roblox.CanPlayerUseChatService);
local CenterScreenRaycast = require(ReplicatedStorage.Components.Common.CenterScreenRaycast);
local IsInBuyArea = require(ReplicatedStorage.Database.Components.Common.IsInBuyArea);
local TutorialPurchaseLock = require(ReplicatedStorage.Components.Common.TutorialPurchaseLock);
local IsTutorialMode = require(ReplicatedStorage.Components.Common.IsTutorialMode);
local IsSurvivalMode = require(ReplicatedStorage.Components.Common.IsSurvivalMode);
local IsPlayingTeam = require(ReplicatedStorage.Components.Common.IsPlayingTeam);
local GetUserPlatform = require(ReplicatedStorage.Components.Common.GetUserPlatform);
local CharacterResolver = require(ReplicatedStorage.Components.Common.CharacterResolver);
local ApplyMobileButtonLayout = require(ReplicatedStorage.Components.Common.ApplyMobileButtonLayout);
local Constants = require(ReplicatedStorage.Database.Custom.Constants);
local Mobile = require(ReplicatedStorage.Database.Custom.GameStats.UI.Mobile);
local Remotes = require(ReplicatedStorage.Database.Security.Remotes);
local Router = require(ReplicatedStorage.Database.Security.Router);
local Profiler = require(ReplicatedStorage.Shared.Profiler);
local Promise = require(ReplicatedStorage.Shared.Promise);
local TeamSelection = require(ReplicatedStorage.Interface.Screens.Gameplay.Middle.TeamSelection);
local BuyMenu = require(ReplicatedStorage.Interface.Screens.Gameplay.Middle.BuyMenu);
local Leaderboard = require(ReplicatedStorage.Interface.Screens.Gameplay.Middle.Leaderboard);
local Chat = require(ReplicatedStorage.Interface.Screens.Gameplay.Middle.Chat);
local HoverBomb = require(ReplicatedStorage.Interface.Screens.Gameplay.Middle.HoverBomb);
local Top = require(ReplicatedStorage.Interface.Screens.Menu.Top);
local ChatModes = require(ReplicatedStorage.Database.Custom.GameStats.UI.Chat.ChatModes);
local Rarities = require(ReplicatedStorage.Database.Custom.GameStats.Rarities);
local script_Buttons = require(script.Buttons);
local script_Loadout = require(script.Loadout);
local script_TouchIntent = require(script.TouchIntent);
local LocalPlayer = Players.LocalPlayer;
local workspace_CurrentCamera = workspace.CurrentCamera;
local CameraInput = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule"):WaitForChild("CameraModule"):WaitForChild("CameraInput"));
local RaycastParams_new_ret = RaycastParams.new();
RaycastParams_new_ret.FilterType = Enum.RaycastFilterType.Exclude;
RaycastParams_new_ret.IgnoreWater = false;
local v2 = GetUserPlatform();
local u3 = table.find(v2, "Mobile") and #v2 <= 1;
local u4 = nil;
local u5 = nil;
local u6 = nil;
local u7 = nil;
local u8 = false;
local u9 = 0;
local u10 = false;
local u11 = {};
local u12 = {};
local u13 = {};
local TweenInfo_new_ret = TweenInfo.new(0.1, Enum.EasingStyle.Cubic, Enum.EasingDirection.In);
local BUTTONS_WITH_EXPLICIT_INPUT_ENDED = script_Buttons.BUTTONS_WITH_EXPLICIT_INPUT_ENDED;
local BUTTONS_WITH_EXPLICIT_HANDLERS = script_Buttons.BUTTONS_WITH_EXPLICIT_HANDLERS;
local BUTTONS_EXCLUDED_FROM_CLEARING = script_Buttons.BUTTONS_EXCLUDED_FROM_CLEARING;
local BUTTONS_WITH_CAMERA_DRAG = script_Buttons.BUTTONS_WITH_CAMERA_DRAG;
local SPECTATE_MOBILE_BUTTONS = script_Buttons.SPECTATE_MOBILE_BUTTONS;
local GAMEPLAY_MOBILE_BUTTONS = script_Buttons.GAMEPLAY_MOBILE_BUTTONS;
local table_freeze_ret = table.freeze({ "Shoot", "AlternativeAction", "Reload", "Inspect", "Drop", "Primary", "Secondary", "Melee", "Grenade1", "Grenade2", "Grenade3", "Grenade4", "Bomb" });
local table_freeze_ret2 = table.freeze({
    Shoot = true,
    AlternativeAction = true,
    Reload = true,
    Inspect = true
});
local u14 = { "EndScreen", "Halftime" };
local u15 = nil;
local u16 = nil;
local u17 = nil;

local function GetWeaponDataFromInstance(p18: userdata?) -- Line: 149
    -- upvalues: CollectionService (copy)
    while p18 do
        if CollectionService:HasTag(p18, "WeaponDropped") then
            local Attribute = p18:GetAttribute("Weapon");
            local Attribute2 = p18:GetAttribute("Skin");

            if Attribute and Attribute2 then
                return Attribute, Attribute2, p18.Name;
            end;

            break;
        end;

        p18 = p18.Parent;
    end;

    return nil, nil, nil;
end;

local function GetPingRaycastResult(...) -- Line: 166
    -- upvalues: workspace_CurrentCamera (copy), RaycastParams_new_ret (copy)
    local v19 = { workspace_CurrentCamera, ... };
    RaycastParams_new_ret.FilterDescendantsInstances = v19;
    local v20 = workspace:Raycast(workspace_CurrentCamera.CFrame.Position, workspace_CurrentCamera.CFrame.LookVector * 1000, RaycastParams_new_ret);

    while v20 and v20.Instance do
        local Instance2 = v20.Instance;

        if not Instance2:IsA("BasePart") or Instance2.Transparency <= 0.98 then
            break;
        end;

        table.insert(v19, Instance2);
        RaycastParams_new_ret.FilterDescendantsInstances = v19;
        v20 = workspace:Raycast(v20.Position, workspace_CurrentCamera.CFrame.LookVector.Unit * (1000 - v20.Distance), RaycastParams_new_ret);
    end;

    return v20;
end;

local function ValidateButtonTouch(p21: userdata, p22: userdata?) -- Line: 193
    -- upvalues: u11 (copy)
    local v23 = u11[p21];
    local v24;

    if v23 == nil then
        v24 = false;
    else
        v24 = p22 == nil and true or p22 == v23;
    end;

    return v24;
end;

local function IsNewTouch(p25: userdata) -- Line: 198
    return p25.UserInputState == Enum.UserInputState.Begin;
end;

local function IsPressInput(p26: userdata) -- Line: 202
    return p26.UserInputType == Enum.UserInputType.Touch and true or p26.UserInputType == Enum.UserInputType.MouseButton1;
end;

local u27 = nil;

local function TrackButtonTouchStart(u28: userdata, p29: userdata) -- Line: 209
    -- upvalues: u11 (copy), BUTTONS_WITH_CAMERA_DRAG (copy), script_TouchIntent (copy), u27 (ref)
    if not u11[u28] and p29.UserInputState == Enum.UserInputState.Begin then
        u11[u28] = p29;

        if not BUTTONS_WITH_CAMERA_DRAG[u28.Name] then
            script_TouchIntent.track(p29, u28, function(p30: userdata) -- Line: 215
                -- upvalues: u27 (ref), u28 (copy)
                if u27 then
                    u27(u28, p30);
                end;
            end);
        end;
    end;
end;

local function TrackButtonTouchEnd(p31: userdata, p32: userdata) -- Line: 224
    -- upvalues: u11 (copy)
    if u11[p31] == p32 then
        u11[p31] = nil;
    end;
end;

local function IsInputInsideButton(p33: userdata, p34: userdata) -- Line: 231
    local Position = p34.Position;
    local AbsolutePosition = p33.AbsolutePosition;
    local AbsoluteSize = p33.AbsoluteSize;
    local v35;

    if Position.X >= AbsolutePosition.X and (Position.X <= AbsolutePosition.X + AbsoluteSize.X and Position.Y >= AbsolutePosition.Y) then
        v35 = Position.Y <= AbsolutePosition.Y + AbsoluteSize.Y;
    else
        v35 = false;
    end;

    return v35;
end;

local function SetButtonVisibility(p36: string, p37: boolean) -- Line: 241
    -- upvalues: u15 (ref), u13 (copy)
    local v38 = u15:FindFirstChild(p36);

    if v38 then
        if p37 then
            p37 = not u13[p36];
        end;

        v38.Visible = p37;
    end;
end;

local function CanUseVIPMenu() -- Line: 251
    -- upvalues: RunService (copy), Constants (copy), LocalPlayer (copy)
    if RunService:IsStudio() then
        return true;
    end;

    local v39 = (workspace:GetAttribute("IsVIPServer") == true or Constants.VIP_MENU_OPEN_TO_ALL) and LocalPlayer:GetAttribute("CanUseVIPMenu") == true;

    return v39;
end;

local function SetToggledIndicator(p40: userdata?, p41: boolean) -- Line: 259
    if p40 then
        p40 = p40:FindFirstChild("Toggled");
    end;

    if p40 and (p40:IsA("GuiObject") and p40.Visible ~= p41) then
        p40.Visible = p41;
    end;
end;

local function IsAlternativeActionActive() -- Line: 266
    -- upvalues: u5 (ref), InventoryController (copy)
    if u5 ~= nil then
        return true;
    end;

    local CurrentEquipped = InventoryController.getCurrentEquipped();
    local v42 = CurrentEquipped and CurrentEquipped.Viewmodel and CurrentEquipped.Viewmodel.Bobble;

    if v42 then
        v42 = v42.IsAiming;
    end;

    return v42 == true;
end;

local function UpdateToggledIndicators() -- Line: 278
    -- upvalues: u15 (ref), CharacterController (copy), IsSurvivalMode (copy), Leaderboard (copy), u5 (ref), InventoryController (copy)
    local Crouch = u15:FindFirstChild("Crouch");
    local v43 = CharacterController.GetCrouchState() == true;

    if Crouch then
        Crouch = Crouch:FindFirstChild("Toggled");
    end;

    if Crouch and (Crouch:IsA("GuiObject") and Crouch.Visible ~= v43) then
        Crouch.Visible = v43;
    end;

    local ToggleWalk = u15:FindFirstChild("ToggleWalk");
    local v44;

    if IsSurvivalMode() then
        v44 = CharacterController.GetSprintState();
    else
        v44 = CharacterController.GetWalkState();
    end;

    local v45 = v44 == true;

    if ToggleWalk then
        ToggleWalk = ToggleWalk:FindFirstChild("Toggled");
    end;

    if ToggleWalk and (ToggleWalk:IsA("GuiObject") and ToggleWalk.Visible ~= v45) then
        ToggleWalk.Visible = v45;
    end;

    local ToggleScoreboard = u15:FindFirstChild("ToggleScoreboard");
    local v46 = Leaderboard.IsOpen() == true;

    if ToggleScoreboard then
        ToggleScoreboard = ToggleScoreboard:FindFirstChild("Toggled");
    end;

    if ToggleScoreboard and (ToggleScoreboard:IsA("GuiObject") and ToggleScoreboard.Visible ~= v46) then
        ToggleScoreboard.Visible = v46;
    end;

    local AlternativeAction = u15:FindFirstChild("AlternativeAction");
    local v47;

    if u5 == nil then
        local CurrentEquipped = InventoryController.getCurrentEquipped();
        local v48 = CurrentEquipped and CurrentEquipped.Viewmodel and CurrentEquipped.Viewmodel.Bobble;

        if v48 then
            v48 = v48.IsAiming;
        end;

        v47 = v48 == true;
    else
        v47 = true;
    end;

    if AlternativeAction then
        AlternativeAction = AlternativeAction:FindFirstChild("Toggled");
    end;

    if AlternativeAction and (AlternativeAction:IsA("GuiObject") and AlternativeAction.Visible ~= v47) then
        AlternativeAction.Visible = v47;
    end;
end;

local function UpdateButtonVisibilityForSpectate(p49: boolean) -- Line: 288
    -- upvalues: u15 (ref), GAMEPLAY_MOBILE_BUTTONS (copy), SPECTATE_MOBILE_BUTTONS (copy), u13 (copy), script_Loadout (copy), u10 (ref)
    if not u15 then
        return;
    end;

    for _, v in ipairs(GAMEPLAY_MOBILE_BUTTONS) do
        local v50 = not p49 or table.find(SPECTATE_MOBILE_BUTTONS, v) ~= nil;
        local v51 = u15:FindFirstChild(v);

        if v51 then
            if v50 then
                v50 = not u13[v];
            end;

            v51.Visible = v50;
        end;
    end;

    for _, v in ipairs(script_Loadout.GetSlotButtonNames()) do
        local v52 = not p49 and script_Loadout.IsSlotFilled(v);
        local v53 = u15:FindFirstChild(v);

        if v53 then
            if v52 then
                v52 = not u13[v];
            end;

            v53.Visible = v52;
        end;
    end;

    local v54 = not u10 and u15:FindFirstChild("Chat");

    if v54 then
        v54.Visible = false;
    end;
end;

local function IsSiblingFrameVisible(p55: string) -- Line: 305
    -- upvalues: u16 (ref), u15 (ref)
    local v56 = u16 or u15 and u15.Parent;

    if v56 then
        v56 = v56:FindFirstChild(p55);
    end;

    local v57;

    if v56 == nil then
        v57 = false;
    else
        v57 = v56:IsA("GuiObject") and v56.Visible;
    end;

    return v57;
end;

local function GetDesiredFrameVisibility(p58: userdata?) -- Line: 311
    -- upvalues: u3 (copy), u14 (copy), u16 (ref), u15 (ref), LocalPlayer (copy), IsPlayingTeam (copy)
    if not u3 then
        return false;
    end;

    for _, v in ipairs(u14) do
        local v59 = u16 or u15 and u15.Parent;

        if v59 then
            v59 = v59:FindFirstChild(v);
        end;

        local v60;

        if v59 == nil then
            v60 = false;
        else
            v60 = v59:IsA("GuiObject") and v59.Visible;
        end;

        if v60 then
            return false;
        end;
    end;

    local Character = LocalPlayer.Character;

    if Character == p58 then
        Character = nil;
    end;

    local v61;

    if Character == nil then
        v61 = false;
    else
        v61 = Character:IsDescendantOf(workspace);
    end;

    local v62 = u16 or u15 and u15.Parent;

    if v62 then
        v62 = v62:FindFirstChild("TeamSelection");
    end;

    local v63;

    if v62 == nil then
        v63 = false;
    else
        v63 = v62:IsA("GuiObject") and v62.Visible;
    end;

    if v63 and not (v61 and IsPlayingTeam(LocalPlayer:GetAttribute("Team"))) then
        return false;
    end;

    return v61 or LocalPlayer:GetAttribute("IsSpectating") == true;
end;

local u64 = nil;

local function RefreshButtonVisibility(p65: userdata?, p66: boolean?) -- Line: 340
    -- upvalues: u15 (ref), GetDesiredFrameVisibility (copy), LocalPlayer (copy), u64 (ref), UpdateButtonVisibilityForSpectate (copy)
    if not u15 then
        return;
    end;

    local v67 = GetDesiredFrameVisibility(p65);
    local Visible = u15.Visible;
    u15.Visible = v67;
    local v68 = LocalPlayer:GetAttribute("IsSpectating") == true;

    if v67 and (p66 ~= false or (not Visible or u64 ~= v68)) then
        UpdateButtonVisibilityForSpectate(v68);
    end;

    u64 = v68;
end;

local function GetHoveredHostage() -- Line: 355
    -- upvalues: CenterScreenRaycast (copy)
    return CenterScreenRaycast.GetHoveredHostage();
end;

local function GetHoveredBreakableDoor() -- Line: 359
    -- upvalues: CenterScreenRaycast (copy), CollectionService (copy)
    local v69 = {};
    local v70 = CenterScreenRaycast.FindTaggedModelInSight("BreakableDoor", 8);

    if v70 and (v70:IsA("Model") and v70:GetAttribute("Destroyed") ~= true) then
        table.insert(v69, v70);

        for _, v in CollectionService:GetTagged("BreakableDoor") do
            if v ~= v70 and v:GetAttribute("Destroyed") ~= true then
                local BreakableDoorHingePivot = v70:FindFirstChild("BreakableDoorHingePivot");
                local BreakableDoorHingePivot2 = v:FindFirstChild("BreakableDoorHingePivot");

                if BreakableDoorHingePivot and (BreakableDoorHingePivot2 and (BreakableDoorHingePivot.Position - BreakableDoorHingePivot2.Position).Magnitude <= 20) then
                    table.insert(v69, v);
                end;
            end;
        end;
    end;

    return v69;
end;

local function MultiplyUdim2(p71, p72: number) -- Line: 387
    return UDim2.fromScale(p71.X.Scale * p72, p71.Y.Scale * p72);
end;

local function GetButtonRestingSize(p73: userdata) -- Line: 391
    -- upvalues: u12 (copy)
    return u12[p73] or p73.Size;
end;

local function SetButtonRestingSize(p74: userdata, p75) -- Line: 395
    -- upvalues: u12 (copy)
    u12[p74] = p75 or p74.Size;
end;

local function TweenButtonToRestingScale(p76: userdata, p77: number) -- Line: 399
    -- upvalues: TweenService (copy), TweenInfo_new_ret (copy), u12 (copy)
    local v78 = {};
    local v79 = u12[p76] or p76.Size;
    v78.Size = UDim2.fromScale(v79.X.Scale * p77, v79.Y.Scale * p77);
    TweenService:Create(p76, TweenInfo_new_ret, v78):Play();
end;

u27 = function(p80: userdata, p81: userdata) -- Line: 407
    -- upvalues: u11 (copy), TweenButtonToRestingScale (copy)
    if u11[p80] == p81 then
        u11[p80] = nil;
    end;

    TweenButtonToRestingScale(p80, 1);
end;

local function GetCurrentEquipped() -- Line: 415
    -- upvalues: Promise (copy), InventoryController (copy)
    return Promise.new(function(p82, p83) -- Line: 416
        -- upvalues: InventoryController (ref)
        local CurrentEquipped = InventoryController.getCurrentEquipped();

        if CurrentEquipped then
            p82(CurrentEquipped);

            return;
        end;

        p83("Failed to fetch current equipped");
    end):catch(warn);
end;

local function SetInteractIcon(p84: boolean, p85: boolean) -- Line: 427
    -- upvalues: u15 (ref), u13 (copy)
    u15.Interact.Defuse.Visible = p84;
    u15.Interact.Use.Visible = p85;
    local v86 = p84 or p85;
    local Interact = u15:FindFirstChild("Interact");

    if Interact then
        if v86 then
            v86 = not u13.Interact;
        end;

        Interact.Visible = v86;
    end;
end;

local function DoButtonsOverlap(p87: userdata, p88: userdata) -- Line: 434
    local AbsolutePosition = p87.AbsolutePosition;
    local v89 = p87.AbsolutePosition + p87.AbsoluteSize;
    local AbsolutePosition2 = p88.AbsolutePosition;
    local v90 = p88.AbsolutePosition + p88.AbsoluteSize;
    local v91;

    if AbsolutePosition.X < v90.X and (AbsolutePosition2.X < v89.X and AbsolutePosition.Y < v90.Y) then
        v91 = AbsolutePosition2.Y < v89.Y;
    else
        v91 = false;
    end;

    return v91;
end;

local function UpdateInteractButton() -- Line: 440
    -- upvalues: u15 (ref), LocalPlayer (copy), SpectateController (copy), u13 (copy), SurvivalDowned (copy), SurvivalDownedController (copy), SurvivalPowerController (copy), CollectionService (copy), u8 (ref), HoverBomb (copy), CenterScreenRaycast (copy), GetHoveredBreakableDoor (copy)
    if not u15 then
        return;
    end;

    if LocalPlayer:GetAttribute("IsSpectating") == true then
        local v92 = SpectateController.GetTakeoverBot() ~= nil;
        u15.Interact.Defuse.Visible = false;
        u15.Interact.Use.Visible = v92;
        local Interact = u15:FindFirstChild("Interact");

        if Interact then
            if v92 then
                v92 = not u13.Interact;
            end;

            Interact.Visible = v92;
        end;

        return;
    end;

    if SurvivalDowned.IsDowned(LocalPlayer) then
        u15.Interact.Defuse.Visible = false;
        u15.Interact.Use.Visible = false;
        local Interact = u15:FindFirstChild("Interact");

        if Interact then
            Interact.Visible = false;
        end;

        return;
    end;

    if SurvivalDownedController.WantsUse() then
        u15.Interact.Defuse.Visible = false;
        u15.Interact.Use.Visible = true;
        local Interact = u15:FindFirstChild("Interact");

        if Interact then
            Interact.Visible = not u13.Interact;
        end;

        return;
    end;

    if SurvivalPowerController.WantsUse() then
        u15.Interact.Defuse.Visible = false;
        u15.Interact.Use.Visible = true;
        local Interact = u15:FindFirstChild("Interact");

        if Interact then
            Interact.Visible = not u13.Interact;
        end;

        return;
    end;

    local Shop = u15.Shop;

    if Shop.Visible then
        local Interact = u15.Interact;
        local AbsolutePosition = Shop.AbsolutePosition;
        local v93 = Shop.AbsolutePosition + Shop.AbsoluteSize;
        local AbsolutePosition2 = Interact.AbsolutePosition;
        local v94 = Interact.AbsolutePosition + Interact.AbsoluteSize;
        local v95;

        if AbsolutePosition.X < v94.X and (AbsolutePosition2.X < v93.X and AbsolutePosition.Y < v94.Y) then
            v95 = AbsolutePosition2.Y < v93.Y;
        else
            v95 = false;
        end;

        if v95 then
            u15.Interact.Defuse.Visible = false;
            u15.Interact.Use.Visible = false;
            local Interact2 = u15:FindFirstChild("Interact");

            if Interact2 then
                Interact2.Visible = false;
            end;

            return;
        end;
    end;

    local v96 = CollectionService:GetTagged("Bomb")[1];
    local v97;

    if v96 then
        v97 = v96:GetAttribute("Defused") or (v96:GetAttribute("Exploding") or v96:GetAttribute("Exploded"));
    else
        v97 = v96;
    end;

    local v98 = u8 or LocalPlayer:GetAttribute("IsDefusingBomb") == true;
    local v99 = v96 and (not v97 and HoverBomb.IsDefuseAllowed());

    if v99 then
        if not v98 then
            v98 = v96:GetAttribute("CanDefuse") and not v96:GetAttribute("IsGettingDefused");
        end;
    else
        v98 = v99;
    end;

    local v100 = #CollectionService:GetTagged("IsHoveringInteractable") > 0;
    local v101 = CenterScreenRaycast.GetHoveredHostage() ~= nil;
    local v102 = GetHoveredBreakableDoor();
    local v103;

    if v102 == nil then
        v103 = false;
    else
        v103 = #v102 > 0;
    end;

    if v98 then
        u15.Interact.Defuse.Visible = true;
        u15.Interact.Use.Visible = false;
        local Interact = u15:FindFirstChild("Interact");

        if Interact then
            Interact.Visible = not u13.Interact;
        end;
    else
        local v104 = v100 or (v101 or v103);
        u15.Interact.Defuse.Visible = false;
        u15.Interact.Use.Visible = v104;
        local Interact = u15:FindFirstChild("Interact");

        if Interact then
            if v104 then
                v104 = not u13.Interact;
            end;

            Interact.Visible = v104;
        end;
    end;
end;

local u105 = "";

local function HandsBusyStateChanged() -- Line: 517
    -- upvalues: SurvivalDowned (copy), LocalPlayer (copy), InventoryController (copy), u105 (ref)
    local v106;

    if SurvivalDowned.AreHandsBusy(LocalPlayer) then
        local CurrentEquipped = InventoryController.getCurrentEquipped();
        local v107;

        if CurrentEquipped then
            v107 = CurrentEquipped.Properties.Slot;
        else
            v107 = nil;
        end;

        local v108 = SurvivalDowned.CanUseSlot(LocalPlayer, v107);
        v106 = `{SurvivalDowned.IsDowned(LocalPlayer)}:{v108}`;
    else
        v106 = "";
    end;

    local v109 = v106 ~= u105;
    u105 = v106;

    return v109;
end;

local function UpdateHandsBusyButtons() -- Line: 532
    -- upvalues: SurvivalDowned (copy), LocalPlayer (copy), InventoryController (copy), table_freeze_ret (copy), table_freeze_ret2 (copy), u15 (ref)
    if not SurvivalDowned.AreHandsBusy(LocalPlayer) then
        return;
    end;

    local CurrentEquipped = InventoryController.getCurrentEquipped();
    local v110;

    if CurrentEquipped then
        v110 = CurrentEquipped.Properties.Slot;
    else
        v110 = nil;
    end;

    local v111 = SurvivalDowned.CanUseSlot(LocalPlayer, v110);

    for _, v in table_freeze_ret do
        if not (v111 and table_freeze_ret2[v]) then
            local v112 = u15:FindFirstChild(v);

            if v112 then
                v112.Visible = false;
            end;
        end;
    end;

    if SurvivalDowned.IsDowned(LocalPlayer) then
        local Jump = u15:FindFirstChild("Jump");

        if Jump then
            Jump.Visible = false;
        end;

        local Crouch = u15:FindFirstChild("Crouch");

        if Crouch then
            Crouch.Visible = false;
        end;
    end;
end;

local function HasAlternativeAction(p113) -- Line: 550
    -- upvalues: GameState (copy)
    if not (p113 and p113.Properties) then
        return false;
    end;

    local Properties = p113.Properties;

    return (Properties.HasScope == true or Properties.HasSuppressor == true) and true or ((Properties.ShootingOptions == "Burst" or Properties.ShootingOptions == "Revolver") and true or ((Properties.Type == "Equipment" or (Properties.Class == "Grenade" and true or Properties.Slot == "Grenade")) and GameState.GetState() ~= "Buy Period" and true or false));
end;

local function UpdateAlternativeActionButton() -- Line: 570
    -- upvalues: SpectateController (copy), u15 (ref), HasAlternativeAction (copy), InventoryController (copy), u13 (copy)
    if SpectateController.IsLocalPlayerDead() then
        local AlternativeAction = u15:FindFirstChild("AlternativeAction");

        if AlternativeAction then
            AlternativeAction.Visible = false;
        end;

        return;
    end;

    local v114 = HasAlternativeAction(InventoryController.getCurrentEquipped());
    local AlternativeAction = u15:FindFirstChild("AlternativeAction");

    if AlternativeAction then
        if v114 then
            v114 = not u13.AlternativeAction;
        end;

        AlternativeAction.Visible = v114;
    end;
end;

local function CanDropCurrentEquipped(p115) -- Line: 579
    -- upvalues: SpectateController (copy), IsTutorialMode (copy), GameState (copy)
    if not p115 or (SpectateController.IsLocalPlayerDead() or IsTutorialMode()) then
        return false;
    end;

    local Properties = p115.Properties;

    if not Properties then
        return false;
    end;

    local v116;

    if Properties.Class == "Melee" then
        v116 = workspace:GetAttribute("VIPKnifeDropEnabled") == true;
    else
        v116 = false;
    end;

    if not (Properties.Droppable or v116) then
        return false;
    end;

    if GameState.GetState() == "Warmup" or workspace:GetAttribute("Gamemode") == "Deathmatch" then
        return false;
    end;

    return (Properties.Class ~= "C4" or not p115.IsPlanting) and true or false;
end;

local function UpdateDropButton() -- Line: 604
    -- upvalues: CanDropCurrentEquipped (copy), InventoryController (copy), u15 (ref), u13 (copy)
    local v117 = CanDropCurrentEquipped(InventoryController.getCurrentEquipped());
    local Drop = u15:FindFirstChild("Drop");

    if Drop then
        if v117 then
            v117 = not u13.Drop;
        end;

        Drop.Visible = v117;
    end;
end;

local function UpdateReloadButton() -- Line: 608
    -- upvalues: SpectateController (copy), u15 (ref), InventoryController (copy), u13 (copy)
    if SpectateController.IsLocalPlayerDead() then
        local Reload = u15:FindFirstChild("Reload");

        if Reload then
            Reload.Visible = false;
        end;

        return;
    end;

    local CurrentEquipped = InventoryController.getCurrentEquipped();
    local v118;

    if CurrentEquipped == nil then
        v118 = false;
    else
        v118 = CurrentEquipped.Properties.Class == "Weapon";
    end;

    local Reload = u15:FindFirstChild("Reload");

    if Reload then
        if v118 then
            v118 = not u13.Reload;
        end;

        Reload.Visible = v118;
    end;
end;

local function UpdatePingButton() -- Line: 619
    -- upvalues: LocalPlayer (copy), SpectateController (copy), u15 (ref), u13 (copy)
    if LocalPlayer:GetAttribute("IsSpectating") == true or SpectateController.IsLocalPlayerDead() then
        local Ping = u15:FindFirstChild("Ping");

        if Ping then
            Ping.Visible = false;
        end;

        return;
    end;

    local v119 = workspace:GetAttribute("Gamemode") ~= "Deathmatch";
    local Ping = u15:FindFirstChild("Ping");

    if Ping then
        if v119 then
            v119 = not u13.Ping;
        end;

        Ping.Visible = v119;
    end;
end;

local function UpdateInspectButton() -- Line: 629
    -- upvalues: u15 (ref), SpectateController (copy), InventoryController (copy), u13 (copy)
    if not u15:FindFirstChild("Inspect") then
        return;
    end;

    if SpectateController.IsLocalPlayerDead() then
        local Inspect = u15:FindFirstChild("Inspect");

        if Inspect then
            Inspect.Visible = false;
        end;

        return;
    end;

    local CurrentEquipped = InventoryController.getCurrentEquipped();
    local v120 = CurrentEquipped and CurrentEquipped.Viewmodel and CurrentEquipped.Viewmodel.Animation;
    local v121;

    if v120 == nil or v120.hasInspectAnimation == nil then
        v121 = false;
    else
        v121 = v120:hasInspectAnimation();
    end;

    local v122 = v121 == true;
    local Inspect = u15:FindFirstChild("Inspect");

    if Inspect then
        if v122 then
            v122 = not u13.Inspect;
        end;

        Inspect.Visible = v122;
    end;
end;

local function GetRarityRGB(p123) -- Line: 647
    return math.floor(p123.Color.R * 255), math.floor(p123.Color.G * 255), math.floor(p123.Color.B * 255);
end;

local function BindPressFeedback(u124: userdata) -- Line: 655
    -- upvalues: TrackButtonTouchStart (copy), u11 (copy), TweenButtonToRestingScale (copy)
    u124.InputBegan:Connect(function(p125: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), u124 (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p125.UserInputType ~= Enum.UserInputType.Touch and p125.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p125.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(u124, p125);

            if u11[u124] == p125 then
                TweenButtonToRestingScale(u124, 0.9);
            end;
        end;
    end);
end;

local function BindTapButton(u126: userdata, u127: function) -- Line: 670
    -- upvalues: TrackButtonTouchStart (copy), u11 (copy), TweenButtonToRestingScale (copy)
    u126.InputBegan:Connect(function(p128: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), u126 (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p128.UserInputType ~= Enum.UserInputType.Touch and p128.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p128.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(u126, p128);

            if u11[u126] == p128 then
                TweenButtonToRestingScale(u126, 0.9);
            end;
        end;
    end);
    u126.InputEnded:Connect(function(p129: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), u126 (copy), u11 (ref), u127 (copy)
        if p129.UserInputType ~= Enum.UserInputType.Touch and p129.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(u126, 1);
        local v130 = u11[u126];
        local v131;

        if v130 == nil then
            v131 = false;
        else
            v131 = p129 == nil and true or p129 == v130;
        end;

        if not v131 then
            local v132 = u126;

            if u11[v132] == p129 then
                u11[v132] = nil;
            end;

            return;
        end;

        local v133 = u126;

        if u11[v133] == p129 then
            u11[v133] = nil;
        end;

        u127();
    end);
end;

function u1.HighlightButton(p134: string, p135: number) -- Line: 691
    -- upvalues: u15 (ref), u11 (copy), u12 (copy), TweenService (copy)
    local u136 = u15 and u15:FindFirstChild(p134);

    if not (u136 and (u136:IsA("TextButton") and not u11[u136])) then
        return;
    end;

    local v137 = u12[u136] or u136.Size;
    local math_round_ret = math.round(p135 / 1);
    local math_max_ret = math.max(1, math_round_ret);
    u136.Size = v137;
    local v138 = TweenService:Create(u136, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, math_max_ret - 1, true), {
        Size = UDim2.fromScale(v137.X.Scale * 1.2, v137.Y.Scale * 1.2)
    });
    v138.Completed:Once(function(p139) -- Line: 705
        -- upvalues: u136 (copy), u12 (ref)
        if p139 == Enum.PlaybackState.Completed then
            local v140 = u136;
            u136.Size = u12[v140] or v140.Size;
        end;
    end);
    v138:Play();
end;

function u1.setupButton(u141: userdata) -- Line: 713
    -- upvalues: Profiler (copy), u12 (copy), BUTTONS_WITH_EXPLICIT_HANDLERS (copy), TrackButtonTouchStart (copy), u11 (copy), TweenButtonToRestingScale (copy), BUTTONS_EXCLUDED_FROM_CLEARING (copy), BUTTONS_WITH_EXPLICIT_INPUT_ENDED (copy)
    Profiler.mark("UI.MobileButtons.SetupButton");
    u12[u141] = u141.Size;
    u141.InputBegan:Connect(function(p142: userdata) -- Line: 718
        -- upvalues: BUTTONS_WITH_EXPLICIT_HANDLERS (ref), u141 (copy), TrackButtonTouchStart (ref), u11 (ref), TweenButtonToRestingScale (ref)
        if p142.UserInputType ~= Enum.UserInputType.Touch and p142.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p142.UserInputState == Enum.UserInputState.Begin then
            if not BUTTONS_WITH_EXPLICIT_HANDLERS[u141.Name] then
                TrackButtonTouchStart(u141, p142);
            end;

            if u11[u141] == p142 then
                TweenButtonToRestingScale(u141, 0.9);
            end;
        end;
    end);

    if not BUTTONS_EXCLUDED_FROM_CLEARING[u141.Name] then
        u141.InputChanged:Connect(function(p143: userdata) -- Line: 736
            -- upvalues: u11 (ref), u141 (copy), TweenButtonToRestingScale (ref)
            if p143.UserInputType ~= Enum.UserInputType.Touch then
                return;
            end;

            if u11[u141] == p143 then
                local v144 = u141;
                local Position = p143.Position;
                local AbsolutePosition = v144.AbsolutePosition;
                local AbsoluteSize = v144.AbsoluteSize;
                local v145;

                if Position.X >= AbsolutePosition.X and (Position.X <= AbsolutePosition.X + AbsoluteSize.X and Position.Y >= AbsolutePosition.Y) then
                    v145 = Position.Y <= AbsolutePosition.Y + AbsoluteSize.Y;
                else
                    v145 = false;
                end;

                if not v145 then
                    local v146 = u141;

                    if u11[v146] == p143 then
                        u11[v146] = nil;
                    end;

                    TweenButtonToRestingScale(u141, 1);
                end;
            end;
        end);
    end;

    u141.InputEnded:Connect(function(p147: userdata) -- Line: 752
        -- upvalues: TweenButtonToRestingScale (ref), u141 (copy), BUTTONS_WITH_EXPLICIT_INPUT_ENDED (ref), u11 (ref)
        if p147.UserInputType ~= Enum.UserInputType.Touch and p147.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(u141, 1);

        if not BUTTONS_WITH_EXPLICIT_INPUT_ENDED[u141.Name] then
            local v148 = u141;

            if u11[v148] == p147 then
                u11[v148] = nil;
            end;
        end;
    end);
end;

function u1.Initialize(p149, p150) -- Line: 766
    -- upvalues: Profiler (copy), u15 (ref), u16 (ref), u7 (ref), u8 (ref), LocalPlayer (copy), u17 (ref), u12 (copy), u3 (copy), script_Loadout (copy), u13 (copy), TrackButtonTouchStart (copy), u11 (copy), script_TouchIntent (copy), CharacterController (copy), TweenButtonToRestingScale (copy), IsSurvivalMode (copy), Promise (copy), InventoryController (copy), CanDropCurrentEquipped (copy), Skins (copy), Rarities (copy), Router (copy), u4 (ref), MobileAutoShootController (copy), SpectateController (copy), GameState (copy), CameraInput (copy), u5 (ref), CaseSceneController (copy), BlackMarketSceneController (copy), InspectController (copy), SurvivalDownedController (copy), SurvivalDowned (copy), SurvivalPowerController (copy), CollectionService (copy), HoverBomb (copy), CenterScreenRaycast (copy), GetHoveredBreakableDoor (copy), Remotes (copy), BuyMenu (copy), u6 (ref), Leaderboard (copy), IsTutorialMode (copy), Chat (copy), Top (copy), u10 (ref), ChatModes (copy), RunService (copy), Constants (copy), ReplicatedStorage (copy), HintController (copy), TeamSelection (copy), DataController (copy), CharacterResolver (copy), GetPingRaycastResult (copy), GetWeaponDataFromInstance (copy), u9 (ref), u1 (copy), RunServiceController (copy), HandsBusyStateChanged (copy), GetDesiredFrameVisibility (copy), u64 (ref), UpdateButtonVisibilityForSpectate (copy), IsInBuyArea (copy), TutorialPurchaseLock (copy), UpdateInteractButton (copy), UpdateInspectButton (copy), UpdatePingButton (copy), HasAlternativeAction (copy), UpdateToggledIndicators (copy), UpdateHandsBusyButtons (copy), UserInputService (copy)
    Profiler.mark("UI.MobileButtons.Initialize");
    u15 = p150;
    u16 = p150.Parent;
    u7 = nil;
    u8 = false;
    local u151 = p150:FindFirstAncestorOfClass("ScreenGui");
    local v152 = LocalPlayer:FindFirstChildOfClass("PlayerGui");

    if u151 and v152 then
        local MobileControlsGui = v152:FindFirstChild("MobileControlsGui");

        if not (MobileControlsGui and MobileControlsGui:IsA("ScreenGui")) then
            MobileControlsGui = Instance.new("ScreenGui");
            MobileControlsGui.Name = "MobileControlsGui";
            MobileControlsGui.ResetOnSpawn = false;
            MobileControlsGui.IgnoreGuiInset = u151.IgnoreGuiInset;
            MobileControlsGui.ScreenInsets = u151.ScreenInsets;
            MobileControlsGui.SafeAreaCompatibility = u151.SafeAreaCompatibility;
            MobileControlsGui.ClipToDeviceSafeArea = u151.ClipToDeviceSafeArea;
            MobileControlsGui.ZIndexBehavior = u151.ZIndexBehavior;
            MobileControlsGui.DisplayOrder = 1000;
            MobileControlsGui.Parent = v152;
        end;

        u17 = MobileControlsGui;
        p150.Parent = MobileControlsGui;
        local u153 = u16;
        u153 = u153;
        local u154;

        if u153 then
            u154 = u153.Parent;
        else
            u154 = u153;
        end;

        local function syncHostVisibility() -- Line: 796
            -- upvalues: u151 (copy), u154 (copy), u153 (copy), MobileControlsGui (ref)
            local v155 = u151.Enabled and (u154 == nil or (not u154:IsA("GuiObject") or u154.Visible)) and (u153 == nil and true or (not u153:IsA("GuiObject") or u153.Visible));

            if MobileControlsGui.Enabled ~= v155 then
                MobileControlsGui.Enabled = v155;
            end;
        end;

        u151:GetPropertyChangedSignal("Enabled"):Connect(syncHostVisibility);

        if u154 and u154:IsA("GuiObject") then
            u154:GetPropertyChangedSignal("Visible"):Connect(syncHostVisibility);
        end;

        if u153 and u153:IsA("GuiObject") then
            u153:GetPropertyChangedSignal("Visible"):Connect(syncHostVisibility);
        end;

        local v156 = u151.Enabled and (u154 == nil or not u154:IsA("GuiObject") or u154.Visible) and (u153 == nil and true or (not u153:IsA("GuiObject") or u153.Visible));

        if MobileControlsGui.Enabled ~= v156 then
            MobileControlsGui.Enabled = v156;
        end;
    end;

    for _, child in ipairs(u15:GetChildren()) do
        if child:IsA("TextButton") then
            u12[child] = child.Size;
        end;

        local v157;

        if child then
            v157 = child:FindFirstChild("Toggled");
        else
            v157 = child;
        end;

        if v157 and (v157:IsA("GuiObject") and v157.Visible ~= false) then
            v157.Visible = false;
        end;
    end;

    if not u3 then
        u15.Visible = false;

        return;
    end;

    script_Loadout.Initialize(u15, function(p158: string, p159: boolean) -- Line: 825
        -- upvalues: LocalPlayer (ref), u15 (ref), u13 (ref)
        if p159 then
            p159 = LocalPlayer:GetAttribute("IsSpectating") ~= true;
        end;

        local v160 = u15:FindFirstChild(p158);

        if v160 then
            if p159 then
                p159 = not u13[p158];
            end;

            v160.Visible = p159;
        end;
    end);
    local v161 = u16 and u16.Parent;

    if v161 then
        v161 = v161:FindFirstChild("Top");
    end;

    local v162 = v161 and v161:FindFirstChild("Bomb Defusal");

    if v162 then
        v162.Size = UDim2.new(0.6, 0, 0.75, 0);
    end;

    u15.Jump.InputBegan:Connect(function(p163: userdata) -- Line: 843
        -- upvalues: TrackButtonTouchStart (ref), u15 (ref), u11 (ref), script_TouchIntent (ref), CharacterController (ref)
        if p163.UserInputType ~= Enum.UserInputType.Touch and p163.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p163.UserInputState ~= Enum.UserInputState.Begin then
            return;
        end;

        TrackButtonTouchStart(u15.Jump, p163);
        local v164 = u11[u15.Jump];
        local v165;

        if v164 == nil then
            v165 = false;
        else
            v165 = p163 == nil and true or p163 == v164;
        end;

        if v165 then
            script_TouchIntent.onTap(p163, CharacterController.jump);
        end;
    end);
    local Crouch = u15.Crouch;

    local function u166() -- Line: 857
        -- upvalues: CharacterController (ref)
        CharacterController.crouch(not CharacterController.GetCrouchState());
    end;

    Crouch.InputBegan:Connect(function(p167: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), Crouch (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p167.UserInputType ~= Enum.UserInputType.Touch and p167.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p167.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(Crouch, p167);

            if u11[Crouch] == p167 then
                TweenButtonToRestingScale(Crouch, 0.9);
            end;
        end;
    end);
    Crouch.InputEnded:Connect(function(p168: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), Crouch (copy), u11 (ref), u166 (copy)
        if p168.UserInputType ~= Enum.UserInputType.Touch and p168.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(Crouch, 1);
        local v169 = u11[Crouch];
        local v170;

        if v169 == nil then
            v170 = false;
        else
            v170 = p168 == nil and true or p168 == v169;
        end;

        if not v170 then
            local v171 = Crouch;

            if u11[v171] == p168 then
                u11[v171] = nil;
            end;

            return;
        end;

        local v172 = Crouch;

        if u11[v172] == p168 then
            u11[v172] = nil;
        end;

        u166();
    end);
    local ToggleWalk = u15.ToggleWalk;

    local function u173() -- Line: 862
        -- upvalues: LocalPlayer (ref), IsSurvivalMode (ref), CharacterController (ref)
        if LocalPlayer:GetAttribute("IsPlayerChatting") then
            return;
        end;

        if IsSurvivalMode() then
            CharacterController.sprint(not CharacterController.GetSprintState());

            return;
        end;

        CharacterController.walk(not CharacterController.GetWalkState());
    end;

    ToggleWalk.InputBegan:Connect(function(p174: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), ToggleWalk (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p174.UserInputType ~= Enum.UserInputType.Touch and p174.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p174.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(ToggleWalk, p174);

            if u11[ToggleWalk] == p174 then
                TweenButtonToRestingScale(ToggleWalk, 0.9);
            end;
        end;
    end);
    ToggleWalk.InputEnded:Connect(function(p175: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), ToggleWalk (copy), u11 (ref), u173 (copy)
        if p175.UserInputType ~= Enum.UserInputType.Touch and p175.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(ToggleWalk, 1);
        local v176 = u11[ToggleWalk];
        local v177;

        if v176 == nil then
            v177 = false;
        else
            v177 = p175 == nil and true or p175 == v176;
        end;

        if not v177 then
            local v178 = ToggleWalk;

            if u11[v178] == p175 then
                u11[v178] = nil;
            end;

            return;
        end;

        local v179 = ToggleWalk;

        if u11[v179] == p175 then
            u11[v179] = nil;
        end;

        u173();
    end);
    u15.Drop.InputEnded:Connect(function(p180: userdata) -- Line: 874
        -- upvalues: u15 (ref), u11 (ref), Promise (ref), InventoryController (ref), CanDropCurrentEquipped (ref), Skins (ref), Rarities (ref), Router (ref)
        if p180.UserInputType ~= Enum.UserInputType.Touch and p180.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        local v181 = u11[u15.Drop];
        local v182;

        if v181 == nil then
            v182 = false;
        else
            v182 = p180 == nil and true or p180 == v181;
        end;

        local Drop = u15.Drop;

        if u11[Drop] == p180 then
            u11[Drop] = nil;
        end;

        if not v182 then
            return;
        end;

        Promise.new(function(p183, p184) -- Line: 416
            -- upvalues: InventoryController (ref)
            local CurrentEquipped = InventoryController.getCurrentEquipped();

            if CurrentEquipped then
                p183(CurrentEquipped);

                return;
            end;

            p184("Failed to fetch current equipped");
        end):catch(warn):andThen(function(p185) -- Line: 884
            -- upvalues: CanDropCurrentEquipped (ref), Skins (ref), Rarities (ref), Router (ref)
            if p185 and CanDropCurrentEquipped(p185) then
                local SkinInformation = Skins.GetSkinInformation(p185.Name, p185.Skin);
                assert(SkinInformation, "Skin data not found for weapon: " .. p185.Name .. " and skin: " .. p185.Skin);
                local v186 = Rarities[SkinInformation.rarity];
                local math_floor_ret = math.floor(v186.Color.R * 255);
                local math_floor_ret2 = math.floor(v186.Color.G * 255);
                local math_floor_ret3 = math.floor(v186.Color.B * 255);

                if p185:drop() then
                    Router.broadcastRouter("CreateNotification", "Item Dropped", `You dropped your <font color = "rgb({math_floor_ret}, {math_floor_ret2}, {math_floor_ret3})"><b>{p185.Name} | {p185.Skin}</b></font>`, 2);
                end;
            end;
        end);
    end);
    local Reload = u15.Reload;

    local function u190() -- Line: 908
        -- upvalues: Promise (ref), InventoryController (ref)
        Promise.new(function(p187, p188) -- Line: 416
            -- upvalues: InventoryController (ref)
            local CurrentEquipped = InventoryController.getCurrentEquipped();

            if CurrentEquipped then
                p187(CurrentEquipped);

                return;
            end;

            p188("Failed to fetch current equipped");
        end):catch(warn):andThen(function(p189) -- Line: 909
            if p189 then
                p189:reload();
            end;
        end);
    end;

    Reload.InputBegan:Connect(function(p191: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), Reload (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p191.UserInputType ~= Enum.UserInputType.Touch and p191.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p191.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(Reload, p191);

            if u11[Reload] == p191 then
                TweenButtonToRestingScale(Reload, 0.9);
            end;
        end;
    end);
    Reload.InputEnded:Connect(function(p192: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), Reload (copy), u11 (ref), u190 (copy)
        if p192.UserInputType ~= Enum.UserInputType.Touch and p192.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(Reload, 1);
        local v193 = u11[Reload];
        local v194;

        if v193 == nil then
            v194 = false;
        else
            v194 = p192 == nil and true or p192 == v193;
        end;

        if not v194 then
            local v195 = Reload;

            if u11[v195] == p192 then
                u11[v195] = nil;
            end;

            return;
        end;

        local v196 = Reload;

        if u11[v196] == p192 then
            u11[v196] = nil;
        end;

        u190();
    end);
    u15.Shoot.Active = true;
    local u197 = false;

    local function ProcessEndShoot(p198: userdata, p199: boolean?) -- Line: 921
        -- upvalues: u4 (ref), u197 (ref), MobileAutoShootController (ref), TweenButtonToRestingScale (ref), u15 (ref), Promise (ref), InventoryController (ref)
        if p198 ~= u4 then
            return;
        end;

        if not p199 and p198.UserInputState ~= Enum.UserInputState.End then
            return;
        end;

        u4 = nil;

        if not u197 then
            return;
        end;

        u197 = false;
        MobileAutoShootController.SetManualFireHeld(false);
        TweenButtonToRestingScale(u15.Shoot, 1);
        Promise.new(function(p200, p201) -- Line: 416
            -- upvalues: InventoryController (ref)
            local CurrentEquipped = InventoryController.getCurrentEquipped();

            if CurrentEquipped then
                p200(CurrentEquipped);

                return;
            end;

            p201("Failed to fetch current equipped");
        end):catch(warn):andThen(function(p202) -- Line: 942
            if not p202 then
                return;
            end;

            if p202.Properties.Class ~= "Weapon" then
                if p202.Properties.Class == "Melee" then
                    p202.IsFireHeld = false;

                    return;
                end;

                if p202.Properties.Class == "C4" then
                    p202:cancel();

                    return;
                end;

                if p202.Properties.Slot == "Grenade" then
                    p202:Throw("Far");
                end;

                return;
            end;

            if p202.Properties.ShootingOptions ~= "Revolver" then
                p202.IsFireHeld = false;

                return;
            end;

            local v203 = p202.Properties.FireModes and p202.Properties.FireModes.Primary;

            if not v203 or v203.CancelOnRelease ~= false then
                p202:cancelRevolverCharge(false);

                return;
            end;

            p202.IsFireHeld = false;
            p202.FireInputBinding = nil;
        end);
    end;

    u15.Shoot.InputBegan:Connect(function(p204: userdata) -- Line: 976
        -- upvalues: u4 (ref), LocalPlayer (ref), SpectateController (ref), GameState (ref), Router (ref), u197 (ref), MobileAutoShootController (ref), TweenButtonToRestingScale (ref), u15 (ref), Promise (ref), InventoryController (ref)
        if p204.UserInputType ~= Enum.UserInputType.Touch and p204.UserInputType ~= Enum.UserInputType.MouseButton1 or u4 or p204.UserInputState ~= Enum.UserInputState.Begin then
            return;
        end;

        u4 = p204;

        if LocalPlayer:GetAttribute("IsPlayerChatting") or (SpectateController.IsLocalPlayerDead() or (not LocalPlayer.Character or GameState.GetState() == "Buy Period")) then
            return;
        end;

        Router.broadcastRouter("Cancel Defuse Bomb");
        u197 = true;
        MobileAutoShootController.SetManualFireHeld(true);
        TweenButtonToRestingScale(u15.Shoot, 0.9);
        Promise.new(function(p205, p206) -- Line: 416
            -- upvalues: InventoryController (ref)
            local CurrentEquipped = InventoryController.getCurrentEquipped();

            if CurrentEquipped then
                p205(CurrentEquipped);

                return;
            end;

            p206("Failed to fetch current equipped");
        end):catch(warn):andThen(function(p207) -- Line: 1001
            if not p207 then
                return;
            end;

            if p207.Properties.Class ~= "Weapon" then
                if p207.Properties.Class == "Melee" then
                    p207.IsFireHeld = true;
                    p207:shoot();

                    return;
                end;

                if p207.Properties.Class == "C4" then
                    p207:shoot();

                    return;
                end;

                if p207.Properties.Slot == "Grenade" then
                    p207:StartThrow();
                end;

                return;
            end;

            if p207.Properties.ShootingOptions == "Revolver" then
                p207:startRevolverCharge(nil);

                return;
            end;

            if p207.AlternativeShootingOption ~= "Burst" then
                p207.IsFireHeld = true;
                p207:shoot();

                return;
            end;

            if p207.IsBurstShooting then
                return;
            end;

            p207.IsFireHeld = true;
            p207:fireBurst();
        end);
    end);
    u15.Shoot.InputEnded:Connect(ProcessEndShoot);
    u15.Shoot.InputChanged:Connect(function(p208: userdata) -- Line: 1045
        -- upvalues: u4 (ref), CameraInput (ref)
        if p208 == u4 and p208.UserInputType == Enum.UserInputType.Touch then
            CameraInput.addTouchMove(Vector2.new(p208.Delta.X, p208.Delta.Y));
        end;
    end);
    u15.AlternativeAction.Active = true;

    local function ProcessEndAlternativeAction(p209: userdata, p210: boolean?) -- Line: 1054
        -- upvalues: u5 (ref), TweenButtonToRestingScale (ref), u15 (ref), Promise (ref), InventoryController (ref), GameState (ref)
        if p209 ~= u5 then
            return;
        end;

        if not p210 and p209.UserInputState ~= Enum.UserInputState.End then
            return;
        end;

        u5 = nil;
        TweenButtonToRestingScale(u15.AlternativeAction, 1);
        Promise.new(function(p211, p212) -- Line: 416
            -- upvalues: InventoryController (ref)
            local CurrentEquipped = InventoryController.getCurrentEquipped();

            if CurrentEquipped then
                p211(CurrentEquipped);

                return;
            end;

            p212("Failed to fetch current equipped");
        end):catch(warn):andThen(function(p213) -- Line: 1070
            -- upvalues: GameState (ref)
            if not p213 then
                return;
            end;

            local Properties = p213.Properties;

            if Properties.ShootingOptions == "Revolver" then
                p213:stopRevolverSecondaryFire();

                return;
            end;

            if Properties.Slot ~= "Grenade" or GameState.GetState() == "Buy Period" then
                return;
            end;

            if p213.ThrowStarted and not p213.ThrowFinished then
                p213:Throw("Near");
            end;
        end);
    end;

    u15.AlternativeAction.InputBegan:Connect(function(p214: userdata) -- Line: 1091
        -- upvalues: u5 (ref), TweenButtonToRestingScale (ref), u15 (ref), Promise (ref), InventoryController (ref), LocalPlayer (ref), SpectateController (ref), CaseSceneController (ref), BlackMarketSceneController (ref), InspectController (ref), GameState (ref)
        if p214.UserInputType ~= Enum.UserInputType.Touch and p214.UserInputType ~= Enum.UserInputType.MouseButton1 or u5 or p214.UserInputState ~= Enum.UserInputState.Begin then
            return;
        end;

        u5 = p214;
        TweenButtonToRestingScale(u15.AlternativeAction, 0.9);
        Promise.new(function(p215, p216) -- Line: 416
            -- upvalues: InventoryController (ref)
            local CurrentEquipped = InventoryController.getCurrentEquipped();

            if CurrentEquipped then
                p215(CurrentEquipped);

                return;
            end;

            p216("Failed to fetch current equipped");
        end):catch(warn):andThen(function(p217) -- Line: 1101
            -- upvalues: LocalPlayer (ref), SpectateController (ref), CaseSceneController (ref), BlackMarketSceneController (ref), InspectController (ref), GameState (ref)
            if not p217 then
                return;
            end;

            if LocalPlayer:GetAttribute("IsPlayerChatting") or (SpectateController.IsLocalPlayerDead() or (CaseSceneController.IsActive() or (BlackMarketSceneController.IsActive() or InspectController.IsActive()))) then
                return;
            end;

            local Properties = p217.Properties;

            if Properties.ShootingOptions == "Revolver" then
                p217:startRevolverSecondaryFire(nil);

                return;
            end;

            if Properties.Class == "Grenade" or Properties.Slot == "Grenade" then
                if GameState.GetState() ~= "Buy Period" then
                    p217:StartThrow();
                end;

                return;
            end;

            if Properties.HasScope then
                p217:scope(true);

                return;
            end;

            if Properties.HasSuppressor then
                if p217.IsSuppressed then
                    p217:removeSuppressor();

                    return;
                end;

                p217:addSuppressor();

                return;
            end;

            if Properties.ShootingOptions == "Burst" then
                p217:updateFireMode();

                return;
            end;

            if Properties.Type ~= "Equipment" then
                return;
            end;

            if GameState.GetState() ~= "Buy Period" then
                p217:shoot(true);
            end;
        end);
    end);
    u15.AlternativeAction.InputEnded:Connect(ProcessEndAlternativeAction);
    u15.AlternativeAction.InputChanged:Connect(function(p218: userdata) -- Line: 1152
        -- upvalues: u5 (ref), CameraInput (ref)
        if p218 == u5 and p218.UserInputType == Enum.UserInputType.Touch then
            CameraInput.addTouchMove(Vector2.new(p218.Delta.X, p218.Delta.Y));
        end;
    end);
    u15.Interact.Active = true;
    u7 = nil;
    u15.Interact.InputBegan:Connect(function(p219: userdata) -- Line: 1162
        -- upvalues: u7 (ref), TrackButtonTouchStart (ref), u15 (ref), SpectateController (ref), SurvivalDownedController (ref), SurvivalDowned (ref), LocalPlayer (ref), SurvivalPowerController (ref), CollectionService (ref), HoverBomb (ref), u8 (ref), Router (ref), CenterScreenRaycast (ref), GetHoveredBreakableDoor (ref), CharacterController (ref), Remotes (ref), Skins (ref), Rarities (ref)
        if p219.UserInputType ~= Enum.UserInputType.Touch and p219.UserInputType ~= Enum.UserInputType.MouseButton1 or u7 or p219.UserInputState ~= Enum.UserInputState.Begin then
            return;
        end;

        u7 = p219;
        TrackButtonTouchStart(u15.Interact, p219);

        if SpectateController.RequestBotTakeover() then
            return;
        end;

        if SurvivalDownedController.TryStartRevive() or SurvivalDowned.AreHandsBusy(LocalPlayer) then
            return;
        end;

        if SurvivalPowerController.TryUse() then
            return;
        end;

        local v220 = CollectionService:GetTagged("Bomb")[1];

        if v220 and (v220:GetAttribute("CanDefuse") and (not v220:GetAttribute("Defused") and HoverBomb.IsDefuseAllowed())) then
            u8 = true;
            Router.broadcastRouter("Start Defuse Bomb");

            return;
        end;

        local HoveredHostage = CenterScreenRaycast.GetHoveredHostage();

        if HoveredHostage then
            local Attribute = LocalPlayer:GetAttribute("Team");

            if not (LocalPlayer:GetAttribute("IsCarryingHostage") or (LocalPlayer:GetAttribute("IsRescuingHostage") or Attribute ~= "Counter-Terrorists")) then
                local Attribute2 = HoveredHostage:GetAttribute("RescuingPlayer");
                local Attribute3 = HoveredHostage:GetAttribute("CarryingPlayer");

                if not (Attribute2 and Attribute2 ~= LocalPlayer.Name or Attribute3) then
                    Router.broadcastRouter("Start Rescue Hostage");

                    return;
                end;
            end;
        end;

        local v221 = GetHoveredBreakableDoor();

        if #v221 > 0 then
            for _, v in v221 do
                local v222 = CharacterController.PredictDoorUse(v);
                local Send = Remotes.BreakableDoor.Use.Send;
                local v223 = {
                    Model = v
                };
                local v224;

                if v222 == nil then
                    v224 = nil;
                else
                    v224 = v222.ServerTick;
                end;

                v223.ServerTick = v224;
                local v225;

                if v222 == nil then
                    v225 = nil;
                else
                    v225 = v222.TargetAngle;
                end;

                v223.TargetAngle = v225;
                local v226;

                if v222 == nil then
                    v226 = nil;
                else
                    v226 = v222.RequestId;
                end;

                v223.RequestId = v226;
                Send(v223);
            end;

            return;
        end;

        local Tagged = CollectionService:GetTagged("IsHoveringInteractable");

        if #Tagged == 0 then
            return;
        end;

        local v227 = Tagged[1];
        local Attribute = v227:GetAttribute("Weapon");
        local Attribute2 = v227:GetAttribute("Skin");

        if Attribute == "C4" and LocalPlayer:GetAttribute("Team") ~= "Terrorists" then
            return;
        end;

        if v227:GetAttribute("CanPickup") then
            local SkinInformation = Skins.GetSkinInformation(Attribute, Attribute2);

            if SkinInformation then
                local v228 = Rarities[SkinInformation.rarity];
                local math_floor_ret = math.floor(v228.Color.R * 255);
                local math_floor_ret2 = math.floor(v228.Color.G * 255);
                local math_floor_ret3 = math.floor(v228.Color.B * 255);
                Router.broadcastRouter("CreateNotification", "Item Picked Up", `You picked up a <font color = "rgb({math_floor_ret}, {math_floor_ret2}, {math_floor_ret3})"><b>{Attribute:find("Zeus") and "Taser" or Attribute} | {Attribute2}</b></font>`, 2);
            end;

            Remotes.Inventory.PickupWeapon.Send({
                AllowAutoEquip = true,
                Identity = v227.Name
            });
        end;
    end);

    local function ProcessEndInteract(p229: userdata) -- Line: 1264
        -- upvalues: u7 (ref), u8 (ref), LocalPlayer (ref), u15 (ref), u11 (ref), SurvivalDownedController (ref), CollectionService (ref), Router (ref)
        if p229 ~= u7 then
            return;
        end;

        local v230 = u8 or LocalPlayer:GetAttribute("IsDefusingBomb") == true;
        u7 = nil;
        u8 = false;
        local Interact = u15.Interact;

        if u11[Interact] == p229 then
            u11[Interact] = nil;
        end;

        SurvivalDownedController.StopRevive();

        if CollectionService:GetTagged("Bomb")[1] and v230 then
            Router.broadcastRouter("Cancel Defuse Bomb");

            return;
        end;

        if LocalPlayer:GetAttribute("IsRescuingHostage") then
            Router.broadcastRouter("Cancel Rescue Hostage");
        end;
    end;

    u15.Interact.InputEnded:Connect(ProcessEndInteract);
    u15.Interact.InputChanged:Connect(function(p231: userdata) -- Line: 1289
        -- upvalues: u7 (ref), CameraInput (ref)
        if p231 == u7 and p231.UserInputType == Enum.UserInputType.Touch then
            CameraInput.addTouchMove(Vector2.new(p231.Delta.X, p231.Delta.Y));
        end;
    end);
    local Shop = u15.Shop;
    local toggleFrame = BuyMenu.toggleFrame;
    Shop.InputBegan:Connect(function(p232: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), Shop (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p232.UserInputType ~= Enum.UserInputType.Touch and p232.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p232.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(Shop, p232);

            if u11[Shop] == p232 then
                TweenButtonToRestingScale(Shop, 0.9);
            end;
        end;
    end);
    Shop.InputEnded:Connect(function(p233: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), Shop (copy), u11 (ref), toggleFrame (copy)
        if p233.UserInputType ~= Enum.UserInputType.Touch and p233.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(Shop, 1);
        local v234 = u11[Shop];
        local v235;

        if v234 == nil then
            v235 = false;
        else
            v235 = p233 == nil and true or p233 == v234;
        end;

        if not v235 then
            local v236 = Shop;

            if u11[v236] == p233 then
                u11[v236] = nil;
            end;

            return;
        end;

        local v237 = Shop;

        if u11[v237] == p233 then
            u11[v237] = nil;
        end;

        toggleFrame();
    end);

    local function ProcessEndScoreboard(p238: userdata, p239: boolean?) -- Line: 1299
        -- upvalues: u6 (ref), TweenButtonToRestingScale (ref), u15 (ref), u11 (ref)
        if p238 ~= u6 then
            return;
        end;

        if not p239 and p238.UserInputState ~= Enum.UserInputState.End then
            return;
        end;

        u6 = nil;
        TweenButtonToRestingScale(u15.ToggleScoreboard, 1);
        local ToggleScoreboard = u15.ToggleScoreboard;

        if u11[ToggleScoreboard] == p238 then
            u11[ToggleScoreboard] = nil;
        end;
    end;

    u15.ToggleScoreboard.InputBegan:Connect(function(p240: userdata) -- Line: 1312
        -- upvalues: u6 (ref), LocalPlayer (ref), TrackButtonTouchStart (ref), u15 (ref), TweenButtonToRestingScale (ref)
        if p240.UserInputType ~= Enum.UserInputType.Touch and p240.UserInputType ~= Enum.UserInputType.MouseButton1 or (u6 or LocalPlayer:GetAttribute("IsPlayerChatting")) or p240.UserInputState ~= Enum.UserInputState.Begin then
            return;
        end;

        u6 = p240;
        TrackButtonTouchStart(u15.ToggleScoreboard, p240);
        TweenButtonToRestingScale(u15.ToggleScoreboard, 0.9);
    end);
    u15.ToggleScoreboard.InputEnded:Connect(function(p241: userdata) -- Line: 1327
        -- upvalues: u6 (ref), u15 (ref), u11 (ref), TweenButtonToRestingScale (ref), Leaderboard (ref)
        if p241 ~= u6 then
            return;
        end;

        local v242 = u11[u15.ToggleScoreboard];
        local v243;

        if v242 == nil then
            v243 = false;
        else
            v243 = p241 == nil and true or p241 == v242;
        end;

        if p241 == u6 then
            u6 = nil;
            TweenButtonToRestingScale(u15.ToggleScoreboard, 1);
            local ToggleScoreboard = u15.ToggleScoreboard;

            if u11[ToggleScoreboard] == p241 then
                u11[ToggleScoreboard] = nil;
            end;
        end;

        if not v243 then
            return;
        end;

        if Leaderboard.IsOpen() then
            Leaderboard.closeFrame();

            return;
        end;

        Leaderboard.openFrame();
    end);
    local Menu = u15.Menu;

    local function u244() -- Line: 1345
        -- upvalues: IsTutorialMode (ref), Chat (ref), Top (ref)
        if IsTutorialMode() then
            return;
        end;

        Chat.CloseChat();
        Top.ToggleMenu();
    end;

    Menu.InputBegan:Connect(function(p245: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), Menu (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p245.UserInputType ~= Enum.UserInputType.Touch and p245.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p245.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(Menu, p245);

            if u11[Menu] == p245 then
                TweenButtonToRestingScale(Menu, 0.9);
            end;
        end;
    end);
    Menu.InputEnded:Connect(function(p246: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), Menu (copy), u11 (ref), u244 (copy)
        if p246.UserInputType ~= Enum.UserInputType.Touch and p246.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(Menu, 1);
        local v247 = u11[Menu];
        local v248;

        if v247 == nil then
            v248 = false;
        else
            v248 = p246 == nil and true or p246 == v247;
        end;

        if not v248 then
            local v249 = Menu;

            if u11[v249] == p246 then
                u11[v249] = nil;
            end;

            return;
        end;

        local v250 = Menu;

        if u11[v250] == p246 then
            u11[v250] = nil;
        end;

        u244();
    end);
    local Chat2 = u15.Chat;

    local function u251() -- Line: 1354
        -- upvalues: u10 (ref), Chat (ref), ChatModes (ref)
        if not u10 then
            return;
        end;

        Chat.ToggleChat(ChatModes.Modes.All);
    end;

    Chat2.InputBegan:Connect(function(p252: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), Chat2 (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p252.UserInputType ~= Enum.UserInputType.Touch and p252.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p252.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(Chat2, p252);

            if u11[Chat2] == p252 then
                TweenButtonToRestingScale(Chat2, 0.9);
            end;
        end;
    end);
    Chat2.InputEnded:Connect(function(p253: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), Chat2 (copy), u11 (ref), u251 (copy)
        if p253.UserInputType ~= Enum.UserInputType.Touch and p253.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(Chat2, 1);
        local v254 = u11[Chat2];
        local v255;

        if v254 == nil then
            v255 = false;
        else
            v255 = p253 == nil and true or p253 == v254;
        end;

        if not v255 then
            local v256 = Chat2;

            if u11[v256] == p253 then
                u11[v256] = nil;
            end;

            return;
        end;

        local v257 = Chat2;

        if u11[v257] == p253 then
            u11[v257] = nil;
        end;

        u251();
    end);
    local VIP = u15:FindFirstChild("VIP");

    if VIP and VIP:IsA("TextButton") then
        local function u259() -- Line: 1365
            -- upvalues: RunService (ref), Constants (ref), LocalPlayer (ref), ReplicatedStorage (ref)
            local v258;

            if RunService:IsStudio() then
                v258 = true;
            else
                v258 = (workspace:GetAttribute("IsVIPServer") == true or Constants.VIP_MENU_OPEN_TO_ALL) and LocalPlayer:GetAttribute("CanUseVIPMenu") == true;
            end;

            if not v258 or LocalPlayer:GetAttribute("IsPlayerChatting") then
                return;
            end;

            require(ReplicatedStorage.Interface.Screens.Gameplay.Middle.VIPMenu).toggleFrame();
        end;

        VIP.InputBegan:Connect(function(p260: userdata) -- Line: 656
            -- upvalues: TrackButtonTouchStart (ref), VIP (copy), u11 (ref), TweenButtonToRestingScale (ref)
            if p260.UserInputType ~= Enum.UserInputType.Touch and p260.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return;
            end;

            if p260.UserInputState == Enum.UserInputState.Begin then
                TrackButtonTouchStart(VIP, p260);

                if u11[VIP] == p260 then
                    TweenButtonToRestingScale(VIP, 0.9);
                end;
            end;
        end);
        VIP.InputEnded:Connect(function(p261: userdata) -- Line: 672
            -- upvalues: TweenButtonToRestingScale (ref), VIP (copy), u11 (ref), u259 (copy)
            if p261.UserInputType ~= Enum.UserInputType.Touch and p261.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return;
            end;

            TweenButtonToRestingScale(VIP, 1);
            local v262 = u11[VIP];
            local v263;

            if v262 == nil then
                v263 = false;
            else
                v263 = p261 == nil and true or p261 == v262;
            end;

            if not v263 then
                local v264 = VIP;

                if u11[v264] == p261 then
                    u11[v264] = nil;
                end;

                return;
            end;

            local v265 = VIP;

            if u11[v265] == p261 then
                u11[v265] = nil;
            end;

            u259();
        end);
    end;

    local Inspect = u15.Inspect;

    local function u266() -- Line: 1375
        -- upvalues: LocalPlayer (ref), CaseSceneController (ref), BlackMarketSceneController (ref), InspectController (ref), InventoryController (ref), HintController (ref)
        if LocalPlayer:GetAttribute("IsPlayerChatting") or (CaseSceneController.IsActive() or (BlackMarketSceneController.IsActive() or InspectController.IsActive())) then
            return;
        end;

        local CurrentEquipped = InventoryController.getCurrentEquipped();

        if CurrentEquipped then
            CurrentEquipped:inspect();
            HintController:clearHint("Inspect");
        end;
    end;

    Inspect.InputBegan:Connect(function(p267: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), Inspect (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p267.UserInputType ~= Enum.UserInputType.Touch and p267.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p267.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(Inspect, p267);

            if u11[Inspect] == p267 then
                TweenButtonToRestingScale(Inspect, 0.9);
            end;
        end;
    end);
    Inspect.InputEnded:Connect(function(p268: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), Inspect (copy), u11 (ref), u266 (copy)
        if p268.UserInputType ~= Enum.UserInputType.Touch and p268.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(Inspect, 1);
        local v269 = u11[Inspect];
        local v270;

        if v269 == nil then
            v270 = false;
        else
            v270 = p268 == nil and true or p268 == v269;
        end;

        if not v270 then
            local v271 = Inspect;

            if u11[v271] == p268 then
                u11[v271] = nil;
            end;

            return;
        end;

        local v272 = Inspect;

        if u11[v272] == p268 then
            u11[v272] = nil;
        end;

        u266();
    end);
    local SwapTeam = u15.SwapTeam;

    local function u273() -- Line: 1391
        -- upvalues: LocalPlayer (ref), TeamSelection (ref)
        if LocalPlayer:GetAttribute("IsSpectating") then
            TeamSelection.openFrame();

            return;
        end;

        if LocalPlayer.Character then
            TeamSelection.ToggleTeamSelection();
        end;
    end;

    SwapTeam.InputBegan:Connect(function(p274: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), SwapTeam (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p274.UserInputType ~= Enum.UserInputType.Touch and p274.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p274.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(SwapTeam, p274);

            if u11[SwapTeam] == p274 then
                TweenButtonToRestingScale(SwapTeam, 0.9);
            end;
        end;
    end);
    SwapTeam.InputEnded:Connect(function(p275: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), SwapTeam (copy), u11 (ref), u273 (copy)
        if p275.UserInputType ~= Enum.UserInputType.Touch and p275.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(SwapTeam, 1);
        local v276 = u11[SwapTeam];
        local v277;

        if v276 == nil then
            v277 = false;
        else
            v277 = p275 == nil and true or p275 == v276;
        end;

        if not v277 then
            local v278 = SwapTeam;

            if u11[v278] == p275 then
                u11[v278] = nil;
            end;

            return;
        end;

        local v279 = SwapTeam;

        if u11[v279] == p275 then
            u11[v279] = nil;
        end;

        u273();
    end);
    local Ping = u15.Ping;

    local function u284() -- Line: 1400
        -- upvalues: DataController (ref), LocalPlayer (ref), CharacterResolver (ref), GetPingRaycastResult (ref), GetWeaponDataFromInstance (ref), Remotes (ref), u9 (ref)
        if workspace:GetAttribute("Gamemode") == "Deathmatch" or (DataController.Get(LocalPlayer, "Settings.Game.HUD.Player Pings") == "Disabled" or not CharacterResolver.isAliveCharacter(LocalPlayer.Character)) then
            return;
        end;

        local v280 = GetPingRaycastResult(LocalPlayer.Character);

        if not v280 then
            return;
        end;

        local v281, v282, v283 = GetWeaponDataFromInstance(v280.Instance);

        if v281 and (v282 and v283) then
            Remotes.Ping.CreatePlayerPositionPing.Send({
                IsDanger = false,
                Position = v280.Position,
                WeaponIdentity = v283,
                WeaponName = v281,
                WeaponSkin = v282
            });
        else
            Remotes.Ping.CreatePlayerPositionPing.Send({
                IsDanger = tick() - u9 < 0.5,
                Position = v280.Position
            });
        end;

        u9 = tick();
    end;

    Ping.InputBegan:Connect(function(p285: userdata) -- Line: 656
        -- upvalues: TrackButtonTouchStart (ref), Ping (copy), u11 (ref), TweenButtonToRestingScale (ref)
        if p285.UserInputType ~= Enum.UserInputType.Touch and p285.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        if p285.UserInputState == Enum.UserInputState.Begin then
            TrackButtonTouchStart(Ping, p285);

            if u11[Ping] == p285 then
                TweenButtonToRestingScale(Ping, 0.9);
            end;
        end;
    end);
    Ping.InputEnded:Connect(function(p286: userdata) -- Line: 672
        -- upvalues: TweenButtonToRestingScale (ref), Ping (copy), u11 (ref), u284 (copy)
        if p286.UserInputType ~= Enum.UserInputType.Touch and p286.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return;
        end;

        TweenButtonToRestingScale(Ping, 1);
        local v287 = u11[Ping];
        local v288;

        if v287 == nil then
            v288 = false;
        else
            v288 = p286 == nil and true or p286 == v287;
        end;

        if not v288 then
            local v289 = Ping;

            if u11[v289] == p286 then
                u11[v289] = nil;
            end;

            return;
        end;

        local v290 = Ping;

        if u11[v290] == p286 then
            u11[v290] = nil;
        end;

        u284();
    end);

    for _, child in ipairs(u15:GetChildren()) do
        if child:IsA("TextButton") and (child.Name ~= "Shoot" and child.Name ~= "AlternativeAction") then
            u1.setupButton(child);
        end;
    end;

    RunServiceController.BindToHeartbeat("UI.MobileButtons.UpdateVisibility", function() -- Line: 1439
        -- upvalues: Profiler (ref), HandsBusyStateChanged (ref), u15 (ref), GetDesiredFrameVisibility (ref), LocalPlayer (ref), u64 (ref), UpdateButtonVisibilityForSpectate (ref), IsInBuyArea (ref), TutorialPurchaseLock (ref), u13 (ref), IsTutorialMode (ref), RunService (ref), Constants (ref), UpdateInteractButton (ref), UpdateInspectButton (ref), SpectateController (ref), InventoryController (ref), CanDropCurrentEquipped (ref), UpdatePingButton (ref), HasAlternativeAction (ref), UpdateToggledIndicators (ref), UpdateHandsBusyButtons (ref)
        Profiler.mark("UI.MobileButtons.Heartbeat");
        local v291 = HandsBusyStateChanged();

        if u15 then
            local v292 = GetDesiredFrameVisibility(nil);
            local Visible = u15.Visible;
            u15.Visible = v292;
            local v293 = LocalPlayer:GetAttribute("IsSpectating") == true;

            if v292 and (v291 ~= false or (not Visible or u64 ~= v293)) then
                UpdateButtonVisibilityForSpectate(v293);
            end;

            u64 = v293;
        end;

        if not u15.Visible then
            return;
        end;

        local v294 = LocalPlayer:GetAttribute("IsSpectating") ~= true;

        if v294 then
            if LocalPlayer:GetAttribute("BuyMenu") == true then
                v294 = IsInBuyArea(LocalPlayer) and not TutorialPurchaseLock.isBuyMenuLocked(LocalPlayer);
            else
                v294 = false;
            end;
        end;

        local Shop2 = u15:FindFirstChild("Shop");

        if Shop2 then
            if v294 then
                v294 = not u13.Shop;
            end;

            Shop2.Visible = v294;
        end;

        local v295 = IsTutorialMode() and u15:FindFirstChild("Menu");

        if v295 then
            v295.Visible = false;
        end;

        local v296;

        if RunService:IsStudio() then
            v296 = true;
        else
            v296 = (workspace:GetAttribute("IsVIPServer") == true or Constants.VIP_MENU_OPEN_TO_ALL) and LocalPlayer:GetAttribute("CanUseVIPMenu") == true;
        end;

        if v296 then
            v296 = not IsTutorialMode();
        end;

        local VIP2 = u15:FindFirstChild("VIP");

        if VIP2 then
            if v296 then
                v296 = not u13.VIP;
            end;

            VIP2.Visible = v296;
        end;

        UpdateInteractButton();
        UpdateInspectButton();

        if SpectateController.IsLocalPlayerDead() then
            local Reload2 = u15:FindFirstChild("Reload");

            if Reload2 then
                Reload2.Visible = false;
            end;
        else
            local CurrentEquipped = InventoryController.getCurrentEquipped();
            local v297;

            if CurrentEquipped == nil then
                v297 = false;
            else
                v297 = CurrentEquipped.Properties.Class == "Weapon";
            end;

            local Reload2 = u15:FindFirstChild("Reload");

            if Reload2 then
                if v297 then
                    v297 = not u13.Reload;
                end;

                Reload2.Visible = v297;
            end;
        end;

        local v298 = CanDropCurrentEquipped(InventoryController.getCurrentEquipped());
        local Drop = u15:FindFirstChild("Drop");

        if Drop then
            if v298 then
                v298 = not u13.Drop;
            end;

            Drop.Visible = v298;
        end;

        UpdatePingButton();

        if SpectateController.IsLocalPlayerDead() then
            local AlternativeAction = u15:FindFirstChild("AlternativeAction");

            if AlternativeAction then
                AlternativeAction.Visible = false;
            end;
        else
            local v299 = HasAlternativeAction(InventoryController.getCurrentEquipped());
            local AlternativeAction = u15:FindFirstChild("AlternativeAction");

            if AlternativeAction then
                if v299 then
                    v299 = not u13.AlternativeAction;
                end;

                AlternativeAction.Visible = v299;
            end;
        end;

        UpdateToggledIndicators();
        UpdateHandsBusyButtons();
    end);
    UserInputService.InputChanged:Connect(function(p300: userdata) -- Line: 1468
        -- upvalues: u4 (ref), u5 (ref), u7 (ref), CameraInput (ref)
        if p300 == u4 or (p300 == u5 or p300 == u7) then
            CameraInput.addTouchMove(Vector2.new(p300.Delta.X, p300.Delta.Y));
        end;
    end);
    UserInputService.InputEnded:Connect(function(p301: userdata) -- Line: 1475
        -- upvalues: u4 (ref), u197 (ref), MobileAutoShootController (ref), TweenButtonToRestingScale (ref), u15 (ref), Promise (ref), InventoryController (ref), u5 (ref), GameState (ref), u6 (ref), u11 (ref), ProcessEndInteract (copy)
        if p301.UserInputType == Enum.UserInputType.Touch and true or p301.UserInputType == Enum.UserInputType.MouseButton1 then
            if p301 == u4 then
                u4 = nil;

                if u197 then
                    u197 = false;
                    MobileAutoShootController.SetManualFireHeld(false);
                    TweenButtonToRestingScale(u15.Shoot, 1);
                    Promise.new(function(p302, p303) -- Line: 416
                        -- upvalues: InventoryController (ref)
                        local CurrentEquipped = InventoryController.getCurrentEquipped();

                        if CurrentEquipped then
                            p302(CurrentEquipped);

                            return;
                        end;

                        p303("Failed to fetch current equipped");
                    end):catch(warn):andThen(function(p304) -- Line: 942
                        if not p304 then
                            return;
                        end;

                        if p304.Properties.Class ~= "Weapon" then
                            if p304.Properties.Class == "Melee" then
                                p304.IsFireHeld = false;

                                return;
                            end;

                            if p304.Properties.Class == "C4" then
                                p304:cancel();

                                return;
                            end;

                            if p304.Properties.Slot == "Grenade" then
                                p304:Throw("Far");
                            end;

                            return;
                        end;

                        if p304.Properties.ShootingOptions ~= "Revolver" then
                            p304.IsFireHeld = false;

                            return;
                        end;

                        local v305 = p304.Properties.FireModes and p304.Properties.FireModes.Primary;

                        if not v305 or v305.CancelOnRelease ~= false then
                            p304:cancelRevolverCharge(false);

                            return;
                        end;

                        p304.IsFireHeld = false;
                        p304.FireInputBinding = nil;
                    end);
                end;
            end;

            if p301 == u5 then
                u5 = nil;
                TweenButtonToRestingScale(u15.AlternativeAction, 1);
                Promise.new(function(p306, p307) -- Line: 416
                    -- upvalues: InventoryController (ref)
                    local CurrentEquipped = InventoryController.getCurrentEquipped();

                    if CurrentEquipped then
                        p306(CurrentEquipped);

                        return;
                    end;

                    p307("Failed to fetch current equipped");
                end):catch(warn):andThen(function(p308) -- Line: 1070
                    -- upvalues: GameState (ref)
                    if not p308 then
                        return;
                    end;

                    local Properties = p308.Properties;

                    if Properties.ShootingOptions == "Revolver" then
                        p308:stopRevolverSecondaryFire();

                        return;
                    end;

                    if Properties.Slot ~= "Grenade" or GameState.GetState() == "Buy Period" then
                        return;
                    end;

                    if p308.ThrowStarted and not p308.ThrowFinished then
                        p308:Throw("Near");
                    end;
                end);
            end;

            if p301 == u6 then
                u6 = nil;
                TweenButtonToRestingScale(u15.ToggleScoreboard, 1);
                local ToggleScoreboard = u15.ToggleScoreboard;

                if u11[ToggleScoreboard] == p301 then
                    u11[ToggleScoreboard] = nil;
                end;
            end;

            ProcessEndInteract(p301);

            for i, v in pairs(u11) do
                if v == p301 then
                    u11[i] = nil;
                end;
            end;
        end;
    end);
end;

function u1.Start() -- Line: 1494
    -- upvalues: Profiler (copy), u15 (ref), u3 (copy), u10 (ref), CanPlayerUseChatService (copy), LocalPlayer (copy), GetDesiredFrameVisibility (copy), UpdateButtonVisibilityForSpectate (copy), u64 (ref), script_Loadout (copy), u5 (ref), u6 (ref), Leaderboard (copy), RefreshButtonVisibility (copy), u14 (copy), u16 (ref), DataController (copy), Mobile (copy), u13 (copy), ApplyMobileButtonLayout (copy), u12 (copy)
    debug.setmemorycategory("UI.MobileButtons.Start");
    Profiler.mark("UI.MobileButtons.Start");
    u15.Visible = false;

    if u3 then
        task.spawn(function() -- Line: 1502
            -- upvalues: u10 (ref), CanPlayerUseChatService (ref), LocalPlayer (ref), u15 (ref), GetDesiredFrameVisibility (ref), UpdateButtonVisibilityForSpectate (ref), u64 (ref)
            u10 = CanPlayerUseChatService(LocalPlayer);

            if not u15 then
                return;
            end;

            local v309 = GetDesiredFrameVisibility(nil);
            local _ = u15.Visible;
            u15.Visible = v309;
            local v310 = LocalPlayer:GetAttribute("IsSpectating") == true;

            if v309 then
                UpdateButtonVisibilityForSpectate(v310);
            end;

            u64 = v310;
        end);
        script_Loadout.Start();

        if u15 then
            local v311 = GetDesiredFrameVisibility(nil);
            local _ = u15.Visible;
            u15.Visible = v311;
            local v312 = LocalPlayer:GetAttribute("IsSpectating") == true;

            if v311 then
                UpdateButtonVisibilityForSpectate(v312);
            end;

            u64 = v312;
        end;
    end;

    LocalPlayer.CharacterAdded:Connect(function() -- Line: 1515
        -- upvalues: u15 (ref), GetDesiredFrameVisibility (ref), LocalPlayer (ref), UpdateButtonVisibilityForSpectate (ref), u64 (ref)
        if not u15 then
            return;
        end;

        local v313 = GetDesiredFrameVisibility(nil);
        local _ = u15.Visible;
        u15.Visible = v313;
        local v314 = LocalPlayer:GetAttribute("IsSpectating") == true;

        if v313 then
            UpdateButtonVisibilityForSpectate(v314);
        end;

        u64 = v314;
    end);
    LocalPlayer.CharacterRemoving:Connect(function(p315: userdata) -- Line: 1520
        -- upvalues: u5 (ref), u6 (ref), Leaderboard (ref), u15 (ref), GetDesiredFrameVisibility (ref), LocalPlayer (ref), UpdateButtonVisibilityForSpectate (ref), u64 (ref)
        u5 = nil;
        u6 = nil;
        Leaderboard.closeFrame();

        if not u15 then
            return;
        end;

        local v316 = GetDesiredFrameVisibility(p315);
        local _ = u15.Visible;
        u15.Visible = v316;
        local v317 = LocalPlayer:GetAttribute("IsSpectating") == true;

        if v316 then
            UpdateButtonVisibilityForSpectate(v317);
        end;

        u64 = v317;
    end);
    LocalPlayer:GetAttributeChangedSignal("IsSpectating"):Connect(RefreshButtonVisibility);
    LocalPlayer:GetAttributeChangedSignal("Team"):Connect(RefreshButtonVisibility);
    local u318 = { "TeamSelection", table.unpack(u14) };
    local v319 = u16;

    if v319 then
        local function watchSiblingFrame(p320: userdata) -- Line: 1537
            -- upvalues: u318 (copy), RefreshButtonVisibility (ref), u15 (ref), GetDesiredFrameVisibility (ref), LocalPlayer (ref), UpdateButtonVisibilityForSpectate (ref), u64 (ref)
            if p320:IsA("GuiObject") and table.find(u318, p320.Name) then
                p320:GetPropertyChangedSignal("Visible"):Connect(RefreshButtonVisibility);

                if not u15 then
                    return;
                end;

                local v321 = GetDesiredFrameVisibility(nil);
                local _ = u15.Visible;
                u15.Visible = v321;
                local v322 = LocalPlayer:GetAttribute("IsSpectating") == true;

                if v321 then
                    UpdateButtonVisibilityForSpectate(v322);
                end;

                u64 = v322;
            end;
        end;

        for _, child in v319:GetChildren() do
            if child:IsA("GuiObject") and table.find(u318, child.Name) then
                child:GetPropertyChangedSignal("Visible"):Connect(RefreshButtonVisibility);

                if u15 then
                    local v323 = GetDesiredFrameVisibility(nil);
                    local _ = u15.Visible;
                    u15.Visible = v323;
                    local v324 = LocalPlayer:GetAttribute("IsSpectating") == true;

                    if v323 then
                        UpdateButtonVisibilityForSpectate(v324);
                    end;

                    u64 = v324;
                end;
            end;
        end;

        v319.ChildAdded:Connect(watchSiblingFrame);
    end;

    DataController.CreateListener(LocalPlayer, "MobileButtons", function(p325) -- Line: 1551
        -- upvalues: Mobile (ref), u13 (ref), u15 (ref), ApplyMobileButtonLayout (ref), u12 (ref), GetDesiredFrameVisibility (ref), LocalPlayer (ref), UpdateButtonVisibilityForSpectate (ref), u64 (ref)
        if typeof(p325) ~= "table" then
            return;
        end;

        local v326 = Mobile.SanitizeLayout(p325);
        table.clear(u13);

        for i, v in pairs(v326) do
            local v327 = u15:FindFirstChild(i);

            if v327 and v327:IsA("GuiObject") then
                ApplyMobileButtonLayout(v327, v);
                u12[v327] = v327.Size;

                if not v.Enabled then
                    u13[i] = true;
                end;
            end;
        end;

        if not u15 then
            return;
        end;

        local v328 = GetDesiredFrameVisibility(nil);
        local _ = u15.Visible;
        u15.Visible = v328;
        local v329 = LocalPlayer:GetAttribute("IsSpectating") == true;

        if v328 then
            UpdateButtonVisibilityForSpectate(v329);
        end;

        u64 = v329;
    end);
end;

return u1;