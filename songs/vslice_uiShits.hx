var lerpHealth:Float = 1;

function create() {
	camHUD.noFlip = [];
}

function postCreate() {
	comboGroup.setPosition(560, 290);
	healthBar.unbounded = true;
	camHUD.noFlip.push(comboGroup);
	comboGroup.cameras = [camHUD];

	// ripped straight from mnh (i work there) hi
	if (FlxG.save.data.linearIconBop) {
		for (i in iconArray) {
			var iconScale = 1;
			i.bump = () -> {
				iconScale = 1.2;
				i.scale.set(i.defaultScale * iconScale, i.defaultScale * iconScale);
			}
			i.updateBump = () -> {
				iconScale = Math.max(1, iconScale - FlxG.elapsed);
				var scaleX = i.defaultScale * i.frameWidth * iconScale;
				var scaleY = i.defaultScale * i.frameHeight * iconScale;
				i.setGraphicSize(scaleX, scaleY);
				i.updateHitbox();
				i.height = i.defaultScale * i.frameHeight; // FUCK. downscroll
				var diffX = (i.scale.x - i.defaultScale);
				var diffY = (i.scale.y - i.defaultScale);
				i.offset.x -= (i.extraOffsets.x/* + (26 / i.defaultScale)*/) * diffX * (i.isPlayer ? -1 : 1);
				i.offset.y += (i.frameHeight + (i.extraOffsets.y * 0.5)) * diffY * 0.5;
			}
		}
	}

	if (!(PlayState?.SONG?.meta?.customValues?.forceCenterLanes ?? false) // blazin
		&& FlxG.save.data.offcenterLanes) {
		for (i in strumLines.members) {
			for (s in i.members) {
				s.x -= 46;
			}
		}
	}
}

function onCountdown(e) if (e.scale == 0.6) e.scale = 1;

function onPostCountdown(e) {
	var spr = e.sprite;
	if (spr != null) spr.camera = camHUD;

	// prevents tweening the y  - Nex
	var props = e.spriteTween?._propertyInfos;
	if (props != null) for (info in props)
		if (info.field == "y") e.spriteTween._propertyInfos.remove(info);
}

function onPostNoteHit(e) {
	comboGroup.cameras = [camHUD];
	for (i in comboGroup.members) {
		if (camHUD.noFlip.contains(i)) continue;
		camHUD.noFlip.push(i);
	}
}

function onPostRatingsShown(e) {
	if (e.ratingPrefix == 'game/score/') {
		e.numScale *= 0.9;
		e.ratingScale *= 0.9;
	}
	if (e.numberSprite != null) {
		e.numberSprite.y -= 30;
		e.numberSprite.x += 48;
	}
}

function postUpdate(elapsed:Float) {
	lerpHealth = lerp(lerpHealth, health, 0.15);
	healthBar.value = FlxMath.roundDecimal(lerpHealth, 3);

	var i:Int = 0;
	while (i < camHUD.noFlip.length) {
		if (!camHUD.noFlip[i].alive) camHUD.noFlip.remove(camHUD.noFlip[i]);
		else i++;
	}
}