local PromoCodes = {}
PromoCodes.__index = PromoCodes

-- Common BSS codes (many may be expired — server ignores invalid ones).
PromoCodes.DEFAULT_LIST = {
    "777",
    "BeesBuzz123",
    "ClubBean",
    "38217",
    "Bopmaster",
    "Connoisseur",
    "Crawlers",
    "Nectar",
    "Roof",
    "Wax",
    "ThreeBeeVee",
}

function PromoCodes.new(app)
    return setmetatable({
        app = app,
        _redeeming = false,
    }, PromoCodes)
end

function PromoCodes:parseCustomList(raw)
    local out = {}
    if type(raw) ~= "string" or raw:gsub("%s", "") == "" then
        return out
    end
    for piece in string.gmatch(raw, "[^,;]+") do
        local code = piece:gsub("^%s+", ""):gsub("%s+$", "")
        if code ~= "" then
            out[#out + 1] = code
        end
    end
    return out
end

function PromoCodes:redeemOne(code)
    return self.app.gameApi:redeemPromoCode(code)
end

function PromoCodes:redeemList(codes, delaySec, onProgress)
    if self._redeeming then
        return false, "busy"
    end
    self._redeeming = true
    delaySec = delaySec or 0.55

    task.spawn(function()
        local okCount = 0
        for i, code in ipairs(codes) do
            if onProgress then
                pcall(onProgress, code, i, #codes)
            end
            if self.app.gameApi:redeemPromoCode(code) then
                okCount += 1
            end
            task.wait(delaySec)
        end
        self._redeeming = false
        local lib = self.app.ui and self.app.ui.library
        if lib then
            lib:Notify(
                string.format("Promo pass done (%d/%d fired)", okCount, #codes),
                4
            )
        end
    end)
    return true
end

function PromoCodes:redeemAllConfigured()
    local cfg = self.app.config.promoCodes or {}
    local list = {}
    local seen = {}
    local function add(code)
        local key = string.lower(code)
        if not seen[key] then
            seen[key] = true
            list[#list + 1] = code
        end
    end

    if cfg.useDefaultList ~= false then
        for _, code in ipairs(PromoCodes.DEFAULT_LIST) do
            add(code)
        end
    end
    for _, code in ipairs(self:parseCustomList(cfg.extraCodes or "")) do
        add(code)
    end

    if #list == 0 then
        return false, "empty"
    end
    return self:redeemList(list, cfg.redeemDelay or 0.55)
end

function PromoCodes:maybeAutoRedeem()
    local cfg = self.app.config.promoCodes
    if not cfg or not cfg.autoOnLoad then
        return
    end
    task.delay(cfg.autoDelay or 4, function()
        if self.app.ui and self.app.ui.library and self.app.ui.library.Unloaded then
            return
        end
        self:redeemAllConfigured()
    end)
end

return PromoCodes