stageMode = 'normal'
allowRuntimeSwitch = true
showCollisions = false
countdownBlocked = true
fireDefaultY = 800

worldWidth = 17240
camLimitLeft = 0
camLimitRight = 17240

rampStartX = 189
rampEndX = 240
rampStartY = 232
rampEndY = 215
platformEndX = 582

descentStartX = 1522
descentLength = 154
descentStartY = 148
descentEndY = 180

descent2StartX = descentStartX + 194
descent2Length = 154
descent2StartY = descentEndY
descent2EndY = 250

col14X = 1980
col14Y = 215
col16X = 2123
col16Y = 245

descent3StartX = 2051
descent3Length = 119
descent3StartY = 212
descent3EndY = col16Y

curveRadius = 117
curveArcDeg = 70
curveSegments = 26
curveX = 2437
curveStartX = math.floor(curveX + curveRadius * math.sin(math.rad(curveArcDeg)) + 0.5)
curveCenterY = col16Y - curveRadius

col18X, col18Y = 2665, 180
col19X, col19Y = 2867, 180
col20X, col20Y = 3007, 119
col21X, col21Y = 3257, 176

descent4StartX = col21X + 80
descent4Length = 120
descent4StartY = col21Y
descent4EndY = 240

col23X = descent4StartX + descent4Length
col23Y = 243
col23Width = 340

loopX = 1666
loopGroundY = 179
loopScale = 0.497
loopRadius = 200 * loopScale
loopThickness = 16
loopCenterY = loopGroundY - loopRadius

groundDepth = 192
killFloorY = 3000

islandX = 0
islandY = -123

ringsFile = 'data/rings_angelisland.txt'
ringImagePaths = {'angelstage/rings', 'rings'}
ringIdleFps = 12
ringEffectFps = 24
ringScale = 1
ringSpawnRange = 1500
ringDespawnRange = 2200
ringSpawnsPerFrame = 2

fakerX = 3571
fakerY = 148
cutsceneTriggerX = 3497
musicPitchDropTime = 3
cameraDriftX = 90
cameraDriftTime = 3
lookToSongDelay = 2
normalCameraSpeed = 120

lockFlags = {'cantakeinputs', 'canmove', 'canjump', 'canroll'}
hideTailsOnSongStart = true
bfPosX = nil
bfPosY = nil
bfOffset = {-17, -45}
dadOffset = {0, 0}
debugPositions = false

bgFps = 12
bgMinZoom = 0.7
bgLockY = true
bgMode = 'inverted'

bgLayersNormal = {
    {animated = true, anim = 'aizIdle', order = 1, scale = 0.1, x = 0, y = 200, scrollX = 0.00, scrollY = 0.00, drift = 0},
    {animated = true, anim = 'aizIdle', order = 2, scale = 1, x = 0, y = 120, scrollX = 0.04, scrollY = 0.02, drift = -8},
    {animated = false, order = 3, scale = 1, x = 0, y = 235, scrollX = 0.12, scrollY = 0.05, drift = 0},
    {animated = false, order = 4, scale = 1, x = 0, y = 266, scrollX = 0.25, scrollY = 0.10, drift = 0},
    {animated = false, order = 5, scale = 1, x = 0, y = islandY, scrollX = 0.45, scrollY = 0.20, drift = 0},
    {animated = false, order = 6, scale = 1, x = 0, y = islandY, scrollX = 0.70, scrollY = 0.35, drift = 0}
}

bgLayersInverted = {
    {animated = true, anim = 'aizIdle', order = 6, scale = 1, x = 0, y = 215, scrollX = 0.60, scrollY = 0.35, drift = 0},
    {animated = true, anim = 'aizIdle', order = 5, scale = 1, x = 0, y = 220, scrollX = 0.45, scrollY = 0.20, drift = 0},
    {animated = false, order = 4, scale = 1, x = 0, y = 220, scrollX = 0.42, scrollY = 0.10, drift = 0},
    {animated = false, order = 3, scale = 1, x = 0, y = 220, scrollX = 0.37, scrollY = 0.05, drift = 0},
    {animated = false, order = 2, scale = 1, x = 0, y = 220, scrollX = 0.30, scrollY = 0.02, drift = 0},
    {animated = false, order = 1, scale = 1, x = 0, y = 223, scrollX = 0.29, scrollY = 0.00, drift = 0}
}

bgLayersFire = {
    {source = 6, flipY = true, animated = true, anim = 'idle', order = 9, scale = 1, x = 0, y = 190, scrollX = 0.60, scrollY = 0.35, drift = 0},
    {source = 7, flipY = true, animated = true, anim = 'idle', order = 8, scale = 1, x = 0, y = 190, scrollX = 0.54, scrollY = 0.30, drift = 0},
    {source = 8, flipY = true, animated = true, anim = 'idle', order = 7, scale = 1, x = 0, y = 190, scrollX = 0.48, scrollY = 0.25, drift = 0},
    {animated = true, anim = 'idle', order = 6, scale = 1, x = 0, y = 420, scrollX = 0.42, scrollY = 0.20, drift = 0},
    {animated = true, anim = 'idle', order = 5, scale = 1, x = 0, y = 433, scrollX = 0.36, scrollY = 0.15, drift = 0},
    {animated = true, anim = 'idle', order = 4, scale = 1, x = 0, y = -4, scrollX = 0.30, scrollY = 0.10, drift = 0},
    {animated = true, anim = 'idle', order = 3, scale = 1, x = 0, y = -4, scrollX = 0.22, scrollY = 0.06, drift = 0},
    {animated = true, anim = 'idle', order = 2, scale = 1, x = 0, y = -4, scrollX = 0.14, scrollY = 0.03, drift = 0},
    {animated = true, anim = 'idle', order = 1, scale = 0.6, x = 0, y = 114, scrollX = 0.06, scrollY = 0.00, drift = 0}
}

bgLayers = {}
bgPrefixes = {}
bgInverted = true
islandImage = ''
islandAnim = ''
bgState = {}
bgTags = {}

collisionsVisible = showCollisions
blockTags = {}
debugTags = {}

pieces = {}
heights = {}
angles = {}
walls = {}

ringData = {}
ringImage = nil
ringW = 16
ringH = 16

cutState = 'waiting'
cutClock = 0
pitchTime = 0
pitchDone = false
camDone = false
fakerFinalY = 0

forced = false
forcedBfX = nil
forcedBfY = nil
forcedDadX = 0
forcedDadY = 0

function onCreate()
    setStageMode(stageMode)
    createBackgrounds()
    createIsland()

    makeAnimatedLuaSprite('fire', 'fire', 3300, fireDefaultY)
    if not checkFileExists('images/fire.png') then
        makeAnimatedLuaSprite('fire', 'angelstage/fire', 3300, fireDefaultY)
    end
    addAnimationByPrefix('fire', 'fireloop', 'fireloop', 24, true)
    playAnim('fire', 'fireloop', true)
    setScrollFactor('fire', 1, 1)
    scaleObject('fire', 1.5, 1.5)
    setProperty('fire.antialiasing', false)
    setProperty('fire.alpha', 0)
    addLuaSprite('fire', true)

    buildTerrain()
    buildBlocks()
    buildTerrainDebug()

    makeAnimatedLuaSprite('sonicFaker', 'characters/sonicFaker', fakerX, 0)
    addAnimationByPrefix('sonicFaker', 'idle', 'idle', 24, true)
    addAnimationByPrefix('sonicFaker', 'look', 'look', 24, false)
    playAnim('sonicFaker', 'idle', true)
    setProperty('sonicFaker.antialiasing', false)
    fakerFinalY = fakerY
    setProperty('sonicFaker.y', fakerFinalY)
    addLuaSprite('sonicFaker', false)

    createRings()
end

function onStartCountdown()
    if countdownBlocked then
        return Function_Stop
    end
    return Function_Continue
end

function onCreatePost()
    setProperty('dadGroup.x', fakerX)
    setProperty('dadGroup.y', fakerFinalY)
    setProperty('dad.visible', false)
    setProperty('boyfriend.visible', false)

    setProperty('cameraSpeed', normalCameraSpeed)

    setProperty('scoreTxt.alpha', 0)
    setProperty('botplayTxt.visible', false)
    setProperty('healthBar.alpha', 0)
    setProperty('healthBar.bg.alpha', 0)
    setProperty('showRating', false)
    setProperty('showComboNum', false)
    setProperty('iconP1.alpha', 0)
    setProperty('iconP2.alpha', 0)

    setOnScripts('levelCamXLimitLeft', camLimitLeft)
    setOnScripts('levelCamXLimitRight', camLimitRight)
    setOnScripts('cutsceneActive', false)

    runHaxeCode([[
        FlxG.worldBounds.set(0, -400, 17240, 3400);
        try { FlxG.camera.pixelPerfectRender = true; } catch (e:Dynamic) {}
    ]])

    playMusic('angelisland', 1, true)
end

function onUpdate(elapsed)
    updateBackgrounds(elapsed)
    updateRings()
    updateCutscene(elapsed)

    if getPropertyFromClass('flixel.FlxG', 'keys.justPressed.F2') then
        collisionsVisible = not collisionsVisible
        for i = 1, #blockTags do
            setProperty(blockTags[i] .. '.alpha', collisionsVisible and 0.6 or 0)
        end
        for i = 1, #debugTags do
            setProperty(debugTags[i] .. '.alpha', collisionsVisible and 0.8 or 0)
        end
    end

    if allowRuntimeSwitch and getPropertyFromClass('flixel.FlxG', 'keys.justPressed.F3') then
        switchStageMode()
    end
end

function onUpdatePost(elapsed)
    applyForcedPositions()
end

function onEvent(name, value1, value2)
    if name == 'Change Character' then
        applyForcedPositions()
    end
end

function onTweenCompleted(tag)
    if tag == 'fakerCamDrift' then
        camDone = true
    end
end

function onTimerCompleted(tag)
    if tag == 'fakerStartSong' and cutState == 'looking' then
        startSongNow()
    elseif tag == 'fakerDebug' then
        debugPrint('[Faker] 1s later: tails ' .. tostring(getProperty('tails.x')) .. ',' .. tostring(getProperty('tails.y')) .. ' | boyfriend ' .. tostring(getProperty('boyfriend.x')) .. ',' .. tostring(getProperty('boyfriend.y')))
    end
end

function onStepHit()
    if curStep == 536 then
        if luaSpriteExists('fire') then
            setProperty('fire.alpha', 1)
            playAnim('fire', 'fireloop', true)
        end
    elseif curStep == 537 then
        doTweenY('fireUp', 'fire', -10, 0.2, 'quadOut')
    elseif curStep == 543 then
        switchStageMode()
        doTweenY('fireDown', 'fire', 1500, 0.9, 'quadInOut')
    end
end

function onDestroy()
    runHaxeCode([[
        try {
            var f = game.variables.get('fakerLockFn');
            if (f != null) FlxG.signals.postUpdate.remove(f);
        } catch (e:Dynamic) {}
    ]])
end

function setStageMode(mode)
    if mode ~= 'fire' then
        mode = 'normal'
    end
    stageMode = mode

    if mode == 'fire' then
        bgLayers = bgLayersFire
        bgPrefixes = {'angelstage/fireBG/bg', 'angelstage/fireBG/bg/bg'}
        bgInverted = true
        islandImage = 'angelstage/AngelIslandFire'
        islandAnim = 'fireIdle'
    else
        bgPrefixes = {'angelstage/bg', 'angelstage/bg/bg'}
        islandImage = 'angelstage/AngelIslandAct'
        islandAnim = 'aizIdle'
        if bgMode == 'inverted' then
            bgLayers = bgLayersInverted
            bgInverted = true
        else
            bgLayers = bgLayersNormal
            bgInverted = false
        end
    end
end

function switchStageMode()
    for i, tags in pairs(bgTags) do
        for j = 1, #tags do
            removeLuaSprite(tags[j], true)
        end
    end
    bgTags = {}
    bgState = {}

    if luaSpriteExists('AgenIsland') then
        removeLuaSprite('AgenIsland', true)
    end

    if stageMode == 'fire' then
        setStageMode('normal')
    else
        setStageMode('fire')
    end

    createBackgrounds()
    createIsland()
    debugPrint('[Stage] mode switched to: ' .. stageMode)
end

function findBgImage(i)
    for p = 1, #bgPrefixes do
        if checkFileExists('images/' .. bgPrefixes[p] .. i .. '.png') then
            return bgPrefixes[p] .. i
        end
    end
    return nil
end

function makeBgSprite(tag, image, layer, scrollX, scrollY)
    if layer.animated then
        makeAnimatedLuaSprite(tag, image, layer.x, layer.y)
        addAnimationByPrefix(tag, layer.anim, layer.anim, bgFps, true)
        playAnim(tag, layer.anim, true)
    else
        makeLuaSprite(tag, image, layer.x, layer.y)
    end
    scaleObject(tag, layer.scale, layer.scale)
    if layer.flipY then
        setProperty(tag .. '.flipY', true)
    end
    setScrollFactor(tag, scrollX, scrollY)
    setProperty(tag .. '.antialiasing', false)
    addLuaSprite(tag, false)
end

function createBackgrounds()
    local count = #bgLayers

    for n = 1, count do
        local i = n
        if bgInverted then
            i = count + 1 - n
        end

        local layer = bgLayers[i]
        local scrollX = layer.scrollX
        local scrollY = layer.scrollY
        if bgLockY then
            scrollY = 0
        end

        local image = findBgImage(layer.source or i)

        if image == nil then
            debugPrint('[Stage] image not found for bg' .. i .. ' (' .. stageMode .. ')')
        else
            local tag = 'bg' .. i
            local tags = {tag}
            makeBgSprite(tag, image, layer, scrollX, scrollY)
            bgTags[i] = tags

            local width = math.floor(getProperty(tag .. '.width'))
            if width > 0 then
                local copies = math.ceil((1280 / bgMinZoom) / width) + 1
                for k = 2, copies do
                    local copyTag = tag .. '_t' .. k
                    makeBgSprite(copyTag, image, layer, scrollX, scrollY)
                    table.insert(tags, copyTag)
                end
                bgState[i] = {tags = tags, width = width, offset = 0, scrollX = scrollX}
            end
        end
    end

    local list = {}
    for i = 1, count do
        if bgTags[i] then
            table.insert(list, {i = i, order = bgLayers[i].order})
        end
    end
    table.sort(list, function(a, b)
        if a.order ~= b.order then
            return a.order < b.order
        end
        return a.i < b.i
    end)

    local idx = 0
    for k = 1, #list do
        local tags = bgTags[list[k].i]
        for j = 1, #tags do
            setObjectOrder(tags[j], idx)
            idx = idx + 1
        end
    end
end

function updateBackgrounds(elapsed)
    local camX = getProperty('camGame.scroll.x')

    for i = 1, #bgLayers do
        local st = bgState[i]
        local layer = bgLayers[i]
        if st then
            if layer.drift ~= 0 then
                st.offset = (st.offset + layer.drift * elapsed) % st.width
            end

            local base = layer.x + st.offset
            local firstX = math.floor((camX * st.scrollX - base) / st.width) * st.width + base

            for k = 1, #st.tags do
                setProperty(st.tags[k] .. '.x', math.floor(firstX + (k - 1) * st.width + 0.5))
            end
        end
    end
end

function createIsland()
    if not checkFileExists('images/' .. islandImage .. '.png') then
        debugPrint('[Stage] island image not found: ' .. islandImage)
        return
    end

    makeAnimatedLuaSprite('AgenIsland', islandImage, islandX, islandY)
    addAnimationByPrefix('AgenIsland', islandAnim, islandAnim, 12, true)
    playAnim('AgenIsland', islandAnim, true)
    addLuaSprite('AgenIsland', false)

    local count = 0
    for i, tags in pairs(bgTags) do
        count = count + #tags
    end
    setObjectOrder('AgenIsland', count)
end

function addBlock(tag, x, y, w, h, color)
    makeLuaSprite(tag, '', x, y)
    makeGraphic(tag, w, h, color)
    setProperty(tag .. '.alpha', showCollisions and 0.6 or 0)
    addLuaSprite(tag, false)
    table.insert(blockTags, tag)
end

function addDebugLine(tag, cx, cy, length, thickness, angle, color)
    makeLuaSprite(tag, '', cx - length / 2, cy - thickness / 2)
    makeGraphic(tag, math.ceil(length) + 1, thickness, color)
    setProperty(tag .. '.alpha', showCollisions and 0.8 or 0)
    setProperty(tag .. '.angle', angle)
    addLuaSprite(tag, false)
    table.insert(debugTags, tag)
end

function addFlat(x1, x2, y)
    table.insert(pieces, {kind = 'flat', x1 = x1, x2 = x2, y1 = y, y2 = y})
end

function addSlope(x1, x2, y1, y2)
    table.insert(pieces, {kind = 'slope', x1 = x1, x2 = x2, y1 = y1, y2 = y2})
end

function buildTerrain()
    addFlat(10, rampStartX, rampStartY)
    addSlope(rampStartX, rampEndX, rampStartY, rampEndY)
    addFlat(rampEndX, platformEndX, 216)
    addFlat(692, 827, 245)
    addFlat(827, 956, 182)
    addFlat(956, descentStartX, 153)
    addSlope(descentStartX, descentStartX + descentLength, descentStartY, descentEndY)
    addFlat(descentStartX + descentLength, descent2StartX, descentEndY)
    addSlope(descent2StartX, descent2StartX + descent2Length, descent2StartY, descent2EndY)
    addFlat(descent2StartX + descent2Length, col14X, descent2EndY)
    addFlat(col14X, descent3StartX, col14Y)
    addSlope(descent3StartX, descent3StartX + descent3Length, descent3StartY, descent3EndY)
    addFlat(descent3StartX + descent3Length, curveStartX, col16Y)
    table.insert(pieces, {kind = 'arc', cx = curveStartX, cy = curveCenterY, r = curveRadius, deg = curveArcDeg})
    addFlat(col18X, col18X + 100, col18Y)
    addFlat(col19X, col20X, col19Y)
    addFlat(col20X, col21X, col20Y)
    addFlat(col21X, descent4StartX, col21Y)
    addSlope(descent4StartX, descent4StartX + descent4Length, descent4StartY, descent4EndY)
    addFlat(col23X, col23X + col23Width, col23Y)

    for i = 1, #pieces do
        local p = pieces[i]
        if p.kind == 'arc' then
            local last = p.cx + math.floor(p.r * math.sin(math.rad(p.deg)))
            for x = p.cx, last - 1 do
                local dx = x + 0.5 - p.cx
                heights[x] = math.floor(p.cy + math.sqrt(p.r * p.r - dx * dx) + 0.5)
            end
        else
            local span = p.x2 - p.x1
            for x = p.x1, p.x2 - 1 do
                local t = (x + 0.5 - p.x1) / span
                heights[x] = math.floor(p.y1 + (p.y2 - p.y1) * t + 0.5)
            end
        end
    end

    for x = 5, 14 do walls[x] = true end
    for x = 9000, 9009 do walls[x] = true end
    for x = 17230, 17239 do walls[x] = true end

    for x = 0, worldWidth do
        local a = heights[x - 3]
        local b = heights[x + 3]
        if a and b and math.abs(b - a) <= 18 then
            angles[x] = math.deg(math.atan2(a - b, 6))
        else
            angles[x] = 0
        end
    end
end

function buildBlocks()
    addBlock('col1', 10, 232, 552, 192, 'FF00FF')
    addBlock('col2', 5, 0, 10, 256, '00FFFF')
    addBlock('col3', 17230, 0, 10, 256, '00FFFF')
    addBlock('col5', rampEndX, 216, 342, 20, 'FF00FF')
    addBlock('col6', 692, 245, 170, 20, 'FF00FF')
    addBlock('col7', 827, 182, 1000, 192, 'FF00FF')
    addBlock('col8', 956, 153, 590, 256, '00FFFF')
    addBlock('col10', descentStartX + descentLength, descentEndY, descent2StartX - (descentStartX + descentLength), 192, 'FF00FF')
    addBlock('col13', descent2StartX + descent2Length, descent2EndY, col14X - (descent2StartX + descent2Length), 192, 'FF00FF')
    addBlock('col14', col14X, col14Y, descent3StartX - col14X, 192, 'FF00FF')
    addBlock('col16', col16X, col16Y, 470, 192, 'FF00FF')
    addBlock('col18', col18X, col18Y, 100, 192, 'FF00FF')
    addBlock('col19', col19X, col19Y, 340, 192, 'FF00FF')
    addBlock('col20', col20X, col20Y, 249, 192, 'FF00FF')
    addBlock('col21', col21X, col21Y, 80, 192, 'FF00FF')
    addBlock('col23', col23X, col23Y, col23Width, 192, 'FF00FF')
    addBlock('col11', 0, killFloorY, worldWidth, 20, '00FFFF')
    addBlock('col24', 9000, 0, 10, 256, '00FFFF')
end

function buildTerrainDebug()
    for i = 1, #pieces do
        local p = pieces[i]
        local tag = 'terrain' .. string.format('%02d', i)

        if p.kind == 'flat' then
            addDebugLine(tag, (p.x1 + p.x2) / 2, p.y1, p.x2 - p.x1, 4, 0, 'FF00FF')
        elseif p.kind == 'slope' then
            local dx = p.x2 - p.x1
            local dy = p.y2 - p.y1
            addDebugLine(tag, p.x1 + dx / 2, p.y1 + dy / 2, math.sqrt(dx * dx + dy * dy), 4, math.deg(math.atan2(dy, dx)), '00FFFF')
        else
            for s = 0, curveSegments - 1 do
                local a1 = math.rad(p.deg * s / curveSegments)
                local a2 = math.rad(p.deg * (s + 1) / curveSegments)
                local x1 = p.cx + p.r * math.sin(a1)
                local y1 = p.cy + p.r * math.cos(a1)
                local x2 = p.cx + p.r * math.sin(a2)
                local y2 = p.cy + p.r * math.cos(a2)
                local len = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
                addDebugLine(tag .. 's' .. s, (x1 + x2) / 2, (y1 + y2) / 2, len, 4, math.deg(math.atan2(y2 - y1, x2 - x1)), '00FFFF')
            end
        end
    end

    local count = 32
    local width = math.ceil((math.pi * 2 * loopRadius / count) * 1.07)
    local mid = loopRadius + loopThickness / 2
    for i = 0, count - 1 do
        local a = (math.pi * 2 * i) / count
        addDebugLine('loopTrack' .. i, loopX + math.sin(a) * mid, loopCenterY + math.cos(a) * mid, width, loopThickness, -math.deg(a), 'FF00FF')
    end
end

function solidKind(x, y, layer)
    if y >= killFloorY and y < killFloorY + 20 then return 4 end
    if walls[x] and y >= 0 and y < 256 then return 3 end

    local h = heights[x]
    if h and y >= h and y < h + groundDepth then return 1 end

    if layer == 1 then
        local dx = x + 0.5 - loopX
        local dy = y + 0.5 - loopCenterY
        local d = math.sqrt(dx * dx + dy * dy)
        if d >= loopRadius and d <= loopRadius + loopThickness then return 2 end
    end

    return 0
end

function surfaceDeg(kind, x, y)
    if kind == 1 then
        return angles[x] or 0
    end

    if kind == 2 then
        local dx = loopX - (x + 0.5)
        local dy = loopCenterY - (y + 0.5)
        local d = math.sqrt(dx * dx + dy * dy)
        if d == 0 then return 0 end
        return math.deg(math.atan2(-dx / d, -dy / d))
    end

    return 0
end

function probe(x, y, dx, dy, reach, layer)
    x = math.floor(x)
    y = math.floor(y)
    reach = reach or 16

    local here = solidKind(x, y, layer)

    if here ~= 0 then
        local lastKind = here
        for i = 1, reach do
            local px = x - dx * i
            local py = y - dy * i
            local k = solidKind(px, py, layer)
            if k == 0 then
                return -(i - 1), x - dx * (i - 1), y - dy * (i - 1), lastKind
            end
            lastKind = k
        end
        return -reach, x, y, 0
    end

    for i = 1, reach do
        local px = x + dx * i
        local py = y + dy * i
        local k = solidKind(px, py, layer)
        if k ~= 0 then
            return i, px, py, k
        end
    end

    return reach, x, y, 0
end

function publish(dist, hitX, hitY, kind)
    local deg = surfaceDeg(kind, hitX, hitY)
    setOnScripts('terrainDist', dist)
    setOnScripts('terrainHitX', hitX)
    setOnScripts('terrainHitY', hitY)
    setOnScripts('terrainKind', kind)
    setOnScripts('terrainFound', kind ~= 0)
    setOnScripts('terrainDeg', deg)
    setOnScripts('terrainAngle', math.floor(256 - deg * 256 / 360 + 0.5) % 256)
end

function terrainProbe(x, y, dx, dy, reach, layer)
    publish(probe(x, y, dx, dy, reach, layer))
end

function terrainFloor(x, y, reach, layer)
    publish(probe(x, y, 0, 1, reach, layer))
end

function terrainCeiling(x, y, reach, layer)
    publish(probe(x, y, 0, -1, reach, layer))
end

function terrainWall(x, y, dir, reach, layer)
    publish(probe(x, y, dir, 0, reach, layer))
end

function terrainFeet(x, y, radius, reach, layer, dx, dy)
    dx = dx or 0
    dy = dy or 1
    local px = dy
    local py = -dx

    local d1, x1, y1, k1 = probe(x - px * radius, y - py * radius, dx, dy, reach, layer)
    local d2, x2, y2, k2 = probe(x + px * radius, y + py * radius, dx, dy, reach, layer)

    setOnScripts('terrainDistA', d1)
    setOnScripts('terrainDistB', d2)

    local useFirst = true
    if k1 == 0 then
        useFirst = k2 == 0
    elseif k2 ~= 0 then
        useFirst = d1 <= d2
    end

    if useFirst then
        publish(d1, x1, y1, k1)
    else
        publish(d2, x2, y2, k2)
    end
end

function terrainSolidAt(x, y, layer)
    local kind = solidKind(math.floor(x), math.floor(y), layer)
    setOnScripts('terrainKind', kind)
    setOnScripts('terrainFound', kind ~= 0)
end

function terrainGroundY(x)
    local h = heights[math.floor(x)]
    setOnScripts('terrainHitY', h or killFloorY)
    setOnScripts('terrainFound', h ~= nil)
end

function buildRingSprite(tag)
    makeAnimatedLuaSprite(tag, ringImage, 0, 0)
    addAnimationByPrefix(tag, 'ringIdle', 'ringIdle', ringIdleFps, true)
    addAnimationByPrefix(tag, 'ringEffect', 'ringEffect', ringEffectFps, false)
    playAnim(tag, 'ringIdle', true)
    scaleObject(tag, ringScale, ringScale)
    setProperty(tag .. '.antialiasing', false)
end

function createRings()
    for i = 1, #ringImagePaths do
        if checkFileExists('images/' .. ringImagePaths[i] .. '.png') then
            ringImage = ringImagePaths[i]
            break
        end
    end

    if ringImage == nil then
        debugPrint('[Stage] ring image not found')
        return
    end

    local text = getTextFromFile(ringsFile)
    if type(text) ~= 'string' or text == '' then
        debugPrint('[Stage] ' .. ringsFile .. ' not found or empty')
        return
    end

    buildRingSprite('ringprobe')
    ringW = getProperty('ringprobe.width')
    ringH = getProperty('ringprobe.height')
    removeLuaSprite('ringprobe', true)

    local n = 0
    for x, y in string.gmatch(text, '(%-?[%d%.]+),(%-?[%d%.]+)') do
        n = n + 1
        ringData[n] = {id = n, cx = islandX + tonumber(x), cy = islandY + tonumber(y), spawned = false, state = 0}
    end

    debugPrint('[Stage] rings loaded: ' .. n)
end

function updateRings()
    if #ringData == 0 or not luaSpriteExists('tailsmainhitbox') then return end

    local viewX = getProperty('camGame.scroll.x') + 640
    local px = getProperty('tailsmainhitbox.x')
    local py = getProperty('tailsmainhitbox.y')
    local pw = getProperty('tailsmainhitbox.width')
    local ph = getProperty('tailsmainhitbox.height')
    local spawnedNow = 0

    for i = #ringData, 1, -1 do
        local r = ringData[i]
        local dist = math.abs(r.cx - viewX)

        if r.state == 0 then
            if not r.spawned then
                if dist <= ringSpawnRange and spawnedNow < ringSpawnsPerFrame then
                    r.tag = 'ringpick' .. r.id
                    buildRingSprite(r.tag)
                    setProperty(r.tag .. '.x', r.cx - ringW / 2)
                    setProperty(r.tag .. '.y', r.cy - ringH / 2)
                    addLuaSprite(r.tag, false)
                    if luaSpriteExists('tails') then
                        setObjectOrder(r.tag, getObjectOrder('tails'))
                    end
                    r.spawned = true
                    spawnedNow = spawnedNow + 1
                end
            elseif dist > ringDespawnRange then
                removeLuaSprite(r.tag, true)
                r.spawned = false
            else
                local rx = r.cx - ringW / 2
                local ry = r.cy - ringH / 2
                if px < rx + ringW and px + pw > rx and py < ry + ringH and py + ph > ry then
                    r.state = 1
                    playAnim(r.tag, 'ringEffect', true)
                    playSound('ring')
                    callOnScripts('onRingCollected', {1})
                end
            end
        elseif getProperty(r.tag .. '.animation.curAnim.finished') then
            removeLuaSprite(r.tag, true)
            table.remove(ringData, i)
        end
    end
end

function lockTails()
    for i = 1, #lockFlags do
        setOnScripts(lockFlags[i], false)
    end
end

function setCameraFrozen(frozen)
    runHaxeCode([[
        try { game.freezeCamera = ]] .. (frozen and 'true' or 'false') .. [[; } catch (e:Dynamic) {}
    ]])
    setProperty('cameraSpeed', frozen and 0 or normalCameraSpeed)
end

function applyForcedPositions()
    if not forced then return end

    if forcedBfX ~= nil then
        setProperty('boyfriend.x', forcedBfX)
        setProperty('boyfriend.y', forcedBfY)
    end

    setProperty('dad.x', forcedDadX)
    setProperty('dad.y', forcedDadY)
end

function placeCharacters()
    local src = nil
    if luaSpriteExists('tails') then
        src = 'tails'
    elseif luaSpriteExists('tailsmainhitbox') then
        src = 'tailsmainhitbox'
    end

    forced = true
    forcedDadX = getProperty('sonicFaker.x') + dadOffset[1]
    forcedDadY = getProperty('sonicFaker.y') + dadOffset[2]
    forcedBfX = nil
    forcedBfY = nil

    local bx = bfPosX
    local by = bfPosY
    if src ~= nil then
        if bx == nil then bx = getProperty(src .. '.x') end
        if by == nil then by = getProperty(src .. '.y') end
    end

    if bx ~= nil and by ~= nil then
        forcedBfX = bx + bfOffset[1]
        forcedBfY = by + bfOffset[2]
        setProperty('boyfriendGroup.x', forcedBfX)
        setProperty('boyfriendGroup.y', forcedBfY)
    end

    if hideTailsOnSongStart and src == 'tails' then
        setProperty('tails.visible', false)
    end

    setProperty('dadGroup.x', forcedDadX)
    setProperty('dadGroup.y', forcedDadY)

    applyForcedPositions()

    local bf = 'null, null'
    if forcedBfX ~= nil then
        bf = string.format('%.3f, %.3f', forcedBfX, forcedBfY)
    end

    runHaxeCode([[
        try {
            var old = game.variables.get('fakerLockFn');
            if (old != null) FlxG.signals.postUpdate.remove(old);
        } catch (e:Dynamic) {}

        var pos = []] .. bf .. [[, ]] .. string.format('%.3f, %.3f', forcedDadX, forcedDadY) .. [[];
        var lockFn = function() {
            try {
                if (pos[0] != null) {
                    game.boyfriend.x = pos[0];
                    game.boyfriend.y = pos[1];
                }
                game.dad.x = pos[2];
                game.dad.y = pos[3];
            } catch (e:Dynamic) {}
        };
        game.variables.set('fakerLockFn', lockFn);
        FlxG.signals.postUpdate.add(lockFn);
    ]])

    setProperty('boyfriend.visible', true)
    setProperty('dad.visible', true)

    if debugPositions then
        debugPrint('[Faker] song start: tails ' .. tostring(getProperty('tails.x')) .. ',' .. tostring(getProperty('tails.y')) .. ' | boyfriend ' .. tostring(getProperty('boyfriend.x')) .. ',' .. tostring(getProperty('boyfriend.y')))
        runTimer('fakerDebug', 1)
    end
end

function startSongNow()
    cutState = 'done'

    setProperty('sonicFaker.visible', false)
    placeCharacters()
    lockTails()

    setOnScripts('cutsceneActive', false)
    setOnScripts('camerafollowplayer', true)
    setCameraFrozen(false)

    countdownBlocked = false
    setProperty('skipCountdown', true)
    startCountdown()
end

function updateCutscene(elapsed)
    if cutState == 'waiting' then
        local px = nil
        if luaSpriteExists('tailsmainhitbox') then
            px = getProperty('tailsmainhitbox.x')
        elseif luaSpriteExists('tails') then
            px = getProperty('tails.x')
        end

        if px ~= nil and px >= cutsceneTriggerX then
            cutState = 'slowing'
            cutClock = 0
            lockTails()

            setOnScripts('cutsceneActive', true)
            setOnScripts('camerafollowplayer', false)

            setCameraFrozen(true)
            doTweenX('fakerCamDrift', 'camGame.scroll', getProperty('camGame.scroll.x') + cameraDriftX, cameraDriftTime, 'sineInOut')
        end
    elseif cutState == 'slowing' then
        cutClock = cutClock + elapsed

        setOnScripts('Xspeed', 0)
        lockTails()

        if not pitchDone then
            pitchTime = pitchTime + elapsed
            local pitch = math.max(0, 1 - pitchTime / musicPitchDropTime)

            if pitch <= 0.03 then
                pitchDone = true
                runHaxeCode([[
                    try {
                        if (FlxG.sound.music != null) {
                            FlxG.sound.music.stop();
                            FlxG.sound.music.pitch = 1;
                        }
                    } catch (e:Dynamic) {}
                ]])
            else
                setPropertyFromClass('flixel.FlxG', 'sound.music.pitch', pitch)
            end
        end

        if cutClock > math.max(musicPitchDropTime, cameraDriftTime) + 1 then
            camDone = true
        end

        if pitchDone and camDone then
            cutState = 'looking'
            playAnim('sonicFaker', 'look', true)
            runTimer('fakerStartSong', lookToSongDelay)
        end
    elseif cutState == 'looking' then
        setOnScripts('Xspeed', 0)
        lockTails()
    elseif cutState == 'done' then
        lockTails()
        applyForcedPositions()
    end
end
