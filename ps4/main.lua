local W, H = size()
local masks = {0x80, 0x40, 0x10, 0x20}
local colors = {{194, 75, 153}, {0, 255, 255}, {18, 250, 5}, {249, 57, 63}}
local laneW, noteH, gap = 140, 56, 12
local baseX = (W - (laneW + gap) * 4) // 2
local hitY = H - 240
local speed = 0.8
local window = 160
local pattern = {1, 3, 2, 4, 1, 2, 3, 4, 2, 2, 3, 3, 4, 1, 4, 1}
local notes, songTime, prev, score, combo, health, flash

local function reset()
    notes = {}
    for i = 1, 64 do
        notes[i] = {t = 2000 + (i - 1) * 250, lane = pattern[(i - 1) % #pattern + 1], done = false}
    end
    songTime, prev, score, combo, health = 0, 0, 0, 0, 50
    flash = {0, 0, 0, 0}
end

local function laneX(lane)
    return baseX + (lane - 1) * (laneW + gap)
end

reset()
quit = false

function update(dt)
    local ms = dt * 1000
    songTime = songTime + ms
    local cur = pad()
    local pressed = cur & ~prev
    prev = cur
    if (pressed & 0x8) ~= 0 then
        quit = true
        return
    end
    for lane = 1, 4 do
        if flash[lane] > 0 then
            flash[lane] = flash[lane] - ms
        end
        if (pressed & masks[lane]) ~= 0 then
            local best, bestDiff
            for _, n in ipairs(notes) do
                if not n.done and n.lane == lane then
                    local diff = math.abs(n.t - songTime)
                    if diff <= window and (not bestDiff or diff < bestDiff) then
                        best, bestDiff = n, diff
                    end
                end
            end
            if best then
                best.done = true
                score = score + math.floor(350 - bestDiff)
                combo = combo + 1
                health = math.min(100, health + 2)
                flash[lane] = 120
            end
        end
    end
    local finished = true
    for _, n in ipairs(notes) do
        if not n.done then
            finished = false
            if n.t < songTime - window then
                n.done = true
                combo = 0
                health = health - 5
            end
        end
    end
    if health <= 0 or (finished and songTime > notes[#notes].t + 1500) then
        reset()
    end
end

function draw()
    clear(20, 20, 30)
    local totalW = (laneW + gap) * 4 - gap
    for lane = 1, 4 do
        local c = colors[lane]
        local x = laneX(lane)
        rect(x, 0, laneW, H, 32, 32, 44)
        local f = flash[lane] > 0 and 255 or 90
        rect(x, hitY, laneW, noteH, c[1] * f // 255, c[2] * f // 255, c[3] * f // 255)
    end
    for _, n in ipairs(notes) do
        if not n.done then
            local y = hitY - (n.t - songTime) * speed
            if y > -noteH and y < H then
                local c = colors[n.lane]
                rect(laneX(n.lane), y, laneW, noteH, c[1], c[2], c[3])
            end
        end
    end
    rect(baseX, 40, totalW, 24, 70, 0, 0)
    rect(baseX, 40, totalW * health / 100, 24, 0, 200, 0)
    for i = 1, math.min(combo, 30) do
        rect(baseX + (i - 1) * 20, 76, 16, 16, 255, 220, 0)
    end
    local s = math.min(score // 100, 120)
    for i = 1, s do
        rect(baseX + (i - 1) * 8, 104, 6, 10, 0, 160, 255)
    end
end
