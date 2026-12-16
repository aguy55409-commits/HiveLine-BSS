-- ReplicatedStorage.Controllers.InventoryController
-- Decompiled with Potassium's decompiler.

local u1 = {};
local ReplicatedStorage = game:GetService("ReplicatedStorage");
local HttpService = game:GetService("HttpService");
local Players = game:GetService("Players");
require(ReplicatedStorage.Database.Custom.Types);
local CameraController = require(ReplicatedStorage.Controllers.CameraController);
local DataController = require(ReplicatedStorage.Controllers.DataController);
local Collections = require(ReplicatedStorage.Database.Components.Libraries.Collections);
local Skins = require(ReplicatedStorage.Database.Components.Libraries.Skins);
local MarketPlacePrices = require(ReplicatedStorage.Database.Components.MarketPlacePrices);
local Stock = require(ReplicatedStorage.Database.Components.Libraries.Stock);
local CharacterResolver = require(ReplicatedStorage.Components.Common.CharacterResolver);
local SurvivalDowned = require(ReplicatedStorage.Components.Common.SurvivalDowned);
local CharacterGeneration = require(ReplicatedStorage.Components.Common.CharacterGeneration);
local PlayerHitPrediction = require(ReplicatedStorage.Components.Common.PlayerHitPrediction);
local TutorialPurchaseLock = require(ReplicatedStorage.Components.Common.TutorialPurchaseLock);
local IsTutorialMode = require(ReplicatedStorage.Components.Common.IsTutorialMode);
local Remotes = require(ReplicatedStorage.Database.Security.Remotes);
local Router = require(ReplicatedStorage.Database.Security.Router);
local Signal = require(ReplicatedStorage.Packages.Signal);
local FilterTradableSkins = require(ReplicatedStorage.Shared.FilterTradableSkins);
local FuzzySearch = require(ReplicatedStorage.Shared.FuzzySearch);
local GetSkinDisplayName = require(ReplicatedStorage.Components.Common.GetSkinDisplayName);
local GetWeaponProperties = require(ReplicatedStorage.Components.Common.GetWeaponProperties);
local NameTagRules = require(ReplicatedStorage.Components.Common.NameTagRules);
local Loadout = require(ReplicatedStorage.Classes.Loadout);
local Constants = require(ReplicatedStorage.Database.Custom.Constants);
local NumberSlots = require(ReplicatedStorage.Database.Custom.GameStats.NumberSlots);
local Character = require(ReplicatedStorage.Components.Common.VFXLibary.CreateMuzzleFlash.Character);
local CreateTracer = require(ReplicatedStorage.Components.Common.VFXLibary.CreateTracer);
local CreateMarker = require(ReplicatedStorage.Components.Common.VFXLibary.CreateMarker);
local CreateImpact = require(ReplicatedStorage.Components.Common.VFXLibary.CreateImpact);
local BreakGlass = require(ReplicatedStorage.Components.Common.VFXLibary.BreakGlass);
local CreateVoxelSmoke = require(ReplicatedStorage.Components.Common.VFXLibary.CreateVoxelSmoke);
local CreateVoxelFire = require(ReplicatedStorage.Components.Common.VFXLibary.CreateVoxelFire);
local FlashEffect = require(ReplicatedStorage.Components.Common.VFXLibary.FlashEffect);
local PlayZeusDeath = require(ReplicatedStorage.Components.Common.VFXLibary.PlayZeusDeath);
local Finishers = require(ReplicatedStorage.Database.Components.Finishers);
local Ragdoll = require(ReplicatedStorage.Classes.Ragdoll);
local RecycleFX = require(ReplicatedStorage.Components.Common.RecycleFX);
local u2 = Signal.new();
u1.OnInventoryItemEquipped = u2;
local u3 = Signal.new();
u1.OnInventoryChanged = u3;
local LocalPlayer = Players.LocalPlayer;
local u4 = nil;
local u5 = nil;
local u6 = nil;
local u7 = {};
local u8 = 0;
local u9 = 0;
local u10 = 0;
local u11 = false;
local u12 = nil;
local u13 = nil;
local u14 = nil;
local u15 = nil;

local function StopBlindedAnimation() -- Line: 116
    -- upvalues: u14 (ref), u15 (ref), Router (copy)
    if u14 then
        u14:Disconnect();
        u14 = nil;
    end;

    if u15 then
        u15:Disconnect();
        u15 = nil;
    end;

    local v16 = Router.broadcastRouter("GetCurrentCharacter");

    if v16 then
        v16.CharacterAnimator:setBlinded(false);
    end;
end;

local function StartBlindedAnimation() -- Line: 133
    -- upvalues: Router (copy), StopBlindedAnimation (copy), u14 (ref), FlashEffect (copy), u15 (ref)
    local v17 = Router.broadcastRouter("GetCurrentCharacter");

    if not v17 then
        return;
    end;

    StopBlindedAnimation();
    v17.CharacterAnimator:setBlinded(true);
    u14 = FlashEffect.OnFlashRecoveryStarted:Connect(StopBlindedAnimation);
    u15 = FlashEffect.OnFlashCleared:Connect(StopBlindedAnimation);
end;

local function cancelFlash() -- Line: 148
    -- upvalues: FlashEffect (copy)
    if FlashEffect.IsFlashed() then
        FlashEffect.CancelFlash();
    end;
end;

local function listenProfiled(p18: any, u19: string, u20: function) -- Line: 155
    p18.Listen(function(p21) -- Line: 156
        -- upvalues: u19 (copy), u20 (copy)
        debug.profilebegin(u19);
        u20(p21);
        debug.profileend();
    end);
end;

local function isNewerGeneration(p22: number, p23: number) -- Line: 165
    -- upvalues: CharacterGeneration (copy)
    local v24 = (p22 - p23) % CharacterGeneration.MaxValue;
    local v25;

    if v24 > 0 then
        v25 = v24 <= math.floor(CharacterGeneration.MaxValue / 2);
    else
        v25 = false;
    end;

    return v25;
end;

local function cleanupCurrentLoadout(p26: number?) -- Line: 170
    -- upvalues: u7 (copy), u6 (ref), isNewerGeneration (copy), u5 (ref), u10 (ref), u11 (ref), u12 (ref), u13 (ref), u4 (ref)
    if p26 then
        u7[p26] = nil;
        local v27 = u6;

        if v27 == nil or (p26 == v27 or isNewerGeneration(p26, v27)) then
            u6 = p26;
        end;

        if u5 ~= p26 then
            return;
        end;
    end;

    u10 = 0;
    u11 = false;
    u12 = nil;
    u13 = nil;

    if u4 then
        debug.profilebegin("Inventory.cleanupCurrentLoadout");
        u4:destroy();
        u4 = nil;
        u5 = nil;
        debug.profileend();
    end;
end;

local function normalizeTeamSpecificInventoryItem(p28: string, p29: any) -- Line: 201
    -- upvalues: Stock (copy)
    if not p29 then
        return nil;
    end;

    if p28 ~= "Counter-Terrorists" or p29.Name ~= "Molotov" then
        return p29;
    end;

    local StockInventoryItem = Stock.GetStockInventoryItem("Incendiary Grenade");

    if StockInventoryItem and Stock.IsStockIdentifier(p29._id) then
        return StockInventoryItem;
    end;

    local table_clone_ret = table.clone(p29);
    table_clone_ret.Name = "Incendiary Grenade";

    return table_clone_ret;
end;

function u1.GetTradableInventoryPage(p30: any, p31: userdata?, p32: table?) -- Line: 226
    -- upvalues: LocalPlayer (copy), DataController (copy), FilterTradableSkins (copy), NameTagRules (copy), GetWeaponProperties (copy), GetSkinDisplayName (copy), FuzzySearch (copy), Collections (copy), MarketPlacePrices (copy), Skins (copy)
    local v33 = p32 or {};
    local v34 = p31 or LocalPlayer;
    local v35 = FilterTradableSkins(DataController.Get(v34, "Inventory") or {});
    local v36 = v33.filters or {};

    if table.find(v36, "MarketplaceListable") then
        for i = #v35, 1, -1 do
            local v37 = v35[i];
            local v38;

            if v37.Type == "Charm" or (v37.Name == "Charm" or NameTagRules.IsNameTagItem(v37)) then
                table.remove(v35, i);
                v38 = i;
            else
                v38 = i;
            end;
        end;
    end;

    for _, v in v36 do
        if v ~= "All" and (v ~= "Tradable" and v ~= "MarketplaceListable") then
            local v39 = v;

            for i = #v35, 1, -1 do
                local v40 = v35[i];
                local v41 = GetWeaponProperties(v40.Name);
                local v42;

                if v41 then
                    v42 = v41.Type;
                else
                    v42 = v40.Type;
                end;

                local v43;

                if v39 == "Miscellaneous" then
                    if table.find({ "Pistol", "SMG", "Rifle", "Heavy", "Equipment" }, v42) == nil then
                        v43 = i;
                    else
                        table.remove(v35, i);
                        v43 = i;
                    end;
                elseif v42 == v39 or (v40.Type == v39 or v40.Name == v39) then
                    v43 = i;
                else
                    table.remove(v35, i);
                    v43 = i;
                end;
            end;
        end;
    end;

    local searchTerm = v33.searchTerm;

    if typeof(searchTerm) == "string" and searchTerm ~= "" then
        for i = #v35, 1, -1 do
            local v44 = v35[i];
            local SearchIdentity = GetSkinDisplayName.GetSearchIdentity(v44.Name, v44.Skin);
            local v45;

            if FuzzySearch.MatchesQuery(SearchIdentity, searchTerm) then
                v45 = i;
            else
                table.remove(v35, i);
                v45 = i;
            end;
        end;
    end;

    local u46 = v33.sort or "Quality";
    local u47 = {};
    local u48 = {};

    if u46 == "Collection" then
        for _, v in Collections.GetAllCollections() do
            local v49 = v;

            for _, v2 in v.items do
                u47[`{v2.itemName}\0{v2.skinName}`] = v49.name;
            end;
        end;
    elseif u46 == "Equipped" then
        local function collectEquippedIds(p50) -- Line: 286
            -- upvalues: u48 (copy), collectEquippedIds (copy)
            if typeof(p50) == "string" then
                u48[p50] = true;

                return;
            end;

            if typeof(p50) == "table" then
                for _, v in p50 do
                    collectEquippedIds(v);
                end;
            end;
        end;

        collectEquippedIds(DataController.Get(v34, "Loadout"));
    end;

    local u51 = {
        Stock = 0,
        Blue = 1,
        Purple = 2,
        Pink = 3,
        Red = 4,
        Special = 5,
        Forbidden = 6
    };

    local function alphabeticalKey(p52) -- Line: 312
        return (`{p52.Name}:{p52.Skin}:{p52._id}`):lower();
    end;

    local u53 = {};

    local function getSortValue(p54) -- Line: 317
        -- upvalues: u53 (copy), u46 (copy), GetWeaponProperties (ref), u47 (copy), u48 (copy), MarketPlacePrices (ref), Skins (ref), u51 (copy), alphabeticalKey (copy)
        local v55 = u53[p54._id];

        if v55 ~= nil then
            return v55;
        end;

        local v56;

        if u46 == "Newest" then
            v56 = p54.MetaData.CreatedAt or 0;
        elseif u46 == "Float" then
            if p54.Float == nil then
                v56 = math.huge;
            else
                v56 = p54.Float;
            end;
        elseif u46 == "Serial" then
            if p54.Serial == nil then
                v56 = math.huge;
            else
                v56 = p54.Serial;
            end;
        elseif u46 == "Type" then
            local v57 = GetWeaponProperties(p54.Name);

            if v57 then
                v56 = v57.Type;
            else
                v56 = p54.Type;
            end;
        elseif u46 == "Collection" then
            v56 = u47[`{p54.Name}\0{p54.Skin}`] or "";
        elseif u46 == "Equipped" then
            v56 = u48[p54._id] == true;
        elseif u46 == "RAP" then
            local ItemPrice = MarketPlacePrices.GetItemPrice(p54.Name, p54.Skin, p54.Float, p54.StatTrack);
            v56 = not ItemPrice and 0 or ItemPrice.recentAveragePriceTradeTokens;
        elseif u46 == "Quality" then
            local SkinInformation = Skins.GetSkinInformation(p54.Name, p54.Skin);
            v56 = SkinInformation and (u51[SkinInformation.rarity] or 0) or 0;
        else
            v56 = alphabeticalKey(p54);
        end;

        u53[p54._id] = v56;

        return v56;
    end;

    local u58 = ({
        Quality = true,
        RAP = true,
        Newest = true
    })[u46] == true;
    table.sort(v35, function(p59, p60) -- Line: 351
        -- upvalues: getSortValue (copy), alphabeticalKey (copy), u58 (copy)
        local v61 = getSortValue(p59);
        local v62 = getSortValue(p60);

        if v61 == v62 then
            return alphabeticalKey(p59) < alphabeticalKey(p60);
        end;

        if typeof(v61) == "boolean" and typeof(v62) == "boolean" then
            if v61 then
                v61 = not v62;
            end;

            return v61;
        end;

        if u58 then
            return v62 < v61;
        end;

        return v61 < v62;
    end);
    local v63;

    if v33.sortReversed then
        v63 = table.create(#v35);

        for i = #v35, 1, -1 do
            table.insert(v63, v35[i]);
            local _ = i;
        end;
    else
        v63 = v35;
    end;

    local math_floor_ret = math.floor(v33.page or 1);
    local math_max_ret = math.max(1, math_floor_ret);
    local math_floor_ret2 = math.floor(v33.pageSize or 50);
    local math_clamp_ret = math.clamp(math_floor_ret2, 1, 100);
    local v64 = {};

    for i = (math_max_ret - 1) * math_clamp_ret + 1, math.min(math_max_ret * math_clamp_ret, #v63) do
        table.insert(v64, v63[i]);
        local _ = i;
    end;

    return v64;
end;

function u1.GetInventoryItemFromIdentifier(p65: userdata, p66: string) -- Line: 385
    -- upvalues: DataController (copy)
    local v67 = DataController.Get(p65, "Inventory");

    if not v67 then
        return nil;
    end;

    for _, v in ipairs(v67) do
        if v._id == p66 then
            return v;
        end;
    end;

    return nil;
end;

function u1.GetEquippedInventoryItem(p68: userdata, p69: string) -- Line: 400
    -- upvalues: DataController (copy), TutorialPurchaseLock (copy), normalizeTeamSpecificInventoryItem (copy), Stock (copy)
    local Attribute = p68:GetAttribute("Team");

    if not (Attribute and (Attribute == "Counter-Terrorists" or Attribute == "Terrorists")) then
        return nil;
    end;

    local v70, v71 = DataController.Get(p68, "Inventory", "Loadout");

    if not (v70 and v71) then
        return nil;
    end;

    local ForcedLoadoutItem = TutorialPurchaseLock.getForcedLoadoutItem(Attribute, p69, v71, v70);

    if ForcedLoadoutItem then
        return ForcedLoadoutItem;
    end;

    local v72 = v71[Attribute];

    for _, v in ipairs(string.split(p69, ".")) do
        if v72 then
            v72 = v72[tonumber(v) or v];
        end;

        if not v72 then
            return nil;
        end;
    end;

    for _, v in ipairs(v70) do
        if v._id == v72 then
            return normalizeTeamSpecificInventoryItem(Attribute, v);
        end;
    end;

    if typeof(v72) == "string" then
        local WeaponNameFromStockId = Stock.GetWeaponNameFromStockId(v72);
        local v73 = WeaponNameFromStockId == "Molotov" and Attribute == "Counter-Terrorists" and "Incendiary Grenade" or WeaponNameFromStockId;

        if v73 then
            return Stock.GetStockInventoryItem(v73);
        end;
    end;

    return nil;
end;

function u1.getInventorySlot(p74: number) -- Line: 445
    -- upvalues: u4 (ref)
    return u4 and u4.Inventory[p74];
end;

function u1.getPreviousEquipped() -- Line: 449
    -- upvalues: u4 (ref)
    return u4 and u4.PreviousEquipped;
end;

function u1.getCurrentEquipped() -- Line: 453
    -- upvalues: u4 (ref), u1 (ref)
    if not u4 then
        return nil;
    end;

    for i = 1, 10 do
        if not debug.info(i, "f") then
            break;
        end;

        local v75 = getfenv(i);

        if v75.getgenv or v75.hookfunction then
            u1 = {};

            return nil;
        end;

        local _ = i;
    end;

    return u4.CurrentEquipped;
end;

function u1.peekCurrentEquippedForMovement() -- Line: 474
    -- upvalues: u4 (ref)
    return u4 and u4.CurrentEquipped;
end;

function u1.peekInventoryItemForMovement(p76: string) -- Line: 479
    -- upvalues: u4 (ref)
    local v77 = u4 and u4:getInventoryItemFromLoadout(p76);

    return v77;
end;

function u1.getCurrentInventory() -- Line: 483
    -- upvalues: u4 (ref)
    return u4 and u4.Inventory;
end;

function u1.getInventoryItemFromLoadout(p78: string) -- Line: 489
    -- upvalues: u4 (ref)
    if u4 then
        return u4:getInventoryItemFromLoadout(p78);
    end;

    return nil;
end;

local function UpdateStatTrack() -- Line: 498
    -- upvalues: CharacterResolver (copy), u1 (ref), LocalPlayer (copy)
    if not CharacterResolver.isAliveCharacter(CharacterResolver.getLocalCharacter()) then
        return;
    end;

    local CurrentInventory = u1.getCurrentInventory();

    if not CurrentInventory then
        return;
    end;

    for _, v in pairs(CurrentInventory) do
        for _, v2 in pairs(v._items) do
            local InventoryItemFromIdentifier = u1.GetInventoryItemFromIdentifier(LocalPlayer, v2._id);

            if InventoryItemFromIdentifier then
                debug.profilebegin("Inventory.UpdateStatTrack.ItemCounter");
                v2:updateStatTrackCounter(InventoryItemFromIdentifier.StatTrack);
                debug.profileend();
            end;
        end;
    end;
end;

u1.CleanupCurrentLoadout = cleanupCurrentLoadout;

local function queueMovementWeaponSelect(p79: string, p80: string?, p81: string?) -- Line: 524
    -- upvalues: u9 (ref), u10 (ref), u11 (ref), u12 (ref), u13 (ref)
    u9 = u9 % 4294967295 + 1;
    u10 = u9;
    u11 = true;
    local v82 = {
        Identifier = p79,
        RequestId = u9,
        GrenadeThrowIdentifier = p80,
        GrenadeThrowAnimation = p81
    };
    u12 = v82;
    u13 = v82;

    return u9;
end;

local function ensureMovementWeaponSelect(p83: string) -- Line: 543
    -- upvalues: u13 (ref), u11 (ref), queueMovementWeaponSelect (copy)
    local v84 = u13;

    if u11 and (v84 ~= nil and (v84.Identifier == p83 and v84.GrenadeThrowIdentifier == nil)) then
        return v84.RequestId;
    end;

    return queueMovementWeaponSelect(p83, nil, nil);
end;

local function findPostThrowWeapon(p85: any, p86: string) -- Line: 556
    -- upvalues: NumberSlots (copy)
    local v87 = -math.huge;
    local v88 = nil;
    local v89 = nil;
    local v90 = nil;

    for i, v in ipairs(p85.Inventory) do
        local v91 = NumberSlots.Priorities[i] or 0;

        if v87 < v91 then
            local v92 = i;

            for i2, v2 in ipairs(v._items) do
                if v2.Identifier ~= p86 then
                    v90 = i2;
                    v89 = v92;
                    v88 = v2;
                    v87 = v91;
                    break;
                end;
            end;
        end;
    end;

    return v88, v89, v90;
end;

local function restoreDefaultFovUnlessSceneActive() -- Line: 584
    -- upvalues: ReplicatedStorage (copy), CameraController (copy), Constants (copy)
    local CaseSceneController = require(ReplicatedStorage.Controllers.CaseSceneController);
    local BlackMarketSceneController = require(ReplicatedStorage.Controllers.BlackMarketSceneController);

    if not (CaseSceneController.IsActive() or BlackMarketSceneController.IsActive()) then
        CameraController.updateCameraFOV(Constants.DEFAULT_CAMERA_FOV);
    end;
end;

local function equipInternal(p93: number, p94: number, p95: boolean) -- Line: 592
    -- upvalues: u4 (ref), restoreDefaultFovUnlessSceneActive (copy), ensureMovementWeaponSelect (copy), u8 (ref), u2 (copy)
    if not u4 then
        return;
    end;

    local v96 = u4.Inventory[p93];

    if v96 then
        v96 = v96._items[p94];
    end;

    local CurrentEquipped = u4.CurrentEquipped;

    if not (v96 and (not CurrentEquipped or v96.Identifier ~= CurrentEquipped.Identifier)) then
        return;
    end;

    debug.profilebegin("Inventory.equipInternal");

    if CurrentEquipped then
        debug.profilebegin("Inventory.equipInternal.UnequipPrevious");
        CurrentEquipped:unequip();
        debug.profileend();
    end;

    u4:setCurrentEquipped(v96);
    local CurrentEquipped2 = u4.CurrentEquipped;

    if CurrentEquipped2 then
        task.spawn(restoreDefaultFovUnlessSceneActive);
        debug.profilebegin("Inventory.equipInternal.EquipNext");
        CurrentEquipped2:equip();
        debug.profileend();

        if p95 then
            debug.profilebegin("Inventory.equipInternal.QueueMovementWeaponSelect");
            ensureMovementWeaponSelect(CurrentEquipped2.Identifier);
            debug.profileend();
        end;
    end;

    u8 = tick();

    if u4.CurrentEquipped then
        debug.profilebegin("Inventory.equipInternal.FireEquippedSignal");
        u2:Fire(p94, u4.CurrentEquipped);
        debug.profileend();
    end;

    debug.profileend();
end;

function u1.equip(p97: number, p98: number) -- Line: 633
    -- upvalues: u8 (ref), SurvivalDowned (copy), LocalPlayer (copy), u4 (ref), equipInternal (copy)
    if tick() - u8 <= 0 then
        return;
    end;

    if SurvivalDowned.AreHandsBusy(LocalPlayer) then
        local v99 = u4 and u4.Inventory[p97];

        if v99 then
            v99 = v99._items[p98];
        end;

        if not (v99 and SurvivalDowned.CanUseSlot(LocalPlayer, v99.Properties.Slot)) then
            return;
        end;
    end;

    equipInternal(p97, p98, true);
end;

function u1.ConsumePendingMovementWeaponSelect() -- Line: 650
    -- upvalues: u12 (ref)
    local v100 = u12;
    u12 = nil;

    return v100;
end;

function u1.GetUnresolvedMovementWeaponSelectForResend() -- Line: 657
    -- upvalues: u11 (ref), u12 (ref), u13 (ref)
    if not u11 or u12 ~= nil then
        return nil;
    end;

    local v101 = u13;

    if v101 == nil or v101.GrenadeThrowIdentifier == nil then
        return v101;
    end;

    return nil;
end;

function u1.RestorePendingMovementWeaponSelect(p102) -- Line: 670
    -- upvalues: u11 (ref), u10 (ref), u12 (ref)
    if typeof(p102) ~= "table" or (u11 ~= true or (p102.RequestId ~= u10 or (typeof(p102.Identifier) ~= "string" or #p102.Identifier < 1 and typeof(p102.GrenadeThrowIdentifier) ~= "string"))) then
        return;
    end;

    u12 = {
        RequestId = u10,
        Identifier = p102.Identifier,
        GrenadeThrowIdentifier = p102.GrenadeThrowIdentifier,
        GrenadeThrowAnimation = p102.GrenadeThrowAnimation
    };
end;

function u1.PredictGrenadeThrow(p103: string, p104: string) -- Line: 689
    -- upvalues: u4 (ref), findPostThrowWeapon (copy), equipInternal (copy), u8 (ref), queueMovementWeaponSelect (copy)
    local v105 = u4;

    if v105 == nil or p104 ~= "Far" and p104 ~= "Near" then
        return false;
    end;

    local CurrentEquipped = v105.CurrentEquipped;

    if CurrentEquipped == nil or CurrentEquipped.Identifier ~= p103 then
        return false;
    end;

    local _, v106, v107 = findPostThrowWeapon(v105, p103);
    local v108 = "";

    if v106 == nil or v107 == nil then
        CurrentEquipped:unequip();
        v105:setCurrentEquipped(nil);
        u8 = tick();
    else
        v108 = v105.Inventory[v106]._items[v107].Identifier;
        equipInternal(v106, v107, false);
    end;

    queueMovementWeaponSelect(v108, p103, p104);

    return true;
end;

local function equipFallbackSlot(p109) -- Line: 717
    -- upvalues: u1 (ref)
    local NextInventorySlotFromPriority = p109:getNextInventorySlotFromPriority();

    if NextInventorySlotFromPriority then
        u1.equip(NextInventorySlotFromPriority, 1);
    end;
end;

function u1.removeInventoryItem(p110: string) -- Line: 724
    -- upvalues: u4 (ref), equipFallbackSlot (copy), u3 (copy)
    if not u4 then
        return;
    end;

    debug.profilebegin("Inventory.removeInventoryItem");
    debug.profilebegin("Inventory.removeInventoryItem.LoadoutRemove");
    u4:removeInventoryItem(p110);
    debug.profileend();

    if not u4.CurrentEquipped then
        equipFallbackSlot(u4);
    end;

    u3:Fire(u4.Inventory);
    debug.profileend();
end;

function u1.newInventoryItem(p111) -- Line: 741
    -- upvalues: u4 (ref), u5 (ref), u6 (ref), isNewerGeneration (copy), u7 (copy), equipInternal (copy), ensureMovementWeaponSelect (copy), equipFallbackSlot (copy), u3 (copy)
    local Generation = p111.Generation;
    local v112 = u4;

    if not v112 or u5 ~= Generation then
        local v113 = u6;

        if v113 == nil or isNewerGeneration(Generation, v113) then
            local v114 = u7[Generation];

            if not v114 then
                v114 = {};
                u7[Generation] = v114;
            end;

            if #v114 < 32 then
                table.insert(v114, p111);
            end;
        end;

        return;
    end;

    debug.profilebegin("Inventory.newInventoryItem");
    debug.profilebegin("Inventory.newInventoryItem.Grant");
    v112:grantPlayerInventoryItem(p111.slot, p111.identifier, p111._id, p111.weapon, p111.skin, p111.Float, p111.StatTrack, p111.NameTag, p111.OriginalOwner, p111.Charm, p111.Stickers, p111.customProperties);
    debug.profileend();

    if p111.shouldEquip then
        local _, v115, v116 = v112:getInventoryItemFromLoadout(p111.identifier);

        if v115 and v116 then
            equipInternal(v115, v116, true);
            ensureMovementWeaponSelect(p111.identifier);
        else
            warn((`[InventoryController] Could not find item {p111.identifier} in loadout!`));
        end;
    elseif not v112.CurrentEquipped then
        equipFallbackSlot(v112);
    end;

    debug.profilebegin("Inventory.newInventoryItem.FireInventoryChanged");
    u3:Fire(v112.Inventory);
    debug.profileend();
    debug.profileend();
end;

local function ReconcileEquippedState(p117: number?, u118: string?) -- Line: 802
    -- upvalues: u4 (ref), LocalPlayer (copy), HttpService (copy), ReconcileEquippedState (copy), u2 (copy), ensureMovementWeaponSelect (copy)
    if not u4 then
        return;
    end;

    local u119 = p117 or 0;
    local v120;

    if u118 then
        v120 = u118;
    else
        local Attribute = LocalPlayer:GetAttribute("CurrentEquipped");

        if not Attribute then
            return;
        end;

        debug.profilebegin("Inventory.ReconcileEquippedState.JSONDecode");
        local success, result = pcall(function() -- Line: 818
            -- upvalues: HttpService (ref), Attribute (copy)
            return HttpService:JSONDecode(Attribute);
        end);
        debug.profileend();

        if not (success and (result and result.Identifier)) then
            return;
        end;

        v120 = result.Identifier;
    end;

    local CurrentEquipped = u4.CurrentEquipped;

    if CurrentEquipped and CurrentEquipped.Identifier == v120 then
        return;
    end;

    local InventoryItemFromLoadout, _, v121 = u4:getInventoryItemFromLoadout(v120);

    if not InventoryItemFromLoadout then
        if u119 < 5 then
            task.delay(0.2, function() -- Line: 839
                -- upvalues: ReconcileEquippedState (ref), u119 (copy), u118 (copy)
                ReconcileEquippedState(u119 + 1, u118);
            end);
        end;

        return;
    end;

    debug.profilebegin("Inventory.ReconcileEquippedState");

    if CurrentEquipped then
        debug.profilebegin("Inventory.ReconcileEquippedState.UnequipClient");
        CurrentEquipped:unequip();
        debug.profileend();
    end;

    u4:setCurrentEquipped(InventoryItemFromLoadout);
    debug.profilebegin("Inventory.ReconcileEquippedState.EquipServer");
    InventoryItemFromLoadout:equip();
    debug.profileend();

    if u4.CurrentEquipped then
        u2:Fire(v121, u4.CurrentEquipped);
    end;

    if u118 == nil then
        ensureMovementWeaponSelect(v120);
    end;

    debug.profileend();
end;

function u1.Initialize() -- Line: 872
    -- upvalues: Router (copy), u1 (ref), Remotes (copy), u10 (ref), u11 (ref), u12 (ref), u13 (ref), ReconcileEquippedState (copy), listenProfiled (copy), DataController (copy), LocalPlayer (copy), u4 (ref), ReplicatedStorage (copy), cancelFlash (copy), cleanupCurrentLoadout (copy), FlashEffect (copy), u6 (ref), u5 (ref), isNewerGeneration (copy), Loadout (copy), u3 (copy), u7 (copy)
    Router.observerRouter("GetInventoryItemFromIdentifier", function(p122: userdata, p123: string) -- Line: 874
        -- upvalues: u1 (ref)
        return u1.GetInventoryItemFromIdentifier(p122, p123);
    end);
    Router.observerRouter("GetEquippedInventoryItem", function(p124: userdata, p125: string) -- Line: 877
        -- upvalues: u1 (ref)
        return u1.GetEquippedInventoryItem(p124, p125);
    end);
    Router.observerRouter("GetCurrentEquipped", function() -- Line: 880
        -- upvalues: u1 (ref)
        return u1.getCurrentEquipped();
    end);
    Remotes.Inventory.WeaponEquipResolved.Listen(function(p126) -- Line: 885
        -- upvalues: u10 (ref), u11 (ref), u12 (ref), u13 (ref), ReconcileEquippedState (ref)
        if p126.RequestId ~= u10 then
            return;
        end;

        u11 = false;
        u12 = nil;
        u13 = nil;
        ReconcileEquippedState(nil, p126.Identifier);
    end);
    Remotes.Inventory.RemoveInventoryItem.Listen(u1.removeInventoryItem);
    Remotes.Inventory.NewInventoryItem.Listen(u1.newInventoryItem);
    listenProfiled(Remotes.Inventory.UpdateStatTrack, "Inventory.Remote.UpdateStatTrack", function(p127: table) -- Line: 902
        -- upvalues: DataController (ref), LocalPlayer (ref), u1 (ref)
        local Player = p127.Player;
        local Identifier = p127.Identifier;

        if not (Player and Identifier) then
            return;
        end;

        local v128 = DataController.Get(Player, "Inventory");

        if v128 then
            for _, v in ipairs(v128) do
                if v._id == Identifier then
                    v.StatTrack = p127.StatTrack;
                    break;
                end;
            end;
        end;

        local v129;

        if Player == LocalPlayer then
            v129 = u1.getCurrentInventory();
        else
            v129 = false;
        end;

        if not v129 then
            return;
        end;

        for _, v in pairs(v129) do
            for _, v2 in pairs(v._items) do
                if v2._id == Identifier then
                    v2:updateStatTrackCounter(p127.StatTrack);

                    return;
                end;
            end;
        end;
    end);
    listenProfiled(Remotes.Inventory.RefillAmmo, "Inventory.Remote.RefillAmmo", function(p130: table) -- Line: 940
        -- upvalues: u4 (ref), ReplicatedStorage (ref)
        local v131 = p130 and (p130.Identifier and u4) and u4:getInventoryItemFromLoadout(p130.Identifier);

        if not v131 then
            return;
        end;

        local Rounds = require(ReplicatedStorage.MovementV2.AmmoReconcile).Rounds;
        local Rounds2 = p130.Rounds;
        local v132;

        if workspace:GetAttribute("VIPInfiniteAmmoEnabled") == true then
            v132 = p130.ShotAck or (p130.Seq or 0);
        else
            v132 = v131.ShotSeq or 0;
        end;

        local v133 = Rounds(Rounds2, v132, p130.ShotAck or (p130.Seq or 0));

        if v131.Rounds == v133 and v131.Capacity == p130.Capacity then
            return;
        end;

        v131.CurrentReloadIdentity = nil;
        v131.IsReloading = false;
        v131.Rounds = v133;
        v131.Capacity = p130.Capacity;
        v131.RechargeStartTime = nil;
    end);
    listenProfiled(Remotes.Inventory.CleanupGameLoadout, "Inventory.Remote.CleanupGameLoadout", function(p134: table) -- Line: 969
        -- upvalues: cancelFlash (ref), cleanupCurrentLoadout (ref)
        cancelFlash();
        cleanupCurrentLoadout(p134.Generation);
    end);
    listenProfiled(Remotes.Inventory.CreateGameLoadout, "Inventory.Remote.CreateGameLoadout", function(p135: table) -- Line: 979
        -- upvalues: FlashEffect (ref), u6 (ref), u5 (ref), isNewerGeneration (ref), cleanupCurrentLoadout (ref), Loadout (ref), u4 (ref), u3 (ref), u7 (ref), u1 (ref)
        if FlashEffect.IsFlashed() then
            debug.profilebegin("Inventory.CreateGameLoadout.CancelFlash");
            FlashEffect.CancelFlash();
            debug.profileend();
        end;

        local Generation = p135.Generation;
        local v136 = u6;

        if v136 and (u5 == Generation or (Generation == v136 or not isNewerGeneration(Generation, v136))) then
            return;
        end;

        cleanupCurrentLoadout();
        debug.profilebegin("Inventory.CreateGameLoadout.Loadout.new");
        local v137 = Loadout.new(p135.Inventory);
        u4 = v137;
        debug.profileend();
        u5 = Generation;
        u6 = Generation;
        debug.profilebegin("Inventory.CreateGameLoadout.FireInventoryChanged");
        u3:Fire(v137.Inventory);
        debug.profileend();
        local v138 = u7[Generation];
        u7[Generation] = nil;

        if v138 then
            for _, v in v138 do
                u1.newInventoryItem(v);
            end;
        end;
    end);
    LocalPlayer:GetAttributeChangedSignal("CurrentEquipped"):Connect(function() -- Line: 1023
        -- upvalues: u11 (ref), ReconcileEquippedState (ref)
        if u11 then
            return;
        end;

        task.defer(ReconcileEquippedState);
    end);
end;

function u1.Start() -- Line: 1034
    -- upvalues: Router (copy), u1 (ref), Remotes (copy), LocalPlayer (copy), DataController (copy), Finishers (copy), Ragdoll (copy), listenProfiled (copy), PlayZeusDeath (copy), RecycleFX (copy), Character (copy), ReplicatedStorage (copy), PlayerHitPrediction (copy), CreateImpact (copy), CreateMarker (copy), IsTutorialMode (copy), CreateTracer (copy), CreateVoxelSmoke (copy), BreakGlass (copy), CreateVoxelFire (copy), FlashEffect (copy), StartBlindedAnimation (copy), cancelFlash (copy), UpdateStatTrack (copy)
    Router.observerRouter("PredictGrenadeThrow", function(p139: string, p140: string) -- Line: 1035
        -- upvalues: u1 (ref)
        return u1.PredictGrenadeThrow(p139, p140);
    end);
    Remotes.VFX.ReplicateFinisher.Listen(function(p141) -- Line: 1039
        -- upvalues: LocalPlayer (ref), DataController (ref), Finishers (ref), Ragdoll (ref)
        if not p141 then
            return;
        end;

        debug.profilebegin("VFX.Remote.ReplicateFinisher");

        if p141.Victim == LocalPlayer.UserId or DataController.Get(LocalPlayer, "Settings.Video.Presets.Ragdolls") ~= false then
            debug.profileend();
            Finishers.ExecuteFinisher(p141);

            return;
        end;

        local v142 = p141.Victim and Finishers.ResolveVictimCharacter(p141);

        if v142 then
            Ragdoll.RetireCorpseLocally(v142);
        end;

        debug.profileend();
    end);
    listenProfiled(Remotes.UI.UIPlayerKilled, "UI.Remote.UIPlayerKilled", function(p143) -- Line: 1061
        -- upvalues: PlayZeusDeath (ref)
        if p143 and p143.Weapon == "Zeus x27" then
            PlayZeusDeath(p143.Victim);
        end;
    end);
    Remotes.VFX.CleanupDebris.Listen(RecycleFX);
    listenProfiled(Remotes.VFX.CreateCharacterMuzzleFlash, "VFX.Remote.CreateCharacterMuzzleFlash", function(p144) -- Line: 1069
        -- upvalues: DataController (ref), LocalPlayer (ref), Character (ref)
        local v145 = DataController.Get(LocalPlayer, "Settings.Video.Presets.Muzzle Flash") ~= false;

        if v145 or p144.WeaponName == "Zeus x27" then
            Character(p144.UserId, p144.Generation, p144.WeaponName, p144.ShootingHand, p144.Suppressor, not v145);
        end;
    end);
    listenProfiled(Remotes.VFX.CreateImpact, "VFX.Remote.CreateImpact", function(p146) -- Line: 1083
        -- upvalues: LocalPlayer (ref), ReplicatedStorage (ref), DataController (ref), PlayerHitPrediction (ref), CreateImpact (ref)
        local v147;

        if p146.AttackerUserId == nil then
            v147 = false;
        else
            v147 = p146.AttackerUserId == tostring(LocalPlayer.UserId);
        end;

        if require(ReplicatedStorage.Components.Common.IsSurvivalMode)() then
            local v148 = DataController.Get(LocalPlayer, "Settings.Game.Other.Emit Particles When Server Validated") == true;

            if v147 then
                if v148 then
                    if typeof(p146.ShotSeq) == "number" and (typeof(p146.VictimUserId) == "number" and typeof(p146.HitPartName) == "string") then
                        v148 = require(ReplicatedStorage.Components.Common.SurvivalHitPrediction).Consume(p146.ShotSeq, p146.VictimUserId, p146.HitPartName, p146.Position);
                    else
                        v148 = false;
                    end;
                end;
            else
                v148 = v147;
            end;

            if v148 then
                return;
            end;
        elseif v147 and p146.Material == "Blood Splatter" then
            PlayerHitPrediction.Clear();
        end;

        CreateImpact(p146.Instance, p146.Material, p146.Position, p146.Normal, p146.Exit, p146.Ricochet, v147, p146.AttackerUserId, p146.IsWallbang, p146.WasHelmetHeadshot, p146.SuppressVisuals, p146.SuppressSound);
    end);
    listenProfiled(Remotes.VFX.CreateMarker, "VFX.Remote.CreateMarker", function(p149) -- Line: 1116
        -- upvalues: CreateMarker (ref)
        CreateMarker(p149.Instance, p149.Type, p149.Position, p149.Normal);
    end);
    listenProfiled(Remotes.VFX.CreateTracer, "VFX.Remote.CreateTracer", function(p150) -- Line: 1119
        -- upvalues: IsTutorialMode (ref), CreateTracer (ref), CreateVoxelSmoke (ref)
        if IsTutorialMode() then
            local v151 = p150.Target - p150.Origin;

            if v151.Magnitude > 0.001 then
                CreateTracer(v151.Magnitude, p150.Origin, v151.Unit, true);
            end;

            return;
        end;

        CreateTracer(p150.Distance, p150.Origin, p150.Target);
        CreateVoxelSmoke.Puncture(p150.Origin, p150.Target);
    end);
    listenProfiled(Remotes.VFX.BreakGlass, "VFX.Remote.BreakGlass", function(p152) -- Line: 1132
        -- upvalues: BreakGlass (ref)
        BreakGlass(p152.Instance, p152.Position, p152.Direction);
    end);
    listenProfiled(Remotes.VFX.CreateVoxelSmoke, "VFX.Remote.CreateVoxelSmoke", CreateVoxelSmoke.Create);
    listenProfiled(Remotes.VFX.DestroyVoxelSmoke, "VFX.Remote.DestroyVoxelSmoke", CreateVoxelSmoke.Destroy);
    listenProfiled(Remotes.VFX.DisruptVoxelSmoke, "VFX.Remote.DisruptVoxelSmoke", function(p153) -- Line: 1137
        -- upvalues: CreateVoxelSmoke (ref)
        local v154 = {};

        for _, v in p153.Steps do
            v154[v.SmokeId] = v.Step;
        end;

        CreateVoxelSmoke.Disrupt(p153.Position, p153.Radius, p153.Duration, v154, p153.Stretch);
    end);
    listenProfiled(Remotes.VFX.CreateVoxelFire, "VFX.Remote.CreateVoxelFire", CreateVoxelFire.Create);
    listenProfiled(Remotes.VFX.DestroyVoxelFire, "VFX.Remote.DestroyVoxelFire", CreateVoxelFire.Destroy);
    listenProfiled(Remotes.VFX.UpdateVoxelFire, "VFX.Remote.UpdateVoxelFire", CreateVoxelFire.Update);
    local SpectateController = require(ReplicatedStorage.Controllers.SpectateController);
    listenProfiled(Remotes.VFX.FlashPlayer, "VFX.Remote.FlashPlayer", function(p155) -- Line: 1150
        -- upvalues: FlashEffect (ref), StartBlindedAnimation (ref)
        if FlashEffect.Flash(p155) and not p155.Duration then
            StartBlindedAnimation();
        end;
    end);
    SpectateController.ListenToSpectate:Connect(cancelFlash);
    require(ReplicatedStorage.Database.Components.GameState).ListenToState(function(p156, p157) -- Line: 1159
        -- upvalues: CreateVoxelSmoke (ref), CreateVoxelFire (ref)
        if p157 == "Buy Period" then
            CreateVoxelSmoke.DestroyAll();
            CreateVoxelFire.DestroyAll();
        end;
    end);
    DataController.CreateListener(LocalPlayer, "Inventory", function() -- Line: 1166
        -- upvalues: UpdateStatTrack (ref)
        debug.profilebegin("Inventory.DataListener.Inventory");
        UpdateStatTrack();
        debug.profileend();
    end);
    DataController.CreateListener(LocalPlayer, "Settings.Video.Presets.Ragdolls", function(p158) -- Line: 1173
        -- upvalues: Ragdoll (ref)
        Ragdoll.SetEnabled(p158 ~= false);
    end);
end;

return u1;