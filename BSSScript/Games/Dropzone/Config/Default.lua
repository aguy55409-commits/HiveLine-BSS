return {
    qol = {
        antiAfk = true,
        antiAfkInterval = 60,
    },
    lootEsp = {
        enabled = true,
        maxDistance = 250,
        showName = true,
        showIcon = true,
        showDistance = true,
        maxLabels = 40,
        refreshSec = 3, -- loot list + tags refresh interval (not per-frame)
        categories = {
            Weapon = true,
            Heal = true,
            Ammo = true,
            Attachment = true,
            Helmet = true,
            Vest = true,
            Backpack = true,
            Throwable = true,
            Boost = true,
            Fuel = true,
            Other = true,
        },
    },
    playerEsp = {
        enabled = true,
        maxDistance = 2500,
        -- tags (off — chams only)
        showTags = false,
        showName = false,
        showDistance = false,
        showHealth = false,
        showWeapon = false,
        showTeam = false,
        textSize = 12,
        tagTransparency = 20,
        -- filters
        showBots = true,
        hideTeammates = true,
        -- colors
        teamColor = true,
        colorPreset = "Red",
        -- geometry off — chams only
        box = false,
        boxStyle = "Full",
        boxThickness = 1.5,
        skeleton = false,
        skeletonThickness = 1.5,
        tracers = false,
        tracerFrom = "Bottom",
        tracerThickness = 1.2,
        healthBar = false,
        chams = true,
        chamsTransparency = 45,
        drawTransparency = 0,
        maxLabels = 100,
        refreshSec = 3, -- chams roster rescan (chams-only mode)
        refreshHz = 60, -- legacy draw overlay mode if enabled
    },
    combat = {
        killFeed = true,
        damageLog = true,
        maxFeed = 8,
        aimlock = false,
        aimKey = "E",
        aimKeyMode = "Hold", -- Hold | Toggle
        aimFov = 120,
        aimSmooth = 0, -- 0 = hard lock, 1 = max smooth
        aimPart = "Head",
        aimShowFov = true,
        aimTeamCheck = true,
        aimVisibleOnly = true,
        aimSticky = false,
        silentAim = false,
        silentFov = 120,
        silentSticky = false,
        silentWhileFiring = true,
        silentVisibleOnly = false,
        silentShowFov = true,
        silentPart = "Head",
        silentBallistics = true,
        silentRaycast = false,
    },
    viewmodel = {
        enabled = true,
        keepApplied = true,
        refreshSec = 0.75,
        skinToneIndex = 1, -- 0 = leave, 1..n = CosmeticConfig.SkinTones
        outfitLabel = "Default (none)",
        -- materials: "Default" = don't touch
        handMaterial = "Default",
        handColor = "Default",
        handTransparency = 0, -- 0 solid .. 100 invisible
        weaponMaterial = "Default",
        weaponColor = "Default",
        weaponTransparency = 0,
        stripSurfaces = true, -- remove SurfaceAppearance so Material/Color show
    },
    visual = {
        honeyTheme = false,
    },
    lunge = {
        enabled = true,
        key = "V",
        speed = 100,
        durationMs = 100,
        cooldownSec = 5,
        showCooldown = true,
    },
}
