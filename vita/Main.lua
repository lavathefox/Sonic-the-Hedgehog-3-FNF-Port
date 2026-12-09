local W, H = 960, 544
local colors = { { 0.76, 0.29, 0.6 }, { 0, 1, 1 }, { 0.07, 0.98, 0.02 }, { 0.98, 0.22, 0.25 } }
local bpm, scroll, hitY = 150, 520, 450
local btnMap = { dpleft = 1, dpdown = 2, dpup = 3, dpright = 4, x = 1, a = 2, y = 3, b = 4 }
local state, t, score, combo, health, notes, hits, flash

local function buildChart()
  local list = {}
  local step = 60 / bpm / 2
  for i = 1, 160 do
    list[#list + 1] = { time = 2 + i * step * 2, lane = (i * 7 + math.floor(i / 4)) % 4 + 1, hit = false, missed = false }
  end
  return list
end

local function reset()
  t, score, combo, health = 0, 0, 0, 0.5
  notes, hits, flash = buildChart(), { 0, 0, 0, 0 }, ""
end

local function press(lane)
  hits[lane] = 0.12
  local best, bd
  for _, n in ipairs(notes) do
    if n.lane == lane and not n.hit and not n.missed then
      local d = math.abs(n.time - t)
      if d < 0.16 and (not bd or d < bd) then best, bd = n, d end
    end
  end
  if best then
    best.hit = true
    combo = combo + 1
    if bd < 0.045 then score, flash = score + 350, "SICK!!"
    elseif bd < 0.09 then score, flash = score + 200, "GOOD"
    else score, flash = score + 100, "BAD" end
    health = math.min(1, health + 0.023)
  else
    combo, health = 0, math.max(0, health - 0.04)
  end
end

function love.load()
  love.graphics.setBackgroundColor(0.05, 0.05, 0.12)
  state = "menu"
  reset()
end

function love.gamepadpressed(_, b)
  if state == "menu" then
    if b == "start" or b == "a" then state = "play"; reset() end
  elseif state == "play" then
    if b == "start" then state = "menu" elseif btnMap[b] then press(btnMap[b]) end
  elseif state == "over" and (b == "start" or b == "a") then
    state = "menu"
  end
end

function love.keypressed(k)
  if k == "escape" then love.event.quit() end
end

function love.update(dt)
  if state ~= "play" then return end
  t = t + dt
  for i = 1, 4 do hits[i] = math.max(0, hits[i] - dt) end
  for _, n in ipairs(notes) do
    if not n.hit and not n.missed and t - n.time > 0.16 then
      n.missed, combo = true, 0
      health = math.max(0, health - 0.05)
    end
  end
  if health <= 0 or notes[#notes].time + 1 < t then state = "over" end
end

function love.draw()
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  if state == "menu" then
    g.printf("SONIC THE HEDGEHOG 3 FNF PORT", 0, 180, W, "center")
    g.printf("PS Vita", 0, 230, W, "center")
    g.printf("Pressione START", 0, 300, W, "center")
    return
  end
  local x0 = W / 2 - 2 * 110
  for i = 1, 4 do
    local c = colors[i]
    g.setColor(c[1], c[2], c[3], hits[i] > 0 and 1 or 0.35)
    g.rectangle("fill", x0 + (i - 1) * 110, hitY, 96, 24, 6, 6)
  end
  for _, n in ipairs(notes) do
    if not n.hit and not n.missed then
      local y = hitY - (n.time - t) * scroll
      if y > -40 and y < H + 40 then
        local c = colors[n.lane]
        g.setColor(c[1], c[2], c[3], 1)
        g.rectangle("fill", x0 + (n.lane - 1) * 110, y, 96, 24, 6, 6)
      end
    end
  end
  g.setColor(0.3, 0.3, 0.3, 1)
  g.rectangle("fill", W - 40, 60, 16, 400)
  g.setColor(0.2, 0.9, 0.3, 1)
  g.rectangle("fill", W - 40, 60 + 400 * (1 - health), 16, 400 * health)
  g.setColor(1, 1, 1, 1)
  g.print("Score: " .. score, 20, 20)
  g.print("Combo: " .. combo, 20, 44)
  g.printf(flash, 0, 120, W, "center")
  if state == "over" then
    g.printf("FIM - Score " .. score .. "\nSTART para voltar", 0, 240, W, "center")
  end
end
