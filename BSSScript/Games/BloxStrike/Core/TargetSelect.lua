local TargetSelect = {}
local Visibility = nil

function TargetSelect.setVisibility(mod)
    Visibility = mod
end

function TargetSelect.partForName(character, name)
    if not character then
        return nil
    end
    if name == "Head" then
        return character:FindFirstChild("Head")
    end
    if name == "Torso" or name == "UpperTorso" then
        return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    end
    return character:FindFirstChild("HumanoidRootPart")
end

function TargetSelect.pickBest(app, opts)
    opts = opts or {}
    local cfg = opts.cfg or {}
    local fovDeg = opts.fovDeg or cfg.fov or 110
    local visibleOnly = opts.visibleOnly
    if visibleOnly == nil then
        visibleOnly = cfg.visibleOnly == true
    end
    local aimPartName = opts.aimPart or cfg.aimPart or "Head"
    local maxDistance = opts.maxDistance or cfg.maxDistance or 500
    local teamCheck = opts.teamCheck
    if teamCheck == nil then
        teamCheck = cfg.teamCheck ~= false
    end

    local CharacterUtil = app.import("Games/BloxStrike/Core/CharacterUtil.lua")
    local lp = app.localPlayer
    local cam = workspace.CurrentCamera
    local lpChar = lp and CharacterUtil.localCharacter(lp)
    if not cam or not lp or not lpChar then
        return nil, nil, nil
    end
    local AimSolve = app.import("Games/BloxStrike/Core/AimSolve.lua")
    local hrp = lpChar:FindFirstChild("HumanoidRootPart")
    local eye = AimSolve.eyeFromCharacter(hrp)
    local origin = AimSolve.fireOrigin(eye) or cam.CFrame.Position
    local look = cam.CFrame.LookVector
    local fovRad = math.rad(math.clamp(fovDeg, 1, 360))
    local bestPlr, bestPos, bestPart, bestAng = nil, nil, nil, math.huge
    local TeamCheck = app.teamCheck

    for _, plr in ipairs(app.services.Players:GetPlayers()) do
        local char = CharacterUtil.playerCharacter(plr)
        if plr ~= lp and TeamCheck.isEnemy(app, plr, teamCheck) and char and CharacterUtil.isEspTarget(char) then
                local part = TargetSelect.partForName(char, aimPartName)
                if part then
                    local pos = AimSolve.partWorldPos(part)
                    if (pos - origin).Magnitude > maxDistance then
                        continue
                    end
                    local dir = (pos - origin).Unit
                    local ang = math.acos(math.clamp(look:Dot(dir), -1, 1))
                    if ang <= fovRad * 0.5 then
                        if visibleOnly and Visibility then
                            if not Visibility.canSeePartFromCamera(lpChar, char, part) then
                                continue
                            end
                        end
                        if ang < bestAng then
                            bestAng = ang
                            bestPlr = plr
                            bestPos = pos
                            bestPart = part
                        end
                    end
                end
        end
    end
    return bestPlr, bestPos, bestPart
end

return TargetSelect