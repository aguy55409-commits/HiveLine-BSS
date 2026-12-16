local BloxStrikeApi = {}
BloxStrikeApi.__index = BloxStrikeApi

function BloxStrikeApi.new(services)
    return setmetatable({
        services = services,
        _rs = services.ReplicatedStorage,
        _fireAction = nil,
        _reloadAction = nil,
        _inventory = nil,
        _controlRemote = nil,
        _controlCodec = nil,
        _runtime = nil,
        _runtimeScanAt = 0,
    }, BloxStrikeApi)
end

function BloxStrikeApi:remotes()
    local nr = self._rs:FindFirstChild("NetworkRemotes")
    if not nr then
        return nil
    end
    return {
        shootWeapon = nr:FindFirstChild("Inventory") and nr.Inventory:FindFirstChild("ShootWeapon"),
        reloadWeapon = nr:FindFirstChild("Inventory") and nr.Inventory:FindFirstChild("ReloadWeapon"),
        clientBatch = nr:FindFirstChild("Behavior") and nr.Behavior:FindFirstChild("ClientBatch"),
    }
end

function BloxStrikeApi:movementRemotes()
    local mv = self._rs:FindFirstChild("MovementV2Remotes")
    if not mv then
        return nil
    end
    return {
        control = mv:FindFirstChild("Control"),
        trace = mv:FindFirstChild("Trace"),
        diagnostics = mv:FindFirstChild("Diagnostics"),
    }
end

function BloxStrikeApi:inventoryController()
    if self._inventory then
        return self._inventory
    end
    local ok, mod = pcall(function()
        return require(self._rs.Controllers.InventoryController)
    end)
    if ok then
        self._inventory = mod
    end
    return self._inventory
end

function BloxStrikeApi:fireAction()
    if self._fireAction then
        return self._fireAction
    end
    local ok, mod = pcall(function()
        return require(self._rs.Controllers.InputController.Actions.Fire)
    end)
    if ok then
        self._fireAction = mod
    end
    return self._fireAction
end

function BloxStrikeApi:reloadAction()
    if self._reloadAction then
        return self._reloadAction
    end
    local ok, mod = pcall(function()
        return require(self._rs.Controllers.InputController.Actions.Reload)
    end)
    if ok then
        self._reloadAction = mod
    end
    return self._reloadAction
end

function BloxStrikeApi:controlCodec()
    if self._controlCodec then
        return self._controlCodec
    end
    local mv = self._rs:FindFirstChild("MovementV2")
    if not mv then
        return nil
    end
    local ok, mod = pcall(function()
        return require(mv.ControlCodec)
    end)
    if ok then
        self._controlCodec = mod
    end
    return self._controlCodec
end

function BloxStrikeApi:findMovementRuntime()
    local now = os.clock()
    if self._runtime and now - self._runtimeScanAt < 2 then
        return self._runtime
    end
    self._runtimeScanAt = now
    if type(getgc) ~= "function" then
        return self._runtime
    end
    local ok, found = pcall(function()
        for _, t in ipairs(getgc(true)) do
            if type(t) == "table" then
                local ch = rawget(t, "_channels")
                local map = rawget(t, "_mapping")
                if type(ch) == "table" and type(map) == "table" and rawget(ch, "Control") then
                    return t
                end
            end
        end
        return nil
    end)
    if ok and type(found) == "table" then
        self._runtime = found
        local ch = found._channels
        self._controlRemote = ch and ch.Control
    end
    return self._runtime
end

function BloxStrikeApi:equippedWeapon()
    local ic = self:inventoryController()
    if not ic or not ic.getCurrentEquipped then
        return nil
    end
    local eq = ic.getCurrentEquipped()
    if eq and eq.Properties and eq.Properties.Class == "Weapon" then
        return eq
    end
    return nil
end

return BloxStrikeApi