-- ReplicatedStorage.MovementV2.Client.CombatFrame
-- Decompiled with Potassium's decompiler.

local u1 = nil;

return table.freeze({
    Publish = function(p2: number, p3: number, p4: number, p5: number, p6: number, p7: vector?, p8: vector?, p9: boolean?) -- Line: 5, Name: Publish
        -- upvalues: u1 (ref)
        u1 = {
            Generation = p2,
            Command = p3,
            ViewTime = p4,
            ViewTick = p5,
            ViewFraction = p6,
            Velocity = p7,
            EyePosition = p8,
            OnGround = p9,
            At = os.clock()
        };
    end,

    CaptureVelocity = function() -- Line: 8, Name: CaptureVelocity
        -- upvalues: u1 (ref)
        if u1 and os.clock() - u1.At <= 0.25 then
            return u1.Velocity;
        end;

        return nil;
    end,

    CaptureEye = function() -- Line: 11, Name: CaptureEye
        -- upvalues: u1 (ref)
        if u1 and os.clock() - u1.At <= 0.25 then
            return u1.EyePosition;
        end;

        return nil;
    end,

    CaptureOnGround = function() -- Line: 14, Name: CaptureOnGround
        -- upvalues: u1 (ref)
        if u1 and os.clock() - u1.At <= 0.25 then
            return u1.OnGround;
        end;

        return nil;
    end,

    Clear = function() -- Line: 17, Name: Clear
        -- upvalues: u1 (ref)
        u1 = nil;
    end,

    Capture = function() -- Line: 20, Name: Capture
        -- upvalues: u1 (ref)
        local v10 = u1;

        if v10 and os.clock() - v10.At <= 0.25 then
            return v10.Generation, v10.Command, v10.ViewTime, v10.ViewTick, v10.ViewFraction;
        end;

        return nil, nil, nil, nil, nil;
    end
});