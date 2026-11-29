local stageMode = 'normal'
local allowRuntimeSwitch = true
local showCollisions = false
local countdownBlocked = true

local worldWidth, killFloorY, groundDepth = 17240, 3000, 192

local loopAuto = true
local loopSnapToGround = true

local islandTag, islandX, islandY = 'AgenIsland', 0, 0
local islandFps = 12

local charTag = ''

local ringsFile = 'data/rings_stage.txt'
local ringImagePrefixes = {'rings', 'angelstage/rings'}
local ringScale = 1
local ringSpawnRange, ringDespawnRange, ringSpawnsPerFrame = 1500, 2200, 2

local fireDefaultY = 800

local fakerTag, fakerImage = 'sonicFaker', 'characters/sonicFaker'
local fakerX, fakerY, fakerOffsetY = 3571, nil, 0
local cutsceneTriggerX = 3497
local musicPitchDropTime = 3
local cameraDriftX, cameraDriftTime = 90, 3
local lookToSongDelay = 2
local normalCameraSpeed = 120
local lockFlags = {'cantakeinputs', 'canmove', 'canjump', 'canroll'}
local hideTailsOnSongStart = true
local bfOffset = {-17, -45}
local dadOffset = {0, 0}

local bgFps, bgMinZoom, bgOrderStart = 12, 0.7, 0
local bgLockY = true
local bgOffsetY = 0

local bgLayersNormal = {
    {animated = true,  anim = 'aizIdle', order = 6, scale = 1, x = 0, y = 215, scrollX = 0.60, scrollY = 0.35, drift = 0},
    {animated = true,  anim = 'aizIdle', order = 5, scale = 1, x = 0, y = 220, scrollX = 0.45, scrollY = 0.20, drift = 0},
    {animated = false,                   order = 4, scale = 1, x = 0, y = 220, scrollX = 0.42, scrollY = 0.10, drift = 0},
    {animated = false,                   order = 3, scale = 1, x = 0, y = 220, scrollX = 0.37, scrollY = 0.05, drift = 0},
    {animated = false,                   order = 2, scale = 1, x = 0, y = 220, scrollX = 0.30, scrollY = 0.02, drift = 0},
    {animated = false,                   order = 1, scale = 1, x = 0, y = 223, scrollX = 0.29, scrollY = 0.00, drift = 0},
}

local fireAnim = 'idle'
local bgLayersFire = {
    {source = 6, flipY = true, animated = true, anim = fireAnim, order = 9, scale = 1,   x = 0, y = 190, scrollX = 0.60, scrollY = 0.35, drift = 0},
    {source = 7, flipY = true, animated = true, anim = fireAnim, order = 8, scale = 1,   x = 0, y = 190, scrollX = 0.54, scrollY = 0.30, drift = 0},
    {source = 8, flipY = true, animated = true, anim = fireAnim, order = 7, scale = 1,   x = 0, y = 190, scrollX = 0.48, scrollY = 0.25, drift = 0},
    {animated = true, anim = fireAnim, order = 6, scale = 1,   x = 0, y = 420, scrollX = 0.42, scrollY = 0.20, drift = 0},
    {animated = true, anim = fireAnim, order = 5, scale = 1,   x = 0, y = 433, scrollX = 0.36, scrollY = 0.15, drift = 0},
    {animated = true, anim = fireAnim, order = 4, scale = 1,   x = 0, y = -4,  scrollX = 0.30, scrollY = 0.10, drift = 0},
    {animated = true, anim = fireAnim, order = 3, scale = 1,   x = 0, y = -4,  scrollX = 0.22, scrollY = 0.06, drift = 0},
    {animated = true, anim = fireAnim, order = 2, scale = 1,   x = 0, y = -4,  scrollX = 0.14, scrollY = 0.03, drift = 0},
    {animated = true, anim = fireAnim, order = 1, scale = 0.6, x = 0, y = 114, scrollX = 0.06, scrollY = 0.00, drift = 0},
}

local profiles = {
    normal = {image = 'angelstage/AngelIslandAct', anim = 'aizIdle',
              bgPrefixes = {'angelstage/bg', 'angelstage/bg/bg'}, bgLayers = bgLayersNormal},
    fire   = {image = 'angelstage/AngelIslandFire', anim = 'fireIdle',
              bgPrefixes = {'angelstage/fireBG/bg', 'angelstage/fireBG/bg/bg'}, bgLayers = bgLayersFire},
}

local pieces = {
    {kind='slope',x1=198,x2=251,y1=352,y2=337},
    {kind='slope',x1=1535,x2=1646,y1=272,y2=302},
    {kind='flat',x1=1646,x2=1692,y1=302,y2=302},
    {kind='slope',x1=1703,x2=1860,y1=302,y2=368,back=true},
    {kind='flat',x1=1692,x2=1703,y1=302,y2=302,back=true},
    {kind='flat',x1=1860,x2=1983,y1=368,y2=368},
    {kind='slope',x1=2045,x2=2171,y1=337,y2=368},
    {kind='flat',x1=2171,x2=2304,y1=368,y2=368},
    {kind='arc',cx=2555,cy=263,r=106,deg=72,flip=false},
    {kind='slope',x1=3328,x2=3459,y1=304,y2=368},
    {kind='flat',x1=3459,x2=3730,y1=368,y2=368},
    {kind='flat',x1=382,x2=435,y1=303,y2=303},
}

local loops = {
    {x=1668, gy=308, r=93, th=16, ga=0, gw=0},
}

local wallList = {
    {x=5, w=10},
    {x=17230, w=10},
}

local blocks = {
    {x=833,  y=310, w=121, h=67},
    {x=961,  y=280, w=82,  h=96},
    {x=1984, y=342, w=60,  h=60},
    {x=3009, y=249, w=117, h=115},
    {x=3128, y=243, w=136, h=123},
}

local pixPieces = {
    {x0=2, runs={{353,2},{356,1},{352,1},{354,1},{355,1},{354,1},{355,1},{353,2},{356,1},{352,1},{354,1},{355,1},{353,1},{355,1},{353,13},{352,78}}},
    {x0=109, runs={{352,7},{353,11},{354,3},{353,3},{352,2},{353,26},{352,46}}},
    {x0=251, runs={{337,1},{336,330}}},
    {x0=704, runs={{371,3},{369,1},{370,1},{368,1},{369,1},{370,3},{369,3},{368,115}}},
    {x0=832, runs={{308,3},{307,23},{304,102}}},
    {x0=960, runs={{277,3},{276,7},{275,18},{273,3},{272,544}}},
    {x0=1983, runs={{340,12},{339,1},{338,1},{337,47}}},
    {x0=2304, runs={{368,1},{369,17},{368,96},{369,37},{370,59},{368,41}}},
    {x0=2653, runs={{304,83},{306,18},{false,146},{305,4},{304,103}}},
    {x0=3007, runs={{244,1},{243,1},{242,1},{241,14},{240,224},{241,16}}},
    {x0=3264, runs={{304,64}}},
    {x0=3730, runs={{368,1},{367,1},{366,3},{365,6},{364,88},{365,15}}},
}

local profile, bgLayers, bgPrefixes
local bgState, bgTags = {}, {}
local debugTags = {}
local heights, angles, walls, backCols = {}, {}, {}, {}
local lastBehind = nil
local ringData, ringImage, ringW, ringH = {}, nil, 16, 16
local cutscene = {state = 'waiting', clock = 0, pitchTime = 0, pitchDone = false, camDone = false}
local fakerFinalY = 0
local forced = nil

local function expand(runs)
    local t = {}
    for _, r in ipairs(runs) do
        for _ = 1, r[2] do t[#t + 1] = r[1] end
    end
    return t
end

local function buildTerrain()
    for _, p in ipairs(pieces) do
        if p.kind == 'arc' then
            local last = math.floor(p.r * math.sin(math.rad(p.deg)))
            for i = 0, last - 1 do
                local x = p.flip and (p.cx - 1 - i) or (p.cx + i)
                local dx = x + 0.5 - p.cx
                heights[x] = math.floor(p.cy + math.sqrt(p.r * p.r - dx * dx) + 0.5)
            end
        else
            local span = p.x2 - p.x1
            for x = math.floor(p.x1), math.floor(p.x2) - 1 do
                local t = (x + 0.5 - p.x1) / span
                heights[x] = math.floor(p.y1 + (p.y2 - p.y1) * t + 0.5)
                if p.back then backCols[x] = true end
            end
        end
    end
    for _, p in ipairs(pixPieces) do
        p.h = expand(p.runs)
        for i, h in ipairs(p.h) do
            if h then heights[p.x0 + i - 1] = h end
        end
    end
    for _, w in ipairs(wallList) do
        for x = w.x, w.x + w.w - 1 do walls[x] = true end
    end
    for _, l in ipairs(loops) do
        if loopSnapToGround and heights[l.x] then l.gy = heights[l.x] end
        l.active, l.armed, l.top, l.prevX = false, true, false, nil
    end
    for x = 0, worldWidth do
        local a, b = heights[x - 3], heights[x + 3]
        if a and b and math.abs(b - a) <= 18 then
            angles[x] = math.deg(math.atan2(a - b, 6))
        else
            angles[x] = 0
        end
    end
end

local function inLoopGap(l, dx, dy)
    if not l.gw or l.gw <= 0 then return false end
    local a = math.deg(math.atan2(dx, dy)) - l.ga
    a = (a + 180) % 360 - 180
    return math.abs(a) <= l.gw / 2
end

local function solidKind(x, y, layer)
    if y >= killFloorY and y < killFloorY + 20 then return 4 end
    if walls[x] and y >= 0 and y < killFloorY then return 3 end
    local h = heights[x]
    if h and y >= h and y < h + groundDepth then return 1 end
    for _, b in ipairs(blocks) do
        if x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h then return 1 end
    end
    for _, l in ipairs(loops) do
        if (loopAuto and l.active) or (not loopAuto and layer == 1) then
            local dx, dy = x + 0.5 - l.x, y + 0.5 - (l.gy - l.r)
            local d = math.sqrt(dx * dx + dy * dy)
            if d >= l.r and d <= l.r + l.th and not inLoopGap(l, dx, dy) then return 2 end
        end
    end
    return 0
end

local function surfaceDeg(kind, x, y)
    if kind == 1 then return angles[x] or 0 end
    if kind == 2 then
        for _, l in ipairs(loops) do
            local dx, dy = l.x - (x + 0.5), (l.gy - l.r) - (y + 0.5)
            local d = math.sqrt(dx * dx + dy * dy)
            if d >= l.r - 2 and d <= l.r + l.th + 2 then
                return math.deg(math.atan2(-dx / d, -dy / d))
            end
        end
    end
    return 0
end

local function angleByte(deg) return math.floor(256 - deg * 256 / 360 + 0.5) % 256 end

local function probe(x, y, dx, dy, reach, layer)
    x, y = math.floor(x), math.floor(y)
    reach = reach or 16
    local here = solidKind(x, y, layer)
    if here ~= 0 then
        local lastKind = here
        for i = 1, reach do
            local k = solidKind(x - dx * i, y - dy * i, layer)
            if k == 0 then return -(i - 1), x - dx * (i - 1), y - dy * (i - 1), lastKind end
            lastKind = k
        end
        return -reach, x, y, 0
    end
    for i = 1, reach do
        local px, py = x + dx * i, y + dy * i
        local k = solidKind(px, py, layer)
        if k ~= 0 then return i, px, py, k end
    end
    return reach, x, y, 0
end

local function publish(dist, hitX, hitY, kind)
    local deg = surfaceDeg(kind, hitX, hitY)
    setOnScripts('terrainBack', backCols[hitX] == true)
    setOnScripts('terrainDist', dist)
    setOnScripts('terrainHitX', hitX)
    setOnScripts('terrainHitY', hitY)
    setOnScripts('terrainKind', kind)
    setOnScripts('terrainFound', kind ~= 0)
    setOnScripts('terrainDeg', deg)
    setOnScripts('terrainAngle', angleByte(deg))
end

function terrainProbe(x, y, dx, dy, reach, layer) publish(probe(x, y, dx, dy, reach, layer)) end
function terrainFloor(x, y, reach, layer) publish(probe(x, y, 0, 1, reach, layer)) end
function terrainCeiling(x, y, reach, layer) publish(probe(x, y, 0, -1, reach, layer)) end
function terrainWall(x, y, dir, reach, layer) publish(probe(x, y, dir, 0, reach, layer)) end

function terrainFeet(x, y, radius, reach, layer, dx, dy)
    dx, dy = dx or 0, dy or 1
    local px, py = dy, -dx
    local d1, x1, y1, k1 = probe(x - px * radius, y - py * radius, dx, dy, reach, layer)
    local d2, x2, y2, k2 = probe(x + px * radius, y + py * radius, dx, dy, reach, layer)
    setOnScripts('terrainDistA', d1)
    setOnScripts('terrainDistB', d2)
    local useFirst = true
    if k1 == 0 then useFirst = k2 == 0 elseif k2 ~= 0 then useFirst = d1 <= d2 end
    if useFirst then publish(d1, x1, y1, k1) else publish(d2, x2, y2, k2) end
end

function terrainLoopExit(x, y)
    local out = false
    for _, l in ipairs(loops) do
        if l.gw and l.gw > 0 then
            local dx, dy = x - l.x, y - (l.gy - l.r)
            if math.sqrt(dx * dx + dy * dy) >= l.r - 21 and inLoopGap({ga = l.ga, gw = l.gw + 20}, dx, dy) then
                out = true
                break
            end
        end
    end
    setOnScripts('terrainLoopExit', out)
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

local function updateLoops()
    if not loopAuto or not luaSpriteExists('tailsmainhitbox') then return end

    local w, h = getProperty('tailsmainhitbox.width'), getProperty('tailsmainhitbox.height')
    local px = getProperty('tailsmainhitbox.x') + w / 2
    local py = getProperty('tailsmainhitbox.y') + h / 2
    local anyActive = false

    for _, l in ipairs(loops) do
        local cy = l.gy - l.r
        local dx, dy = px - l.x, py - cy
        local reach = l.r + l.th
        local ground = heights[math.floor(px)] or l.gy
        local nearGround = py > ground - h / 2 - 12

        if not l.active then
            if math.abs(dx) > reach + 30 then l.armed = true end
            if l.armed and l.prevX and l.prevX < l.x and px >= l.x and nearGround then
                l.active, l.top = true, false
            end
        else
            if dx < 0 and py < cy - l.r * 0.3 then l.top = true end

            if math.sqrt(dx * dx + dy * dy) > reach + 60 then
                l.active, l.armed = false, true
            elseif nearGround and dx < 0 then
                if l.top then
                    l.active, l.armed = false, false
                elseif dx < -6 then
                    l.active, l.armed = false, true
                end
            end
        end

        l.prevX = px
        anyActive = anyActive or l.active
    end

    setOnScripts('terrainLoopActive', anyActive)
end

local function addLine(tag, cx, cy, len, th, ang, color)
    makeLuaSprite(tag, '', cx - len / 2, cy - th / 2)
    makeGraphic(tag, math.ceil(len) + 1, th, color)
    setProperty(tag .. '.alpha', showCollisions and 0.8 or 0)
    setProperty(tag .. '.angle', ang)
    addLuaSprite(tag, false)
    debugTags[#debugTags + 1] = tag
end

local function buildDebug()
    for pi, p in ipairs(pixPieces) do
        for i = 1, #p.h - 8, 8 do
            local a, b = p.h[i], p.h[i + 8]
            if a and b then
                addLine('dbgpix' .. pi .. '_' .. i, p.x0 + i + 3, (a + b) / 2, math.sqrt(64 + (b - a) ^ 2), 3, math.deg(math.atan2(b - a, 8)), '00FF00')
            end
        end
    end

    local n = 0
    local function seg(x1, y1, x2, y2, color)
        n = n + 1
        addLine('dbg' .. n, (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2), 4, math.deg(math.atan2(y2 - y1, x2 - x1)), color)
    end

    for _, p in ipairs(pieces) do
        if p.kind == 'arc' then
            local s = p.flip and -1 or 1
            for i = 0, 23 do
                local a1, a2 = math.rad(p.deg * i / 24), math.rad(p.deg * (i + 1) / 24)
                seg(p.cx + s * p.r * math.sin(a1), p.cy + p.r * math.cos(a1), p.cx + s * p.r * math.sin(a2), p.cy + p.r * math.cos(a2), '00FFFF')
            end
        else
            seg(p.x1, p.y1, p.x2, p.y2, p.kind == 'flat' and 'FF00FF' or '00FFFF')
        end
    end

    for _, l in ipairs(loops) do
        local cy, mid = l.gy - l.r, l.r + l.th / 2
        for i = 0, 31 do
            local a = math.pi * 2 * i / 32
            n = n + 1
            if not inLoopGap(l, math.sin(a), math.cos(a)) then
                addLine('dbg' .. n, l.x + math.sin(a) * mid, cy + math.cos(a) * mid, math.ceil(math.pi * 2 * l.r / 32 * 1.07), l.th, -math.deg(a), 'FF00FF')
            end
        end
    end

    for _, b in ipairs(blocks) do
        n = n + 1
        local tag = 'dbg' .. n
        makeLuaSprite(tag, '', b.x, b.y)
        makeGraphic(tag, b.w, b.h, 'FF00FF')
        setProperty(tag .. '.alpha', showCollisions and 0.5 or 0)
        addLuaSprite(tag, false)
        debugTags[#debugTags + 1] = tag
    end
end

local function setCollisionsVisible(visible)
    showCollisions = visible
    for _, tag in ipairs(debugTags) do
        setProperty(tag .. '.alpha', visible and 0.8 or 0)
    end
end

local function firstExisting(list)
    for _, path in ipairs(list) do
        if checkFileExists('images/' .. path .. '.png') then return path end
    end
    return nil
end

local function makeBgSprite(tag, image, layer, scrollX, scrollY)
    if layer.animated then
        makeAnimatedLuaSprite(tag, image, layer.x, layer.y + bgOffsetY)
        addAnimationByPrefix(tag, layer.anim, layer.anim, bgFps, true)
        playAnim(tag, layer.anim, true)
    else
        makeLuaSprite(tag, image, layer.x, layer.y + bgOffsetY)
    end
    scaleLuaSprite(tag, layer.scale, layer.scale)
    if layer.flipY then setProperty(tag .. '.flipY', true) end
    setScrollFactor(tag, scrollX, scrollY)
    setProperty(tag .. '.antialiasing', false)
    addLuaSprite(tag, false)
end

local function applyBgOrder()
    local list = {}
    for i, layer in ipairs(bgLayers) do
        if bgTags[i] then list[#list + 1] = {i = i, order = layer.order or i} end
    end
    table.sort(list, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        return a.i < b.i
    end)
    local idx = bgOrderStart
    for _, entry in ipairs(list) do
        for _, tag in ipairs(bgTags[entry.i]) do
            setObjectOrder(tag, idx)
            idx = idx + 1
        end
    end
end

local function createBackgrounds()
    local count = #bgLayers
    for n = 1, count do
        local i = count + 1 - n
        local layer = bgLayers[i]
        local scrollY = bgLockY and 0 or layer.scrollY
        local image = nil
        for _, prefix in ipairs(bgPrefixes) do
            local name = prefix .. (layer.source or i)
            if checkFileExists('images/' .. name .. '.png') then image = name break end
        end

        if image == nil then
            debugPrint('[Stage] imagem nao encontrada para bg' .. i .. ' (' .. stageMode .. ')')
        else
            local tag = 'bg' .. i
            local tags = {tag}
            makeBgSprite(tag, image, layer, layer.scrollX, scrollY)
            bgTags[i] = tags

            local width = math.floor(getProperty(tag .. '.width'))
            if width > 0 then
                for k = 2, math.ceil((1280 / bgMinZoom) / width) + 1 do
                    local copyTag = tag .. '_t' .. k
                    makeBgSprite(copyTag, image, layer, layer.scrollX, scrollY)
                    tags[#tags + 1] = copyTag
                end
                bgState[i] = {tags = tags, width = width, offset = 0, scrollX = layer.scrollX}
            end
        end
    end
    applyBgOrder()
end

local function destroyBackgrounds()
    for _, tags in pairs(bgTags) do
        for _, tag in ipairs(tags) do removeLuaSprite(tag, true) end
    end
    bgTags, bgState = {}, {}
end

local function updateBackgrounds(elapsed)
    local camX = getProperty('camGame.scroll.x')
    for i, layer in ipairs(bgLayers) do
        local st = bgState[i]
        if st then
            if layer.drift ~= 0 then
                st.offset = (st.offset + layer.drift * elapsed) % st.width
            end
            local base = layer.x + st.offset
            local firstX = math.floor((camX * st.scrollX - base) / st.width) * st.width + base
            for k, tag in ipairs(st.tags) do
                setProperty(tag .. '.x', math.floor(firstX + (k - 1) * st.width + 0.5))
            end
        end
    end
end

local function createIsland()
    if not checkFileExists('images/' .. profile.image .. '.png') then
        debugPrint('[Stage] imagem da ilha nao encontrada: ' .. profile.image)
        return
    end
    makeAnimatedLuaSprite(islandTag, profile.image, islandX, islandY)
    addAnimationByPrefix(islandTag, profile.anim, profile.anim, islandFps, true)
    playAnim(islandTag, profile.anim, true)
    addLuaSprite(islandTag, false)

    local count = 0
    for _, tags in pairs(bgTags) do count = count + #tags end
    setObjectOrder(islandTag, bgOrderStart + count)
end

local function applyProfile(mode)
    if profiles[mode] == nil then
        debugPrint('[Stage] stageMode desconhecido "' .. tostring(mode) .. '", usando normal')
        mode = 'normal'
    end
    stageMode = mode
    profile = profiles[mode]
    bgLayers = profile.bgLayers
    bgPrefixes = profile.bgPrefixes
end

local function buildLook()
    createBackgrounds()
    createIsland()
end

local function switchStageMode()
    destroyBackgrounds()
    if luaSpriteExists(islandTag) then removeLuaSprite(islandTag, true) end
    applyProfile(stageMode == 'fire' and 'normal' or 'fire')
    buildLook()
    lastBehind = nil
    debugPrint('[Stage] modo: ' .. stageMode)
end

local function updateCharOrder()
    if charTag == '' or not luaSpriteExists('tailsmainhitbox') then return end
    local cx = math.floor(getProperty('tailsmainhitbox.x') + getProperty('tailsmainhitbox.width') / 2)
    local behind = backCols[cx] == true
    if behind ~= lastBehind then
        lastBehind = behind
        local order = getObjectOrder(islandTag)
        setObjectOrder(charTag, behind and order - 1 or order + 1)
    end
end

local function buildRing(tag)
    makeAnimatedLuaSprite(tag, ringImage, 0, 0)
    addAnimationByPrefix(tag, 'ringIdle', 'ringIdle', 12, true)
    addAnimationByPrefix(tag, 'ringEffect', 'ringEffect', 24, false)
    playAnim(tag, 'ringIdle', true)
    scaleLuaSprite(tag, ringScale, ringScale)
    setProperty(tag .. '.antialiasing', false)
end

local function createRings()
    ringImage = firstExisting(ringImagePrefixes)
    if ringImage == nil then
        debugPrint('[Stage] imagem dos rings nao encontrada')
        return
    end
    local text = getTextFromFile(ringsFile)
    if type(text) ~= 'string' or text == '' then
        debugPrint('[Stage] ' .. ringsFile .. ' nao encontrado ou vazio')
        return
    end

    buildRing('ringprobe')
    ringW, ringH = getProperty('ringprobe.width'), getProperty('ringprobe.height')
    removeLuaSprite('ringprobe', true)

    local n = 0
    for x, y in string.gmatch(text, '(%-?[%d%.]+),(%-?[%d%.]+)') do
        n = n + 1
        ringData[n] = {id = n, cx = tonumber(x), cy = tonumber(y), spawned = false, state = 0}
    end
    debugPrint('[Stage] rings carregados: ' .. n)
end

local function updateRings()
    if #ringData == 0 or not luaSpriteExists('tailsmainhitbox') then return end

    local viewX = getProperty('camGame.scroll.x') + 640
    local px, py = getProperty('tailsmainhitbox.x'), getProperty('tailsmainhitbox.y')
    local pw, ph = getProperty('tailsmainhitbox.width'), getProperty('tailsmainhitbox.height')
    local spawnedNow = 0

    for i = #ringData, 1, -1 do
        local r = ringData[i]
        local dist = math.abs(r.cx - viewX)

        if r.state == 0 then
            if not r.spawned then
                if dist <= ringSpawnRange and spawnedNow < ringSpawnsPerFrame then
                    r.tag = 'ringpick' .. r.id
                    buildRing(r.tag)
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
                local rx, ry = r.cx - ringW / 2, r.cy - ringH / 2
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

local function createFaker()
    makeAnimatedLuaSprite(fakerTag, fakerImage, fakerX, 0)
    addAnimationByPrefix(fakerTag, 'idle', 'idle', 24, true)
    addAnimationByPrefix(fakerTag, 'look', 'look', 24, false)
    playAnim(fakerTag, 'idle', true)
    setProperty(fakerTag .. '.antialiasing', false)

    local ground = heights[fakerX] or 368
    fakerFinalY = fakerY or (ground - getProperty(fakerTag .. '.height') + fakerOffsetY)
    setProperty(fakerTag .. '.y', fakerFinalY)
    addLuaSprite(fakerTag, false)
end

local function getPlayerX()
    if luaSpriteExists('tailsmainhitbox') then return getProperty('tailsmainhitbox.x') end
    if luaSpriteExists('tails') then return getProperty('tails.x') end
    return nil
end

local function setMusicPitch(pitch)
    setPropertyFromClass('flixel.FlxG', 'sound.music.pitch', pitch)
end

local function setCameraFrozen(frozen)
    runHaxeCode([[
        try { game.freezeCamera = ]] .. (frozen and 'true' or 'false') .. [[; } catch (e:Dynamic) {}
    ]])
    setProperty('cameraSpeed', frozen and 0 or normalCameraSpeed)
end

local function lockTails()
    for _, name in ipairs(lockFlags) do setOnScripts(name, false) end
end

local function applyForcedPositions()
    if forced == nil then return end
    if forced.bfX ~= nil then
        setProperty('boyfriend.x', forced.bfX)
        setProperty('boyfriend.y', forced.bfY)
    end
    setProperty('dad.x', forced.dadX)
    setProperty('dad.y', forced.dadY)
end

local function installPositionLock()
    local bf = forced.bfX ~= nil and string.format('%.3f, %.3f', forced.bfX, forced.bfY) or 'null, null'
    runHaxeCode([[
        try {
            var old = game.variables.get('fakerLockFn');
            if (old != null) FlxG.signals.postUpdate.remove(old);
        } catch (e:Dynamic) {}

        var pos = []] .. bf .. [[, ]] .. string.format('%.3f, %.3f', forced.dadX, forced.dadY) .. [[];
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
end

local function placeCharacters()
    local src = luaSpriteExists('tails') and 'tails' or (luaSpriteExists('tailsmainhitbox') and 'tailsmainhitbox' or nil)

    forced = {
        dadX = getProperty(fakerTag .. '.x') + dadOffset[1],
        dadY = getProperty(fakerTag .. '.y') + dadOffset[2],
    }

    if src then
        forced.bfX = getProperty(src .. '.x') + bfOffset[1]
        forced.bfY = getProperty(src .. '.y') + bfOffset[2]
        setProperty('boyfriendGroup.x', forced.bfX)
        setProperty('boyfriendGroup.y', forced.bfY)
    end

    if hideTailsOnSongStart and src == 'tails' then
        setProperty('tails.visible', false)
    end

    setProperty('dadGroup.x', forced.dadX)
    setProperty('dadGroup.y', forced.dadY)

    applyForcedPositions()
    installPositionLock()

    setProperty('boyfriend.visible', true)
    setProperty('dad.visible', true)
end

local function startCutscene()
    cutscene.state = 'slowing'
    cutscene.clock = 0
    lockTails()

    setOnScripts('cutsceneActive', true)
    setOnScripts('camerafollowplayer', false)

    setCameraFrozen(true)
    doTweenX('fakerCamDrift', 'camGame.scroll', getProperty('camGame.scroll.x') + cameraDriftX, cameraDriftTime, 'sineInOut')
end

local function startLook()
    cutscene.state = 'looking'
    playAnim(fakerTag, 'look', true)
    runTimer('fakerStartSong', lookToSongDelay)
end

local function startSongNow()
    cutscene.state = 'done'

    setProperty(fakerTag .. '.visible', false)
    placeCharacters()
    lockTails()

    setOnScripts('cutsceneActive', false)
    setOnScripts('camerafollowplayer', true)
    setCameraFrozen(false)

    countdownBlocked = false
    setProperty('skipCountdown', true)
    startCountdown()
end

local function updateCutscene(elapsed)
    local st = cutscene.state

    if st == 'waiting' then
        local px = getPlayerX()
        if px ~= nil and px >= cutsceneTriggerX then startCutscene() end

    elseif st == 'slowing' then
        cutscene.clock = cutscene.clock + elapsed
        setOnScripts('Xspeed', 0)
        lockTails()

        if not cutscene.pitchDone then
            cutscene.pitchTime = cutscene.pitchTime + elapsed
            local pitch = math.max(0, 1 - cutscene.pitchTime / musicPitchDropTime)
            if pitch <= 0.03 then
                cutscene.pitchDone = true
                runHaxeCode([[
                    try {
                        if (FlxG.sound.music != null) {
                            FlxG.sound.music.stop();
                            FlxG.sound.music.pitch = 1;
                        }
                    } catch (e:Dynamic) {}
                ]])
            else
                setMusicPitch(pitch)
            end
        end

        if cutscene.clock > math.max(musicPitchDropTime, cameraDriftTime) + 1 then
            cutscene.camDone = true
        end
        if cutscene.pitchDone and cutscene.camDone then startLook() end

    elseif st == 'looking' then
        setOnScripts('Xspeed', 0)
        lockTails()

    elseif st == 'done' then
        lockTails()
        applyForcedPositions()
    end
end

local function createFire()
    local image = firstExisting({'fire', 'angelstage/fire'})
    if image == nil then
        debugPrint('[Stage] imagem do fogo nao encontrada')
        return
    end
    makeAnimatedLuaSprite('fire', image, 3300, fireDefaultY)
    addAnimationByPrefix('fire', 'fireloop', 'fireloop', 24, true)
    playAnim('fire', 'fireloop', true)
    setScrollFactor('fire', 1, 1)
    scaleObject('fire', 1.5, 1.5)
    setProperty('fire.antialiasing', false)
    setProperty('fire.alpha', 0)
    addLuaSprite('fire', true)
end

function onCreate()
    applyProfile(stageMode)
    buildLook()
    createFire()
    buildTerrain()
    buildDebug()
    createFaker()
    createRings()
end

function onStartCountdown()
    if countdownBlocked then return Function_Stop end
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

    setOnScripts('stageSpawnX', 226)
    setOnScripts('stageSpawnY', 329)
    setOnScripts('levelCamXLimitLeft', 0)
    setOnScripts('levelCamXLimitRight', worldWidth)
    setOnScripts('cutsceneActive', false)

    runHaxeCode([[FlxG.worldBounds.set(0, -400, ]] .. worldWidth .. [[, 3400);
        try { FlxG.camera.pixelPerfectRender = true; } catch (e:Dynamic) {}]])

    playMusic('angelisland', 1, true)
end

function onUpdate(elapsed)
    updateBackgrounds(elapsed)
    updateLoops()
    updateRings()
    updateCharOrder()
    updateCutscene(elapsed)

    if getPropertyFromClass('flixel.FlxG', 'keys.justPressed.F2') then
        setCollisionsVisible(not showCollisions)
    end
    if allowRuntimeSwitch and getPropertyFromClass('flixel.FlxG', 'keys.justPressed.F3') then
        switchStageMode()
    end
end

function onUpdatePost(elapsed)
    applyForcedPositions()
end

function onEvent(name, value1, value2)
    if name == 'Change Character' then applyForcedPositions() end
end

function onTweenCompleted(tag)
    if tag == 'fakerCamDrift' then cutscene.camDone = true end
end

function onTimerCompleted(tag)
    if tag == 'fakerStartSong' and cutscene.state == 'looking' then startSongNow() end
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
