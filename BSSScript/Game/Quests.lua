--[[ BSS quests: ClientStatCache.Active + Quests.Quests defs + live pollen progress. ]]

local Quests = {}
Quests.__index = Quests

local POLLEN_COLOR_FIELDS = {
    Red = { "Mushroom Field", "Strawberry Field", "Rose Field", "Pepper Patch" },
    Blue = { "Blue Flower Field", "Bamboo Field", "Pine Tree Forest", "Cactus Field" },
    White = { "Sunflower Field", "Dandelion Field", "Spider Field", "Clover Field", "Mountain Top Field" },
}

local FIELD_ALIASES = {
    ["sunflower"] = "Sunflower Field",
    ["dandelion"] = "Dandelion Field",
    ["mushroom"] = "Mushroom Field",
    ["blue flower"] = "Blue Flower Field",
    ["clover"] = "Clover Field",
    ["strawberry"] = "Strawberry Field",
    ["spider"] = "Spider Field",
    ["bamboo"] = "Bamboo Field",
    ["pineapple"] = "Pineapple Patch",
    ["cactus"] = "Cactus Field",
    ["pumpkin"] = "Pumpkin Patch",
    ["mountain top"] = "Mountain Top Field",
    ["rose"] = "Rose Field",
    ["pepper"] = "Pepper Patch",
    ["coconut"] = "Coconut Field",
    ["stump"] = "Stump Field",
    ["pine tree"] = "Pine Tree Forest",
}

function Quests.new(services)
    return setmetatable({
        services = services,
        _last = {},
        _lastAt = 0,
        _statCache = nil,
    }, Quests)
end

function Quests:_questFolder()
    local rs = self.services.ReplicatedStorage
    local root = rs:FindFirstChild("Quests")
    return root and root:FindFirstChild("Quests")
end

function Quests:_clientStats()
    local ok, mod = pcall(function()
        return require(self.services.ReplicatedStorage.ClientStatCache)
    end)
    if not ok or not mod or type(mod.Get) ~= "function" then
        return nil
    end
    local okG, st = pcall(function()
        return mod:Get()
    end)
    if okG then
        return st
    end
    return nil
end

function Quests:_loadDef(name)
    local folder = self:_questFolder()
    if not folder or not name then
        return nil
    end
    local mod = folder:FindFirstChild(name)
    if not mod or not mod:IsA("ModuleScript") then
        return nil
    end
    local ok, def = pcall(require, mod)
    if ok then
        return def
    end
    return nil
end

function Quests:_fieldFromTask(task)
    if type(task) ~= "table" then
        return nil
    end
    if type(task.Zone) == "string" and task.Zone ~= "" then
        return task.Zone
    end
    if type(task.Field) == "string" then
        return task.Field
    end
    if type(task.Color) == "string" and POLLEN_COLOR_FIELDS[task.Color] then
        return POLLEN_COLOR_FIELDS[task.Color][1]
    end
    local desc = type(task.Description) == "string" and string.lower(task.Description) or ""
    for key, field in pairs(FIELD_ALIASES) do
        if desc:find(key, 1, true) then
            return field
        end
    end
    return nil
end

function Quests:_numFrom(tbl, keys)
    if type(tbl) ~= "table" then
        return nil
    end
    for _, key in ipairs(keys) do
        local v = tbl[key]
        if type(v) == "number" then
            return v
        end
    end
    return nil
end

function Quests:readPollenStat(color)
    local st = self:_clientStats() or {}
    local totals = type(st.Totals) == "table" and st.Totals or st
    local player = self.services.Players.LocalPlayer
    local core = player and player:FindFirstChild("CoreStats")

    local function coreNum(name)
        local v = core and core:FindFirstChild(name)
        if v and (v:IsA("NumberValue") or v:IsA("IntValue") or v:IsA("DoubleConstrainedValue")) then
            return v.Value
        end
        return nil
    end

    if not color or color == "" then
        return self:_numFrom(totals, { "Pollen", "TotalPollen", "pollen" })
            or self:_numFrom(st, { "Pollen", "TotalPollen" })
            or coreNum("Pollen")
            or 0
    end

    local c = tostring(color)
    local keys = {
        c .. " Pollen",
        c .. "Pollen",
        c .. "_Pollen",
        "Pollen" .. c,
        c,
    }
    return self:_numFrom(totals, keys) or self:_numFrom(st, keys) or 0
end

function Quests:readHoneyStat()
    local st = self:_clientStats() or {}
    local totals = type(st.Totals) == "table" and st.Totals or st
    local player = self.services.Players.LocalPlayer
    local core = player and player:FindFirstChild("CoreStats")
    local honey = core and core:FindFirstChild("Honey")
    return self:_numFrom(totals, { "Honey", "honey" })
        or self:_numFrom(st, { "Honey" })
        or (honey and honey.Value)
        or 0
end

function Quests:_progressForTask(task, startValue)
    local amount = tonumber(task.Amount) or 0
    local start = tonumber(startValue) or 0
    local current = 0
    local t = task.Type

    if t == "Collect Pollen" or t == "Collect Goo" then
        current = self:readPollenStat(task.Color)
    elseif t == "Make Honey" or t == "Convert Pollen" then
        current = self:readHoneyStat()
    elseif t == "Defeat Monsters" then
        -- StartValues often track kills baseline; without kill counters show unknown
        current = start
    else
        current = start
    end

    local gained = math.max(0, current - start)
    local remaining = math.max(0, amount - gained)
    local ratio = amount > 0 and math.clamp(gained / amount, 0, 1) or 0
    local done = amount > 0 and gained >= amount
    return {
        current = current,
        start = start,
        gained = gained,
        amount = amount,
        remaining = remaining,
        ratio = ratio,
        done = done,
    }
end

function Quests:refresh(force)
    local now = os.clock()
    if not force and now - self._lastAt < 1.2 then
        return self._last
    end
    self._lastAt = now

    local list = {}
    local st = self:_clientStats()
    local active = st and st.Quests and st.Quests.Active
    if type(active) ~= "table" then
        self._last = list
        return list
    end

    for slot, state in pairs(active) do
        local name = state.Name
        local def = self:_loadDef(name)
        local entry = {
            slot = slot,
            name = name,
            tasks = {},
            field = nil,
            done = true,
        }
        if def and type(def.Tasks) == "table" then
            for i, task in ipairs(def.Tasks) do
                local field = self:_fieldFromTask(task)
                local prog = self:_progressForTask(task, state.StartValues and state.StartValues[i])
                local row = {
                    index = i,
                    type = task.Type,
                    description = task.Description,
                    amount = task.Amount,
                    color = task.Color,
                    zone = task.Zone,
                    field = field,
                    start = prog.start,
                    gained = prog.gained,
                    remaining = prog.remaining,
                    ratio = prog.ratio,
                    done = prog.done,
                }
                entry.tasks[#entry.tasks + 1] = row
                if not entry.field and field and not prog.done then
                    entry.field = field
                end
                if not prog.done then
                    entry.done = false
                end
            end
            if not entry.field then
                for _, task in ipairs(entry.tasks) do
                    if task.field then
                        entry.field = task.field
                        break
                    end
                end
            end
        else
            entry.tasks[1] = { description = "Active (no local def)", type = "?", done = false, ratio = 0 }
            entry.done = false
        end
        list[#list + 1] = entry
    end

    table.sort(list, function(a, b)
        return tonumber(a.slot) < tonumber(b.slot)
    end)

    self._last = list
    return list
end

function Quests:bestFieldHint(_fieldZones)
    local quests = self:refresh(true)
    local votes = {}
    for _, q in ipairs(quests) do
        for _, task in ipairs(q.tasks) do
            if task.field and not task.done and (task.type == "Collect Pollen" or task.type == nil) then
                votes[task.field] = (votes[task.field] or 0) + 2
            elseif task.field and not task.done then
                votes[task.field] = (votes[task.field] or 0) + 1
            end
        end
        if q.field and not q.done then
            votes[q.field] = (votes[q.field] or 0) + 1
        end
    end
    local best, n = nil, 0
    for field, c in pairs(votes) do
        if c > n then
            best, n = field, c
        end
    end
    return best, quests
end

local function fmtNum(n)
    n = tonumber(n) or 0
    if n >= 1e9 then
        return string.format("%.2fB", n / 1e9)
    end
    if n >= 1e6 then
        return string.format("%.2fM", n / 1e6)
    end
    if n >= 1e3 then
        return string.format("%.1fk", n / 1e3)
    end
    return string.format("%.0f", n)
end

function Quests:summaries()
    local quests = self:refresh(true)
    local lines = {}
    for _, q in ipairs(quests) do
        local task = nil
        for _, t in ipairs(q.tasks) do
            if not t.done then
                task = t
                break
            end
        end
        task = task or q.tasks[1]
        local pct = task and math.floor((task.ratio or 0) * 100) or 0
        local prog = ""
        if task and task.amount and task.amount > 0 then
            prog = string.format(" %s/%s (%d%%)", fmtNum(task.gained), fmtNum(task.amount), pct)
        end
        local hint = (task and task.field) or q.field
        local desc = (task and task.description) or ""
        local line = string.format("[%s] %s%s", tostring(q.slot), q.name, prog)
        if desc ~= "" then
            line = line .. " — " .. desc
        end
        if hint then
            line = line .. " → " .. hint
        end
        if q.done then
            line = line .. " [DONE]"
        end
        lines[#lines + 1] = line:sub(1, 140)
    end
    if #lines == 0 then
        lines[1] = "No active quests in ClientStatCache."
    end
    return lines, quests
end

return Quests