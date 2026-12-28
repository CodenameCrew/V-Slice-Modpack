import Xml;
import funkin.backend.utils.XMLUtil;
import haxe.io.Path;
import flixel.FlxObject;
import funkin.backend.MusicBeatState;

var characters = [null];
var __rawCharList = Paths.getFolderContent('data/players').map((a) -> Path.withoutExtension(a));
// trace(__rawCharList);
for (i in __rawCharList) {
    var __xml = Xml.parse(Assets.getText(Paths.xml('players/' + i))).firstElement();
    var xml /* the real one */ = __xml.elementsNamed('charSelect').array[0];
    
    var __targetPosition = Std.int(xml.get('position'));

    while (characters[__targetPosition] != null) {
        __targetPosition += 1;
    }

    characters[__targetPosition] = {
        name: i,
        icon: null,
        bf: xml.elementsNamed('sprite').array[0] != null ? XMLUtil.createSpriteFromXML(xml.elementsNamed('sprite').array[0], 'menus/charselect/characters/', 0) : null,
        gf: xml.elementsNamed('gf').array[0] != null ? XMLUtil.createSpriteFromXML(xml.elementsNamed('gf').array[0], 'menus/charselect/characters/', 0) : null
    };

    if (characters[__targetPosition].gf != null) {
        characters[__targetPosition].gf.extra['evilX'] = characters[__targetPosition].gf.offset.x;
        characters[__targetPosition].gf.extra['evilY'] = characters[__targetPosition].gf.offset.y;
    }
}

var curSelected = -1;
var curSelectedX = 0;
var curSelectedY = 0;
var selectionWrap = 3;
var tileSizeX = 107;
var tileSizeY = 105;
var tileOffsetX = -21;
var tileOffsetY = -68;

var lockShader = new FunkinShader('
#pragma header
void main() {
    gl_FragColor = texture2D(bitmap, openfl_TextureCoordv);
    if (gl_FragColor.a > 0.0) {
        float luma = gl_FragColor.g / gl_FragColor.a;
        gl_FragColor.rgb = mix(
            openfl_ColorMultiplierv.rgb,
            vec3(floor(luma + 0.5)),
            abs(luma - 0.5) * 2.0
        ) * gl_FragColor.a;
    }
    gl_FragColor *= openfl_Alphav;
}
');
var lockColors = [
    0x31f2a5, 0x20eccd, 0x24d9e8, 0x209bdd, 0x2362c9, 0x243fb9
];

// KILL FUNKIN CREW
var lockColorOrder = [
    0, 1, 2,
    1, 2, 3,
    3, 4, 5,
    ///////
    5, 4, 3,
    4, 3, 2,
    2, 1, 0
];

var pixelShader = new FunkinShader('
#pragma header
uniform float size;
void main() {
    if (size <= 0.0) {
        gl_FragColor = texture2D(bitmap, openfl_TextureCoordv);
        return;
    }
    gl_FragColor = texture2D(bitmap, floor(openfl_TextureCoordv * openfl_TextureSize / size) / (openfl_TextureSize / size));
}
');
pixelShader.size = 0;

// i hate not having filters man
// KILL FUNKIN CREW
final borderSize = 1.4;
final iconOnDraw = (i) -> {
    i.x += 4; i.y += 5;
    i.setColorTransform(0, 0, 0, 0.5);
    for (j in 0...8) {
        i.frameOffset.x += borderSize * Math.cos(j * Math.PI * 0.25);
        i.frameOffset.y += borderSize * Math.sin(j * Math.PI * 0.25);
        i.draw();
        i.frameOffset.x -= borderSize * Math.cos(j * Math.PI * 0.25);
        i.frameOffset.y -= borderSize * Math.sin(j * Math.PI * 0.25);
    }
    i.x -= 4; i.y -= 5;
    i.setColorTransform(0, 0, 0, 1, 255, 255, 255);
    for (j in 0...8) {
        i.frameOffset.x += borderSize * Math.cos(j * Math.PI * 0.25);
        i.frameOffset.y += borderSize * Math.sin(j * Math.PI * 0.25);
        i.draw();
        i.frameOffset.x -= borderSize * Math.cos(j * Math.PI * 0.25);
        i.frameOffset.y -= borderSize * Math.sin(j * Math.PI * 0.25);
    }
    i.setColorTransform();
    i.draw();
}

// icons and locks go here cus im lazy
var icons = new FlxTypedGroup();
var cursorGroup = new FlxSpriteGroup();
var characterGroup = new FlxSpriteGroup();

var barThing = new FunkinSprite().makeSolid(FlxG.width + 100, 100, -1);
barThing.color = 0x4173be;
barThing.blend = BlendMode.MULTIPLY;

var nametag = new FunkinSprite();
nametag.shader = pixelShader;

var iconsCam = new FlxCamera(); // this SUCKSSSSS
var overlayCam = new FlxCamera();

var defaultCharacter = new FunkinSprite(0, 0, Paths.image('menus/charselect/defaultCharacter'));
defaultCharacter.antialiasing = true;
defaultCharacter.addAnim('idle',    'idle',             24, true,  true, null, null, null, null, true);
defaultCharacter.addAnim('in',      'slidein',          24, false, true, null, null, null, null, true);
defaultCharacter.addAnim('out',     'slideout',         24, false, true, null, null, null, null, true);
defaultCharacter.addAnim('deny',    'cannot select',    24, false, true, null, null, null, null, true);
defaultCharacter.playAnim('in', true);
defaultCharacter.kill(); // kys immediately

var sounds = {
    select: FlxG.sound.load(Paths.sound('char-select/select'), Options.volumeSFX),
    confirm: FlxG.sound.load(Paths.sound('char-select/confirm'), Options.volumeSFX),
    locked: FlxG.sound.load(Paths.sound('char-select/locked'), Options.volumeSFX),

    // mispelled cus stupid syntax highlighting
    statix: FlxG.sound.load(Paths.sound('char-select/static'), Options.volumeSFX),
};
sounds.statix.looped = true;

var camFollow = new FlxObject(0, 0, 0, 0);
var iconsCamFollow = new FlxObject(0, 0, 0, 0);

function create() {
    FlxG.cameras.add(iconsCam, false);
    FlxG.cameras.add(overlayCam, false);

    iconsCam.bgColor = overlayCam.bgColor = 0;

    // these things dont need to move
    var bg = new FunkinSprite(-153, -140, Paths.image('menus/charselect/char-select-bg'));
    bg.scrollFactor.set(0.1, 0.1);
    bg.antialiasing = true;
    add(bg);

    var crowd = new FunkinSprite(28, 0, Paths.image('menus/charselect/crowd'));
    crowd.scrollFactor.set(0.3, 0.3);
    crowd.antialiasing = true;
    crowd.addAnim('idle', 'crowd', crowd.library.frameRate, true);
    crowd.playAnim('idle', true);
    add(crowd);

    var stage = new FunkinSprite(-2, 1, Paths.image('menus/charselect/char-select-stage'));
    stage.antialiasing = true;
    stage.addAnim('idle', 'stage full', stage.library.frameRate, true);
    stage.playAnim('idle', true);
    add(stage);

    for (i in 0...2) {
        var light = new FunkinSprite(FlxG.width * 0.5 + (310 * (i * 2 - 1)), 250 - (i * 10) /* bf's is 10px higher???*/, Paths.image('menus/charselect/char-light'));
        light.antialiasing = true;
        light.x -= light.width * 0.5;
        add(light);
    }

    add(characterGroup);
    add(defaultCharacter);

    var curtains = new FunkinSprite(-212, -99, Paths.image('menus/charselect/curtains'));
    curtains.antialiasing = true;
    curtains.scrollFactor.set(1.4, 1.4);
    add(curtains);

    add(barThing);
    barThing.scrollFactor.set();

    add(nametag);
    nametag.scrollFactor.set();

    var speakers = new FunkinSprite(0, 0, Paths.image('menus/charselect/speakers'));
    speakers.antialiasing = true;
    speakers.addAnim('idle', speakers.library.timeline.name, stage.library.frameRate, false);
    speakers.playAnim('idle', true);

    // first ever time i use this
    speakers.beatAnims.push({
        name: 'idle', forced: true
    });
    speakers.beatInterval = 1;

    speakers.scrollFactor.set(1.8, 1.8);
    speakers.scale.set(1.05, 1.05);
    add(speakers);

    var dipshit = new FunkinSprite(0, 0, Paths.image('menus/charselect/dipshit-text'));
    dipshit.antialiasing = true;
    dipshit.addAnim('idle', 'dipshit loop', 24, true);
    dipshit.playAnim('idle', true);
    dipshit.scrollFactor.set();
    add(dipshit);

    var iconAmount = Math.ceil(characters.length / (selectionWrap * selectionWrap)) * (selectionWrap * selectionWrap);

    for (i in 0...iconAmount) {
        var isLock = (characters[i] == null);
        var spr = new FunkinSprite();

        if (!isLock) {
            var char = characters[i];
            var imagePath = Paths.image('menus/freeplay/icons/${char.name}');
            spr.loadSprite(imagePath);
            spr.addAnim('idle', 'idle', 12, true);
            spr.addAnim('confirm', 'confirm0', 12, false);
            spr.addAnim('confirm-loop', 'confirm-hold', 12, true);
            spr.addAnim('deconfirm', 'confirm0', 12, false);
            spr.playAnim('idle', true);
            spr.scale.set(2, 2);
            spr.updateHitbox();

            spr.animation.onFinish.add((a) -> {
                if (a == 'deconfirm') spr.playAnim('idle', true);
            });
        } else {
            spr.loadSprite(Paths.image('menus/charselect/locks'));
            spr.addAnim('deselect', 'lock', 24, true, false, [0, 1, 2]);
            spr.addAnim('select', 'lock', 24, false, false, [3, 4, 5, 6, 7, 8]);
            spr.addAnim('locked', 'lock', 24, false, false, [for (i in 9...20) i]);
            spr.playAnim('deselect', true);
            spr.shader = lockShader;
            spr.color = lockColors[lockColorOrder[FlxMath.wrap(i, 0, lockColorOrder.length - 1)]];
            spr.antialiasing = true;
        }

        spr.setPosition(
            ((i % selectionWrap) - 1) * tileSizeX + FlxG.width * 0.5 + tileOffsetX,
            (Math.floor(i / selectionWrap) - 1) * tileSizeY + FlxG.height * 0.5 + tileOffsetY
        );
        spr.x -= spr.width * 0.5;
        spr.y -= spr.height * 0.5;

        icons.add(spr);
    }
    add(icons);
    icons.camera = iconsCam;

    camFollow.screenCenter();
    iconsCamFollow.screenCenter();
    FlxG.camera.follow(camFollow, null, 0.02);
    iconsCam.follow(iconsCamFollow, null, 0.6);

    iconsCam.height = tileSizeY * (selectionWrap + 0.5);
    iconsCam.y = (FlxG.height - iconsCam.height) * 0.5 + (tileOffsetY * 0.85);
    iconsCam.targetOffset.y = iconsCam.y;
    iconsCam.snapToTarget();

    add(cursorGroup);
    cursorGroup.scrollFactor.set();
    for (i in [
        {color: 0x3C74F7},
        {color: 0x3EBBFF},
        {color: 0xFFFF00}
    ]) {
        var cursor = new FunkinSprite(0, 0, Paths.image('menus/charselect/char-selector'));
        cursorGroup.add(cursor);
        cursor.blend = BlendMode.SCREEN;
        cursor.antialiasing = true;
        cursor.color = i.color;
        cursor.extra['ogColor'] = i.color; // KILL FUNKIN CREW
    }
    cursorGroup.members[2].blend = null;

    var __index = -1;
    while (__index++ < characters.length) {
        if (characters[__index] != null && characters[__index].name == freeplayCurCharacter) {
            curSelected = __index;
            curSelectedX = curSelected % selectionWrap;
            curSelectedY = Math.floor(curSelected / selectionWrap);
            break;
        }
    }
    changeSelection(0, 0, true);

    FlxG.camera.followEnabled = false;
    FlxG.camera.scroll.y -= 100;
    FlxTween.tween(FlxG.camera.scroll, {y: 0}, 1.5, {
        ease: FlxEase.expoOut, 
        onComplete: (_) -> {
            FlxG.camera.followEnabled = true;
        }
    });

    CoolUtil.playMusic(Paths.music('stay-funky'));
}

function doBackTrans(after) {
    // hsript :(
    var after = after;

    var overlay = new FunkinSprite();
    add(overlay);
    overlay.makeSolid(FlxG.width, FlxG.height, -1);
    overlay.screenCenter();
    overlay.scrollFactor.set();
    overlay.color = 0x000000;
    overlay.blend = BlendMode.SUBTRACT;
    overlay.camera = overlayCam;
    FlxTween.color(overlay, 0.4, 0xFF000000, 0xFFff7f00, {
        startDelay: 0.1,
        ease: FlxEase.sineIn,
        onComplete: (_) -> {
            FlxTween.color(overlay, 0.3, 0xFFff7f00, 0xFFffffff);
        }
    });

    FlxG.camera.followEnabled = false;
    FlxTween.cancelTweensOf(FlxG.camera.scroll);
    FlxTween.tween(FlxG.camera.scroll, {y: FlxG.camera.scroll.y - 200}, 0.8, {
        ease: FlxEase.backIn, 
        onComplete: (_) -> {
            FlxG.switchState(new ModState('VSliceFreeplay', {doOpeningFade: true}));
        }
    });
    
}

// left, down, up, right
var timeHolding = [0, 0, 0, 0];
var threshold = 1;
function stepHit(s) {
    // avoid bugs with diagonals
    if (!enableControls || selected) return;
    var __x = 0, __y = 0;
    if (timeHolding[0] >= threshold) { __x += -1; }
    if (timeHolding[1] >= threshold) { __y +=  1; }
    if (timeHolding[2] >= threshold) { __y += -1; }
    if (timeHolding[3] >= threshold) { __x +=  1; }
    if (__x != 0 || __y != 0) {
        changeSelection(__x, __y);
    }
}


var snapCursor = true;
var __timer = 0;
var selected = false;
var enableControls = true;
var selectTimer = -1;
var stupidExtraCursorAnimTimerThatIHateNoIWillNotMakeSeparateSpritesForIt = 0;
var didy = false; // red
function update(elapsed) {
    if (!enableControls) return;
    if (controls.BACK) {
        if (!selected) {
            CoolUtil.playMenuSFX(2).persist = true;
            FlxG.sound.music.stop();
            doBackTrans();
            enableControls = false;
            return;
        } else {
            selected = false;
            icons.members[curSelected].playAnim('deconfirm', true, null, true);

            var char = characters[curSelected];
            if (char.bf != null) char.bf.playAnim('deselect', true, null);
            if (char.gf != null) char.gf.playAnim('deselect', true, null);

            FlxTween.cancelTweensOf(FlxG.sound.music);
            FlxTween.tween(FlxG.sound.music, {pitch: 1.0, volume: 1.0}, 1, {ease: FlxEase.quartInOut});

            didy = true;
            stupidExtraCursorAnimTimerThatIHateNoIWillNotMakeSeparateSpritesForIt = 0.2;

            selectTimer = -1;
        }
    }

    if (selected) {
        selectTimer = Math.max(selectTimer - elapsed, 0);
        if (selectTimer == 0) {
            freeplayCurCharacter = characters[curSelected].name;
            doBackTrans();
            enableControls = false;
        }
        return;
    }

    // avoid bugs with diagonals
    var __x = 0, __y = 0;
    if (controls.LEFT_P)  { __x += -1; }
    if (controls.DOWN_P)  { __y +=  1; }
    if (controls.UP_P)    { __y += -1; }
    if (controls.RIGHT_P) { __x +=  1; }
    if (__x != 0 || __y != 0) {
        changeSelection(__x, __y);
    }

    if (controls.LEFT)  timeHolding[0] += elapsed; else timeHolding[0] = 0;
    if (controls.DOWN)  timeHolding[1] += elapsed; else timeHolding[1] = 0;
    if (controls.UP)    timeHolding[2] += elapsed; else timeHolding[2] = 0;
    if (controls.RIGHT) timeHolding[3] += elapsed; else timeHolding[3] = 0;


    if (controls.ACCEPT) {
        // its a lock
        if (characters[curSelected] == null) {
            icons.members[curSelected].playAnim('locked', true);
            sounds.locked.play(true);
            defaultCharacter.playAnim('deny', true);
            didy = true;
            stupidExtraCursorAnimTimerThatIHateNoIWillNotMakeSeparateSpritesForIt = 0.2;
        } else {
            selected = true;
            sounds.confirm.play(true);
            icons.members[curSelected].playAnim('confirm', true);

            var char = characters[curSelected];
            if (char.bf != null) char.bf.playAnim('select', true, 'LOCK');
            if (char.gf != null) char.gf.playAnim('select', true, 'LOCK');

            FlxTween.tween(FlxG.sound.music, {pitch: 0.1}, 1, {ease: FlxEase.quadInOut});
            FlxTween.tween(FlxG.sound.music, {volume: 0.0}, 1.5, {ease: FlxEase.quadInOut});

            selectTimer = 1.5;
            didy = false;
            stupidExtraCursorAnimTimerThatIHateNoIWillNotMakeSeparateSpritesForIt = 0.2;
        }
    }
}
// i like splitting visual-heavy and control-heavy parts into the 2 functions
var nameTagBullShitTimer = 0;
function postUpdate(elapsed) {
    nameTagBullShitTimer = Math.max(nameTagBullShitTimer - elapsed * 8, 0);
    pixelShader.size = (1 + Math.cos(Math.floor(__timer * 24) * 3)) * 4 * (Math.floor(nameTagBullShitTimer * 3) / 3);

    barThing.screenCenter();
    barThing.y = 40 + Math.cos(Math.floor(__timer * 24) * 34);
    camFollow.screenCenter();
    camFollow.x += (curSelectedX - 1)                   * 5;
    camFollow.y += ((curSelectedY % selectionWrap) - 1) * 5;
    iconsCamFollow.y = FlxG.height * 0.5 + tileSizeY * Math.floor(curSelectedY / selectionWrap) * selectionWrap;

    final newX = FlxG.width  * 0.5 + ((curSelectedX - 1) * tileSizeX + tileOffsetX);
    final newY = FlxG.height * 0.5 + (((curSelectedY % selectionWrap) - 1) * tileSizeY + tileOffsetY);
    
    // anything to not use flxtween
    cursorGroup.members[2].color = FlxColor.fromRGB(255, 255 - 51 * (1 - Math.abs(FlxMath.mod(__timer * 5, 2) - 1)), 0);
    cursorGroup.members[2].x = lerp(cursorGroup.members[2].x, newX - cursorGroup.members[2].width  * 0.5, snapCursor ? 1 : 0.6);
    cursorGroup.members[2].y = lerp(cursorGroup.members[2].y, newY - cursorGroup.members[2].height * 0.5, snapCursor ? 1 : 0.6);

    cursorGroup.members[1].x = lerp(cursorGroup.members[1].x, newX - cursorGroup.members[1].width  * 0.5, snapCursor ? 1 : 0.4);
    cursorGroup.members[1].y = lerp(cursorGroup.members[1].y, newY - cursorGroup.members[1].height * 0.5, snapCursor ? 1 : 0.4);

    cursorGroup.members[0].x = lerp(cursorGroup.members[0].x, newX - cursorGroup.members[0].width  * 0.5, snapCursor ? 1 : 0.2);
    cursorGroup.members[0].y = lerp(cursorGroup.members[0].y, newY - cursorGroup.members[0].height * 0.5, snapCursor ? 1 : 0.2);

    stupidExtraCursorAnimTimerThatIHateNoIWillNotMakeSeparateSpritesForIt = Math.max(stupidExtraCursorAnimTimerThatIHateNoIWillNotMakeSeparateSpritesForIt - elapsed, 0);
    if (stupidExtraCursorAnimTimerThatIHateNoIWillNotMakeSeparateSpritesForIt == 0) {
        if (cursorGroup.members[1].color != cursorGroup.members[1].extra['ogColor']) {
            cursorGroup.members[1].color = cursorGroup.members[1].extra['ogColor'];
            cursorGroup.members[0].color = cursorGroup.members[0].extra['ogColor'];
            cursorGroup.members[1].blend = cursorGroup.members[0].blend = BlendMode.SCREEN;
        }
    } else {
        cursorGroup.members[2].color = didy ? 0xff0000 : 0x00ff00;
        if (Math.floor(__timer * 24) % 2 == 1) {
            cursorGroup.members[2].color = 0xffffff;
        }
        cursorGroup.members[1].blend = cursorGroup.members[0].blend = null;
        cursorGroup.members[1].color = cursorGroup.members[0].color = didy ? 0xffff00 : 0x3ebbff;

        for (i in cursorGroup.members) {
            i.x = newX - i.width  * 0.5;
            i.y = newY - i.height * 0.5;
        }
        cursorGroup.members[2].x += Math.sin(Math.floor(__timer * 24) * 16) * 3;
        cursorGroup.members[2].y += Math.cos(Math.floor(__timer * 24) * 17) * 3;
    }

    if (snapCursor) {
        snapCursor = false;
    }
    __timer += elapsed;

    characterGroup.forEachAlive((a) -> {
        if (a.isAnimFinished()) {
            switch (a.getAnimName()) {
                case 'out': a.kill();
                case 'in': dance(a);
            }
        }
    });

    if (defaultCharacter.isAnimFinished()) {
        switch (defaultCharacter.getAnimName()) {
           case 'out': defaultCharacter.kill();
           case 'in' | 'deny': defaultCharacter.playAnim('idle', true);
        }
    }
}

// I'M SO MAD.
function beatHit(b) {
    var char = characters[curSelected];
    if (char == null) return;
    if (char.bf != null) dance(char.bf);
    if (char.gf != null) dance(char.gf);
}

function dance(spr:FunkinSprite) {
    if (spr.lastAnimContext == 'DANCE' || spr.lastAnimContext == null && spr.isAnimFinished() && ((curBeat + spr.beatOffset) % spr.beatInterval == 0)) {
        final poop = spr.beatAnims[FlxMath.wrap(curBeat, 0, spr.beatAnims.length - 1)];
        spr.playAnim(poop.name, poop.forced, 'DANCE');
    }
}

function changeSelection(x, y, ?forceChars) {
    forceChars ??= false;
    if (x != 0 || y != 0) {
        sounds.select.play(true);
    }

    curSelectedX = FlxMath.wrap(curSelectedX + x, 0, selectionWrap - 1);
    curSelectedY = FlxMath.wrap(curSelectedY + y, 0, Math.ceil(characters.length / (selectionWrap * selectionWrap)) * selectionWrap - 1);

    final pastSelected = curSelected;
    curSelected = curSelectedX + curSelectedY * selectionWrap;

    final pastIsLock = (characters[pastSelected] == null);
    final isLock = (characters[curSelected] == null);

    if (icons.members[pastSelected] != null) {
        if (pastIsLock) icons.members[pastSelected].playAnim('deselect', true);
        else {
            icons.members[pastSelected].scale.set(2, 2);
            icons.members[pastSelected].onDraw = null;
        }
    }
    if (icons.members[curSelected] != null) {
        if (isLock) icons.members[curSelected].playAnim('select', true);
        else {
            icons.members[curSelected].scale.set(2.6, 2.6);
            icons.members[curSelected].onDraw = iconOnDraw;
        }
    }

    if (!isLock || forceChars) {
        var char = characters[curSelected];
        if (char.gf != null && !characterGroup.members.contains(char.gf)) characterGroup.add(char.gf);
        if (char.bf != null && !characterGroup.members.contains(char.bf)) characterGroup.add(char.bf);

        if (!char?.bf.alive) char?.bf.revive();
        if (!char?.gf.alive) char?.gf.revive();

        char?.bf.playAnim('in', true);
        if (char?.gf.hasAnim('in')) char?.gf.playAnim('in', true);
        else {
            if (char.gf != null) {
                FlxTween.cancelTweensOf(char.gf);
                char.gf.alpha = 0;
                char.gf.useRenderTexture = true;
                char.gf.offset.set(char.gf.extra['evilX'] + 200, char.gf.extra['evilY']);
                FlxTween.tween(char.gf, {alpha: 1, "offset.x": char.gf.extra['evilX']}, 0.25, {
                    ease: FlxEase.quartOut
                });
            }
        }

        if (char.bf != null) dance(char.bf);
        if (char.gf != null) dance(char.gf);

    }

    var char = characters[curSelected];
    var coolName = nametag.name;
    if (char != null && Assets.exists(Paths.image('menus/charselect/characters/nametag-' + char.name))) {
        nametag.name = char.name;
    } else {
        nametag.name = '________default';
    }
    if (coolName != nametag.name) {
        if (nametag.name != '________default') nametag.loadSprite(Paths.image('menus/charselect/characters/nametag-' + char.name));
        else nametag.loadSprite(Paths.image('menus/charselect/defaultNametag'));
        nametag.scale.set(0.77, 0.77);
        nametag.updateHitbox();
        nametag.x = FlxG.width * 0.8 - nametag.width * 0.5;
        nametag.y = 90 - nametag.height * 0.5;
        nameTagBullShitTimer = 3;
    }

    if (isLock && !pastIsLock) {
        defaultCharacter.playAnim('in', true);
        if (!defaultCharacter.alive) defaultCharacter.revive();
        sounds.statix.play(true);
    }
    if (!isLock && pastIsLock) {
        defaultCharacter.playAnim('out', true);
        sounds.statix.pause();
    }

    if (forceChars) return;
    if (!pastIsLock && pastSelected > -1) {
        var char = characters[pastSelected];
        char.bf.playAnim('out', true);
        if (char.gf.hasAnim('out')) char.gf.playAnim('out', true);
        else {
            FlxTween.cancelTweensOf(char.gf);
            char.gf.alpha = 1;
            char.gf.useRenderTexture = true;
            char.gf.offset.set(char.gf.extra['evilX'], char.gf.extra['evilY']);
            FlxTween.tween(char.gf, {alpha: 0, "offset.y": char.gf.extra['evilY'] + 200}, 0.3, {
                ease: FlxEase.circOut,
                onComplete: (_) -> {
                    char.gf.kill();
                }
            });
        }
    }
}