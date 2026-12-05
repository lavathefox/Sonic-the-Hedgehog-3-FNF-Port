local splitStep = 910
local endStep = -1
local splitEnd = 1040
local keepHidden = false
local tweenTime = 0.6
local exitTime = 0.9
local active = false
local finished = false

function onCreate()
    setVar('splitTime', tweenTime)
    setVar('splitExitTime', exitTime)
    setVar('splitKeepHidden', keepHidden)
end

function onStepHit()
    if curStep >= splitStep and not active and not finished then
        active = true
        openSplit()
    end

    if not active or finished then return end

    if splitEnd > splitStep and curStep >= splitEnd then
        finished = true
        exitSplit()
    elseif endStep > splitStep and curStep >= endStep then
        finished = true
        closeSplit()
    end
end

function onSplitClosed()
    active = false
end

function onUpdatePost(elapsed)
    if not active then return end

    runHaxeCode([[
        var cam = game.camGame;
        var split = game.variables.get('camSplit');
        var left = game.variables.get('splitLeft');
        var right = game.variables.get('splitRight');
        if (split == null) return;

        var b = game.boyfriend;
        var pb = b.getMidpoint();
        left.setPosition(
            pb.x + 110 - (b.cameraPosition[0] - game.boyfriendCameraOffset[0]),
            pb.y - 140 + b.cameraPosition[1] + game.boyfriendCameraOffset[1]
        );

        var d = game.dad;
        var pd = d.getMidpoint();
        right.setPosition(
            pd.x + 150 + d.cameraPosition[0] + game.opponentCameraOffset[0],
            pd.y - 140 + d.cameraPosition[1] + game.opponentCameraOffset[1]
        );

        split.zoom = cam.zoom;
        split.followLerp = cam.followLerp;
        split.angle = cam.angle;
    ]])
end

function openSplit()
    runHaxeCode([[
        import flixel.FlxCamera;
        import flixel.FlxObject;
        import flixel.FlxSprite;
        import flixel.tweens.FlxTween;
        import flixel.tweens.FlxEase;

        var cam = game.camGame;
        var half = FlxG.width / 2;
        var time = game.variables.get('splitTime');

        var split = new FlxCamera(FlxG.width, 0, half, FlxG.height);
        split.bgColor = cam.bgColor;
        split.zoom = cam.zoom;

        FlxG.cameras.remove(game.camHUD, false);
        FlxG.cameras.remove(game.camOther, false);
        FlxG.cameras.add(split, false);
        FlxG.cameras.add(game.camHUD, false);
        FlxG.cameras.add(game.camOther, false);

        var left = new FlxObject(0, 0, 1, 1);
        var right = new FlxObject(0, 0, 1, 1);
        cam.target = left;
        split.target = right;
        split.followLerp = cam.followLerp;

        var line = new FlxSprite(FlxG.width, 0).makeGraphic(4, FlxG.height, 0xFF000000);
        line.scrollFactor.set();
        line.cameras = [game.camHUD];
        game.add(line);

        game.variables.set('camSplit', split);
        game.variables.set('splitLeft', left);
        game.variables.set('splitRight', right);
        game.variables.set('splitLine', line);

        for (obj in game.members) {
            if (obj != null && obj != line && obj.cameras != null && obj.cameras.contains(cam))
                obj.cameras = [cam, split];
        }

        FlxTween.num(0, 1, time, {ease: FlxEase.quartOut}, function(v) {
            cam.width = Std.int(FlxG.width - half * v);
            split.x = cam.width;
            line.x = cam.width - 2;
        });
    ]])
end

function closeSplit()
    runHaxeCode([[
        import flixel.tweens.FlxTween;
        import flixel.tweens.FlxEase;

        var cam = game.camGame;
        var split = game.variables.get('camSplit');
        var line = game.variables.get('splitLine');
        var time = game.variables.get('splitTime');
        var half = FlxG.width / 2;
        if (split == null) return;

        FlxTween.num(0, 1, time, {
            ease: FlxEase.quartIn,
            onComplete: function(t) {
                for (obj in game.members) {
                    if (obj != null && obj.cameras != null && obj.cameras.contains(split))
                        obj.cameras = [cam];
                }

                cam.width = FlxG.width;
                cam.target = game.camFollow;

                game.remove(line, true);
                FlxG.cameras.remove(split, true);
                game.variables.remove('camSplit');
                game.variables.remove('splitLeft');
                game.variables.remove('splitRight');
                game.variables.remove('splitLine');
                game.callOnLuas('onSplitClosed', []);
            }
        }, function(v) {
            cam.width = Std.int(half + half * v);
            split.x = cam.width;
            line.x = cam.width - 2;
        });
    ]])
end

function exitSplit()
    runHaxeCode([[
        import flixel.tweens.FlxTween;
        import flixel.tweens.FlxEase;

        var cam = game.camGame;
        var split = game.variables.get('camSplit');
        var line = game.variables.get('splitLine');
        var time = game.variables.get('splitExitTime');
        var hidden = game.variables.get('splitKeepHidden');
        var half = FlxG.width / 2;
        if (split == null) return;

        FlxTween.num(0, 1, time, {
            ease: FlxEase.backIn,
            onComplete: function(t) {
                for (obj in game.members) {
                    if (obj != null && obj.cameras != null && obj.cameras.contains(split))
                        obj.cameras = [cam];
                }

                game.remove(line, true);
                FlxG.cameras.remove(split, true);
                game.variables.remove('camSplit');
                game.variables.remove('splitLeft');
                game.variables.remove('splitRight');
                game.variables.remove('splitLine');

                cam.x = 0;
                cam.width = FlxG.width;
                cam.target = game.camFollow;
                cam.alpha = 1;

                if (hidden) cam.visible = false;
                game.callOnLuas('onSplitClosed', []);
            }
        }, function(v) {
            cam.x = -half * v;
            split.x = half + half * v;
            cam.alpha = 1 - v;
            split.alpha = 1 - v;
            line.alpha = 1 - v;
        });
    ]])
end
