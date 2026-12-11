local ConfigStore = {}
ConfigStore.__index = ConfigStore

local function deepClone(tbl)
    if type(tbl) ~= "table" then
        return tbl
    end
    local out = {}
    for k, v in pairs(tbl) do
        out[k] = deepClone(v)
    end
    return out
end

local function deepMerge(base, patch)
    if type(patch) ~= "table" then
        return patch
    end
    local out = type(base) == "table" and deepClone(base) or {}
    for k, v in pairs(patch) do
        if type(v) == "table" and type(out[k]) == "table" then
            out[k] = deepMerge(out[k], v)
        else
            out[k] = v
        end
    end
    return out
end

local IGNORE = {
    MenuKeybind = true,
    HideMenuKeybind = true,
    SaveManager_ConfigName = true,
    SaveManager_ConfigList = true,
    HiveLine_ConfigName = true,
    HiveLine_ConfigList = true,
    ThemeManager_ThemeList = true,
    ThemeManager_CustomThemeList = true,
    ThemeManager_CustomThemeName = true,
}

function ConfigStore.new(folder)
    return setmetatable({
        folder = folder or "HiveLine/settings",
        autoloadFile = (folder or "HiveLine/settings") .. "/autoload.txt",
    }, ConfigStore)
end

function ConfigStore:hasFilesystem()
    return isfolder and makefolder and writefile and readfile and isfile
end

function ConfigStore:ensure()
    if not self:hasFilesystem() then
        return false, "writefile/isfolder not available in this executor"
    end
    if not isfolder("HiveLine") then
        makefolder("HiveLine")
    end
    if not isfolder(self.folder) then
        makefolder(self.folder)
    end
    return true
end

function ConfigStore:filePath(name)
    return self.folder .. "/" .. name .. ".json"
end

function ConfigStore:list()
    local ok, err = self:ensure()
    if not ok then
        return {}, err
    end
    local names = {}
    if listfiles then
        for _, path in ipairs(listfiles(self.folder)) do
            local base = path:match("([^/\\]+)%.json$")
            if base and base ~= "" then
                names[#names + 1] = base
            end
        end
    end
    table.sort(names)
    return names, nil
end

function ConfigStore:snapshot()
    local data = { version = 1, toggles = {}, options = {} }
    local Toggles = getgenv().Toggles
    local Options = getgenv().Options
    if Toggles then
        for idx, toggle in pairs(Toggles) do
            if not IGNORE[idx] and toggle and toggle.Type == "Toggle" then
                data.toggles[idx] = toggle.Value == true
            end
        end
    end
    if Options then
        for idx, option in pairs(Options) do
            if not IGNORE[idx] and option and option.Type then
                if option.Type == "Slider" or option.Type == "Dropdown" or option.Type == "Input" then
                    data.options[idx] = option.Value
                end
            end
        end
    end
    return data
end

function ConfigStore:save(name)
    if type(name) ~= "string" or name:gsub("%s", "") == "" then
        return false, "empty name"
    end
    name = name:gsub("[^%w_%-]", "")
    if name == "" then
        return false, "invalid name"
    end
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local encodedOk, encoded = pcall(function()
        return self:_encode(self:snapshot())
    end)
    if not encodedOk or type(encoded) ~= "string" then
        return false, "encode failed"
    end
    writefile(self:filePath(name), encoded)
    return true
end

function ConfigStore:_encode(tbl)
    local http = game:GetService("HttpService")
    return http:JSONEncode(tbl)
end

function ConfigStore:_decode(raw)
    local http = game:GetService("HttpService")
    return http:JSONDecode(raw)
end

function ConfigStore:load(name, afterApply)
    if type(name) ~= "string" or name == "" then
        return false, "no config selected"
    end
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local path = self:filePath(name)
    if not isfile(path) then
        return false, "file missing: " .. path
    end
    local raw = readfile(path)
    local decodeOk, data = pcall(function()
        return self:_decode(raw)
    end)
    if not decodeOk or type(data) ~= "table" then
        return false, "decode failed"
    end

    local Toggles = getgenv().Toggles
    local Options = getgenv().Options

    for idx, val in pairs(data.toggles or {}) do
        local t = Toggles and Toggles[idx]
        if t and type(val) == "boolean" then
            t:SetValue(val)
        end
    end
    for idx, val in pairs(data.options or {}) do
        local o = Options and Options[idx]
        if o and val ~= nil then
            pcall(function()
                o:SetValue(val)
            end)
        end
    end

    if afterApply then
        task.defer(afterApply)
    end
    return true
end

function ConfigStore:setAutoload(name)
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    writefile(self.autoloadFile, name)
    return true
end

function ConfigStore:getAutoload()
    if not self:hasFilesystem() or not isfile(self.autoloadFile) then
        return nil
    end
    local name = readfile(self.autoloadFile)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    return name
end

function ConfigStore:loadAutoload(afterApply)
    local name = self:getAutoload()
    if not name then
        return false, "no autoload"
    end
    return self:load(name, afterApply)
end

function ConfigStore:packAutosaveName(packId)
    local slug = tostring(packId or "default"):gsub("[^%w_%-]", ""):lower()
    if slug == "" then
        slug = "default"
    end
    return slug .. "_autosave"
end

function ConfigStore:sanitizePackConfig(cfg)
    if type(cfg) ~= "table" then
        return cfg
    end
    local copy = deepClone(cfg)
    if type(copy.viewmodel) == "table" then
        copy.viewmodel._handTActive = nil
        copy.viewmodel._weapTActive = nil
    end
    return copy
end

function ConfigStore:savePackConfig(packId, configTable)
    local name = self:packAutosaveName(packId)
    local ok, err = self:ensure()
    if not ok then
        return false, err
    end
    local payload = {
        version = 1,
        pack = packId,
        savedAt = os.time(),
        config = self:sanitizePackConfig(configTable),
    }
    local encodedOk, encoded = pcall(function()
        return self:_encode(payload)
    end)
    if not encodedOk or type(encoded) ~= "string" then
        return false, "encode failed"
    end
    writefile(self:filePath(name), encoded)
    return true
end

function ConfigStore:loadPackInto(packId, defaults)
    local merged = deepClone(defaults or {})
    local ok, err = self:ensure()
    if not ok then
        return merged, err
    end
    local path = self:filePath(self:packAutosaveName(packId))
    if not isfile(path) then
        return merged, nil
    end
    local decodeOk, data = pcall(function()
        return self:_decode(readfile(path))
    end)
    if decodeOk and type(data) == "table" and type(data.config) == "table" then
        merged = deepMerge(merged, data.config)
    end
    return merged, nil
end

return ConfigStore