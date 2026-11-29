local pulse = 0

function onCreate()
    makeLuaSprite('demoBar', nil, 0, 0)
    makeGraphic('demoBar', 1280, 24, '1E90FF')
    setObjectCamera('demoBar', 'camHUD')
    setScrollFactor('demoBar', 0, 0)
    addLuaSprite('demoBar', true)

    makeLuaText('demoText', 'Sonic 3 FNF - HTML5 Lua', 600, 20, 40)
    setTextSize('demoText', 24)
    setTextBorder('demoText', 2, '000000')
    addLuaText('demoText')

    startTween('barIn', 'demoBar', {alpha = 0.6}, 1.5, {
        ease = 'sineInOut',
        type = 'pingpong',
        onComplete = 'onBarDone'
    })

    runTimer('hello', 2, 3)
    debugPrint('platform: ' .. getBuildTarget())
end

function onTimerCompleted(tag, loops, loopsLeft)
    if tag == 'hello' then
        setTextString('demoText', 'Timer: ' .. (loops - loopsLeft) .. '/' .. loops)
        cameraFlash('camHUD', 'FFFFFF', 0.25)
    end
end

function onTweenCompleted(tag, obj)
    debugPrint('tween finished: ' .. tag .. ' on ' .. obj)
end

function onBeatHit()
    pulse = pulse + 1
    if pulse % 4 == 0 then
        cameraShake('camGame', 0.005, 0.15)
    end
end

function onUpdate(elapsed)
    if keyJustPressed('accept') then
        playSound('confirmMenu', 0.8)
        sonicAddRings(1)
        setTextString('demoText', 'Rings: ' .. sonicGetRings())
    end
    if keyboardJustPressed('SPACE') then
        return Function_Stop
    end
end
