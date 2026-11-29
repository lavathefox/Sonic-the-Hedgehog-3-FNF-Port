-- hold covers (V-Slice Style) made by LavatheFox (me, lol)

colors = {'Purple', 'Blue', 'Green', 'Red'}
dirKeys = {'left', 'down', 'up', 'right'}
sheet = 'rgbHold'
coverScale = 3

-- sprite offsets, hold loop and end splash
holdX, holdY = -40, -41
endX, endY = -55, -61

scorePerSec = 250
dropPenaltyPerSec = -125
dropThresholdMs = 160
healthPerSec = 0.12
grace = 0.1

scoreOn = true
healthOn = true
penaltyOn = true
zeroSustainHealth = true
strumAnimOnEnd = true

debugHold = false

covers = {{}, {}}
ready = false
scoreCarry = 0

function strumRef(side, dir)
	return 'strumLineNotes.members[' .. ((side - 1) * 4 + dir) .. ']'
end

function dbg(msg)
	if debugHold then debugPrint(msg) end
end

function giveScore(n)
	if n >= 0 then n = math.floor(n) else n = math.ceil(n) end
	if n ~= 0 then addScore(n) end
end

function hideCover(c)
	c.active = false
	c.ending = false
	setProperty(c.tag .. '.visible', false)
end

function createCover(side, dir)
	local color = colors[dir + 1]
	local tag = 'holdCover' .. side .. color
	local ref = strumRef(side, dir)
	local name = string.lower(color)

	makeAnimatedLuaSprite(tag, sheet, 0, 0)
	addAnimationByPrefix(tag, 'hold', 'note hold rgb ' .. name, 24, true)
	addAnimationByPrefix(tag, 'end', 'note splash rgb ' .. name, 24, false)
	addLuaSprite(tag, true)
	setObjectCamera(tag, 'hud')
	scaleObject(tag, coverScale, coverScale)
	setProperty(tag .. '.visible', false)

	-- copy the strum's rgb colors onto the cover
	if getProperty(ref .. '.rgbShader') ~= nil then
		local shaderTag = 'rgb_' .. tag
		createInstance(shaderTag, 'shaders.RGBPalette')
		setProperty(shaderTag .. '.r', getProperty(ref .. '.rgbShader.r'))
		setProperty(shaderTag .. '.g', getProperty(ref .. '.rgbShader.g'))
		setProperty(shaderTag .. '.b', getProperty(ref .. '.rgbShader.b'))
		setProperty(tag .. '.shader', instanceArg(shaderTag .. '.shader'), false, true)
	end

	covers[side][dir] = {
		tag = tag, ref = ref, dir = dir,
		active = false, ending = false,
		strumTime = 0, endTime = 0,
		pieceTimer = 0,
		droppedStrumTime = nil
	}
end

function setupCovers()
	if ready then return end
	for side = 1, 2 do
		for dir = 0, 3 do
			createCover(side, dir)
		end
	end
	scoreCarry = 0
	ready = true
end

function onCountdownStarted() setupCovers() end
function onSongStart() setupCovers() end

function onSpawnNotePost(id, noteData, noteType, isSustainNote)
	if zeroSustainHealth and isSustainNote then
		setPropertyFromGroup('notes', id, 'hitHealth', 0)
	end
end

function isEndPiece(id)
	local anim = getProperty('notes.members[' .. id .. '].animation.name')
	return anim ~= nil and stringEndsWith(anim, 'end')
end

function strumAnim(c, anim)
	callMethod(c.ref .. '.playAnim', {anim, true})
end

function completeHold(side, c)
	c.pieceTimer = 0
	if not c.active then return end

	c.droppedStrumTime = c.strumTime
	dbg('hold complete lane ' .. c.dir .. ' side ' .. side)

	if side == 2 then
		c.active = false
		c.ending = true
		playAnim(c.tag, 'end', true)

		if strumAnimOnEnd then
			if keyPressed(dirKeys[c.dir + 1]) then strumAnim(c, 'pressed')
			else strumAnim(c, 'static') end
		end
	else
		hideCover(c)
	end
end

function dropHold(c)
	if not c.active and c.pieceTimer <= 0 then return end

	local penalty = 0
	if penaltyOn and c.endTime > 0 then
		local left = c.endTime - getSongPosition()
		if left > dropThresholdMs then
			penalty = dropPenaltyPerSec * left / 1000
			giveScore(penalty)
		end
	end

	dbg('hold drop lane ' .. c.dir .. ' penalty ' .. penalty)

	c.droppedStrumTime = c.strumTime
	c.pieceTimer = 0
	hideCover(c)

	callOnLuas('onHoldDrop', {c.dir, penalty})
end

function startHold(c, strumTime, length)
	c.active = true
	c.ending = false
	c.strumTime = strumTime
	c.endTime = (length > 0) and (strumTime + length) or 0
	c.droppedStrumTime = nil
	setProperty(c.tag .. '.visible', true)
	playAnim(c.tag, 'hold', true)

	dbg('hold start lane ' .. c.dir .. ' strum ' .. strumTime .. ' end ' .. c.endTime)
end

function headHit(side, id, dir)
	if not ready then return end

	local c = covers[side][dir]
	if c == nil then return end

	local length = getPropertyFromGroup('notes', id, 'sustainLength') or 0
	if length <= 0 then return end

	local strumTime = getPropertyFromGroup('notes', id, 'strumTime') or getSongPosition()
	startHold(c, strumTime, length)

	if side == 2 then c.pieceTimer = grace end
end

function sustainHit(side, id, dir)
	if not ready then return end

	local c = covers[side][dir]
	if c == nil then return end

	local parent = 'notes.members[' .. id .. '].parent'
	local strumTime = getProperty(parent .. '.strumTime')

	-- already dropped this one, ignore its leftover pieces
	if c.droppedStrumTime ~= nil and strumTime ~= nil and c.droppedStrumTime == strumTime then
		return
	end

	if side == 2 then c.pieceTimer = grace end

	if isEndPiece(id) then
		completeHold(side, c)
	elseif not c.active and not c.ending then
		local length = getProperty(parent .. '.sustainLength') or 0
		startHold(c, strumTime or getSongPosition(), length)
	end
end

function goodNoteHit(id, direction, noteType, isSustain)
	if isSustain then sustainHit(2, id, direction)
	else headHit(2, id, direction) end
end

function opponentNoteHit(id, direction, noteType, isSustain)
	if isSustain then sustainHit(1, id, direction)
	else headHit(1, id, direction) end
end

function noteMiss(id, direction, noteType, isSustain)
	if not ready or direction == nil then return end

	local c = covers[2][direction]
	if c ~= nil then dropHold(c) end
end

function onUpdatePost(elapsed)
	if not ready then return end

	local botplay = getProperty('cpuControlled')
	local songPos = getSongPosition()
	local held = 0

	for side = 1, 2 do
		for dir = 0, 3 do
			local c = covers[side][dir]

			if side == 2 then
				c.pieceTimer = math.max(0, c.pieceTimer - elapsed)
			end

			local holding = c.active or c.pieceTimer > 0

			-- let go of the key = drop
			if holding and side == 2 and not botplay
			   and songPos > c.strumTime
			   and not keyPressed(dirKeys[dir + 1]) then
				dropHold(c)
				holding = false
			end

			if c.active and c.endTime > 0 and songPos >= c.endTime then
				completeHold(side, c)
				holding = false
			end

			if holding and side == 2 and not botplay then
				held = held + 1
			end

			if c.ending and getProperty(c.tag .. '.animation.finished') then
				hideCover(c)
			end

			local show = c.active or c.ending
			local alpha = getProperty(c.ref .. '.alpha')

			if getProperty(c.ref .. '.visible') == false or alpha <= 0 then
				show = false
			end

			setProperty(c.tag .. '.visible', show)

			if show then
				local ox, oy = holdX, holdY
				if c.ending then ox, oy = endX, endY end

				setProperty(c.tag .. '.x', getProperty(c.ref .. '.x') + ox)
				setProperty(c.tag .. '.y', getProperty(c.ref .. '.y') + oy)
				setProperty(c.tag .. '.alpha', alpha)
			end
		end
	end

	setVar('vsliceHolding', held)

	if held > 0 then
		if scoreOn then
			scoreCarry = scoreCarry + scorePerSec * elapsed * held
			local whole = math.floor(scoreCarry)
			if whole >= 1 then
				scoreCarry = scoreCarry - whole
				giveScore(whole)
			end
		end

		if healthOn then
			addHealth(healthPerSec * elapsed * held)
		end
	else
		scoreCarry = 0
	end
end

function onPause()
	if not ready then return end

	for side = 1, 2 do
		for dir = 0, 3 do
			setProperty(covers[side][dir].tag .. '.visible', false)
		end
	end
end
