if (PlayState.variation != 'pico') return disableScript();

var picoShit:Character;
// i was gonna add more to this but ran out of ideas
function shiiit() {
    picoShit = new Character(0, 0, boyfriend.curCharacter, true);

    boyfriend.useRenderTexture = true;
    FlxTween.tween(boyfriend, {alpha: 0}, 3, {startDelay: 1, ease: FlxEase.sineIn});
    FlxTween.tween(iconP1, {alpha: 0}, 5, {startDelay: 1, ease: FlxEase.sineIn});

    stage.applyCharStuff(picoShit, "boyfriend");
    picoShit.blend = BlendMode.ADD;
    picoShit.useRenderTexture = true;
    picoShit.alpha = 0;
    FlxTween.tween(picoShit, {alpha: 1}, 2, {ease: FlxEase.sineInOut});
    FlxTween.tween(picoShit, {alpha: 0}, 5, {startDelay: 4, ease: FlxEase.sineIn});
}

function onNoteHit(e) {
    if (e.note.strumLine.ID != 1 || e.note.isSustainNote) return;
    if (picoShit != null) picoShit.playSingAnim(e.direction, '', 'LOCK');
}

function onPlayerMiss(e) {
    if (e.playerID != 1 || e.note.isSustainNote) return;
    if (picoShit != null) picoShit.playSingAnim(e.direction, 'miss', 'LOCK');
}