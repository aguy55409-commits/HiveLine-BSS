local RouteRecorder = {}
RouteRecorder.__index = RouteRecorder

function RouteRecorder.new(app)
    return setmetatable({
        app = app,
        _recording = false,
        _points = {}, -- CFrame list
        _conn = nil,
        _lastPos = nil,
        _onChange = nil,
    }, RouteRecorder)
end

function RouteRecorder:onChange(fn)
    self._onChange = fn
end

function RouteRecorder:_fire()
    if self._onChange then
        pcall(self._onChange, self:pointCount(), self._recording)
    end
    if self.app.routeVisual then
        self.app.routeVisual._lastKey = ""
    end
end

function RouteRecorder:isRecording()
    return self._recording == true
end

function RouteRecorder:pointCount()
    return #(self._points or {})
end

function RouteRecorder:getPoints()
    return self._points
end

function RouteRecorder:clear()
    self._points = {}
    self._lastPos = nil
    self:_fire()
end

function RouteRecorder:_capture(root)
    return root.CFrame
end

function RouteRecorder:addWaypoint()
    local root = self.app.player:root()
    if not root then
        return false
    end
    local cf = self:_capture(root)
    self._points[#self._points + 1] = cf
    self._lastPos = cf.Position
    self:_fire()
    return true
end

function RouteRecorder:start()
    self:stop()
    self._recording = true
    self._points = {}
    self._lastPos = nil
    self:addWaypoint()
    local minStuds = (self.app.config.routes and self.app.config.routes.recordMinStuds) or 5
    self._conn = self.app.services.RunService.Heartbeat:Connect(function()
        if self.app.isAlive and not self.app:isAlive() then
            self:stop()
            return
        end
        if not self._recording then
            return
        end
        local root = self.app.player:root()
        if not root then
            return
        end
        local cf = self:_capture(root)
        local pos = cf.Position
        if not self._lastPos or (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(self._lastPos.X, 0, self._lastPos.Z)).Magnitude >= minStuds then
            self._points[#self._points + 1] = cf
            self._lastPos = pos
            self:_fire()
        end
    end)
    self:_fire()
end

function RouteRecorder:stop()
    self._recording = false
    if self._conn then
        self._conn:Disconnect()
        self._conn = nil
    end
    self:_fire()
    return self._points
end

return RouteRecorder
