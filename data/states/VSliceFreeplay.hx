import funkin.backend.MusicBeatState;
import funkin.backend.chart.Chart;
import funkin.menus.FreeplaySonglist;
import funkin.menus.StoryWeeklist;
import funkin.backend.system.Control;
import funkin.backend.TurboControls;
import funkin.backend.TurboBasic;
import flixel.math.FlxRect;
import funkin.backend.system.framerate.Framerate;
import funkin.savedata.FunkinSave;
import flixel.graphics.frames.FlxAtlasFrames;
import haxe.ds.StringMap;
import openfl.filters.GlowFilter;

import Capsule;
import ScoreCounter;
import LetterSort;

// turbo controls, used in options menu, useful for repeating keys
var upTurboControl = new TurboControls([Control.UP]);
var downTurboControl = new TurboControls([Control.DOWN]);
var turboBasics = [upTurboControl, downTurboControl];
var capsuleGroup = new FlxSpriteGroup();
var fpList = FreeplaySonglist.get();
var swList = StoryWeeklist.get(null, false);
var character = freeplayCurCharacter;
var __characterXML = Xml.parse(Assets.getText(Paths.xml('players/' + character))).firstElement();
var xml = null;
if (__characterXML != null) {
    for (i in __characterXML.elementsNamed('freeplay')) {
        xml = i;
    }
}
function getStyleKey(k, d) {
    if (xml != null) return xml?.elementsNamed('style')?.array[0]?.get(k) ?? d;
    return d;
}

var finalSongList = [];

var albumDatas = [
    '__placeholder__' => {
        image: 'menus/freeplay/album-placeholder',
        text: 'menus/freeplay/albums/volume1-text',
        data: {
            albumTitleOffsets: [8, 0]
        }
    }
];
for (i in Paths.getFolderContent('images/menus/freeplay/albums/')) {
    if (!StringTools.endsWith(i, '.json')) continue;
    var json = CoolUtil.parseJson('assets/images/menus/freeplay/albums/' + i);
    final key = i.substr(0, i.length - 5);

    // albumArtAsset and albumTitleAsset currently go unused
    albumDatas.set(key, {
        image: 'menus/freeplay/albums/' + key,
        text: 'menus/freeplay/albums/' + key + '-text',
        data: json
    });
}
var curAlbum = null;
var curSelectedSort = 0;

// a = 97 , z = 122, 0 = 48, 9 = 57
var sortList = [
    {
        anim: 'ALL',
        sort: null
    },
    {
        anim: 'AB',
        sort: (a) -> { finalSongList = getRange(a, 97, 98); }
    },
    {
        anim: 'CD',
        sort: (a) -> { finalSongList = getRange(a, 99, 100); }
    },
    {
        anim: 'EH',
        sort: (a) -> { finalSongList = getRange(a, 101, 104); }
    },
    {
        anim: 'IL',
        sort: (a) -> { finalSongList = getRange(a, 105, 108); }
    },
    {
        anim: 'MN',
        sort: (a) -> { finalSongList = getRange(a, 109, 110); }
    },
    {
        anim: 'OR',
        sort: (a) -> { finalSongList = getRange(a, 111, 114); }
    },
    {
        anim: 'S',
        sort: (a) -> { finalSongList = getRange(a, 115, 115); }
    },
    {
        anim: 'T',
        sort: (a) -> { finalSongList = getRange(a, 116, 116); }
    },
    {
        anim: 'UZ',
        sort: (a) -> { finalSongList = getRange(a, 117, 122); }
    },
    {
        anim: 'num',
        sort: (a) -> {
            // not sure if it should be from 0 (48) or from space symbol
            finalSongList = getRange(a, 32, 57);
        }
    },
    /*
    {
        anim: 'fav',
        sort: (a) -> { trace("i'm not adding this lmfao"); }
    }
    */
];

// visuals
if (Assets.exists('data/backcards/' + character + '.hx')) {
    importScript('data/backcards/' + character + '.hx');
} else{ 
    importScript('data/backcards/default.hx');
}
var stupidDadBG = new FunkinSprite();
var imagePath = Paths.image('menus/freeplay/week1BG/' + character);
if (!Assets.exists(imagePath)) {
    imagePath = Paths.image('menus/freeplay/week1BG/bf');
}
stupidDadBG.loadGraphic(imagePath);
stupidDadBG.setGraphicSize(null, FlxG.height);
stupidDadBG.antialiasing = true;
stupidDadBG.updateHitbox();
stupidDadBG.screenCenter();
stupidDadBG.x += FlxG.width * 0.25;
stupidDadBG.x = Std.int(stupidDadBG.x);
stupidDadBG.shader = new FunkinShader('
#pragma header
void main() {
    vec2 uv = openfl_TextureCoordv;
    float slice = 0.109;
    gl_FragColor = flixel_texture2D(bitmap, uv) * smoothstep(slice, slice + 0.0016, uv.x + ((1.0 - uv.y) * slice));
}
');
var bg = getBackground();
bg.bg = stupidDadBG;

// the actual character sprite
var player:FunkinSprite;

var fgBar = new FunkinSprite();
var album = new FunkinSprite(0, 0, Paths.image('menus/freeplay/album-placeholder'));
var albumName = new FunkinSprite(0, 0, Paths.image('menus/freeplay/albums/volume1-text'));
var albumStars = new FlxSpriteGroup();
var albumFlames = new FlxSpriteGroup();
var ostName = new FunkinText(8, 8, FlxG.width - 16, 'OFFICIAL OST', 48);
var highscoreTxt = new FunkinSprite(0, 70, Paths.image('menus/freeplay/highscore'));
var highscoreAnimTimerForNoReason:Float = 0;
var clearBox = new FunkinSprite(0, 65, Paths.image('menus/freeplay/clearBox'));
var clearPercent = new Alphabet(0, 86, '100', 'freeplay-clear');
var scoreCounter = new ScoreCounter('menus/freeplay/' + getStyleKey('numbers', 'digital_numbers'));
var diffSprite = new FunkinSprite(0, 67);
var diffDots = new FunkinSprite(Std.int(FlxG.width * 0.156), 170, Paths.image('menus/freeplay/separator'));
var letterSort:LetterSort;
var hintText = new FunkinText(0, 18, Std.int(FlxG.width * 0.5), 'Press [ LOL ] to instantly die', 32);
// shared capsule stuff
var glowColor1 = FlxColor.fromString(getStyleKey('color1', '#00ccff'));
var glowColor2 = FlxColor.fromString(getStyleKey('color2', '#00ccff'));
var textFilters = [
    new GlowFilter(glowColor1, 1, 5, 5, 210, 1)
];
// no support for inner glow filter so this will do
var HANG_FUNKIN_CREW_BY_JUMPER_CABLES = new FunkinShader('
#pragma header

void main() {
    vec2 uv = openfl_TextureCoordv;
    gl_FragColor = flixel_texture2D(bitmap, uv);
    float blur = 0.0;
    blur += texture2D(bitmap, uv, 1.0).a;
    blur += texture2D(bitmap, uv, 1.5).a;
    blur += texture2D(bitmap, uv, 2.5).a;
    blur *= 0.25;
	gl_FragColor *= pow(smoothstep(0.125, 0.9, (1.0 - blur) * 2.0), 3.0);
}
');
HANG_FUNKIN_CREW_BY_JUMPER_CABLES.data.bitmap.mipFilter = 0;

var i_like_pizza___i_like_burger = new FunkinShader('
#pragma header

void main() {
    vec2 uv = openfl_TextureCoordv;
    vec4 ogColor = flixel_texture2D(bitmap, uv);
    float blur = 0.0;
    float offset = 2.0 / openfl_TextureSize.x;
    blur += texture2D(bitmap, uv - vec2(offset, 0.0)).a;
    blur += texture2D(bitmap, uv + vec2(offset, 0.0)).a;
    blur = clamp(blur, 0.0, 1.0);
	gl_FragColor = mix(vec4(blur), ogColor, ogColor.a);
}
');

function makeArrow() {
    var freeplaySelector = getStyleKey('selector', 'freeplaySelector');
    var arrow = new FunkinSprite(0, 0, Paths.image('menus/freeplay/' + freeplaySelector));
    arrow.antialiasing = true;
    arrow.addAnim('idle', 'arrow pointer loop', 24, true);
    arrow.addAnim('select', 'arrow pointer loop', 6, false, null, [0]); // i dont want to use manual timers
    arrow.playAnim('idle', true);
    arrow.updateHitbox();
    arrow.animation.onFinish.add((a) -> {
        if (a == 'select') {
            arrow.playAnim('idle', true);
        }
    });
    arrow.animation.onPlay.add((a) -> {
        if (a == 'select') {
            arrow.scale.set(0.6, 0.6);
            arrow.colorTransform.color = 0xffffff;
        } else {
            arrow.scale.set(1, 1);
            arrow.setColorTransform();
        }
    });
    return arrow;
}
var leftArrow = makeArrow();
var rightArrow = makeArrow();
rightArrow.flipX = true;
var diffAnchorX = FlxG.width * 0.154;

function create() {
    regenSongRegistry();

    stupidDadBG.scrollFactor.set();
    add(bg);

    var node = xml != null ? xml?.elementsNamed('sprite')?.array[0] : null;
    if (node != null) {
        final finishers = ['intro', 'afk', 'fistPump', 'loss'];

        player = XMLUtil.createSpriteFromXML(node, 'menus/freeplay/dj/', 0);
        player.playAnim('intro', true);
        player.animation.onFinish.add((a) -> {
            if (finishers.contains(a)) {
                player.playAnim('idle', true);
            }
        });
        player.x += (FlxG.width * 0.25) - 290;
        add(player);
    }
    
    add(diffSprite);
    add(stupidDadBG);
    add(capsuleGroup);

    for (i in [leftArrow, rightArrow]) {
        i.setPosition(diffAnchorX - i.width * 0.5, 70);
    }
    leftArrow.x  -= 152.5;
    rightArrow.x += 152.5;
    leftArrow.x  = Std.int(leftArrow.x);
    rightArrow.x = Std.int(rightArrow.x);
    add(leftArrow);
    add(rightArrow);

    var normalColors = [0xFF484848, 0xFFFAFAFA, 0xFF919191, 0xFFC9C9C9];
    var nightColors = [0xFF34296A, 0xFFC28AFF, 0xFF8A58D0, 0xFFFFB1DC];
    diffDots.antialiasing = true;
    add(diffDots);
    diffDots.onDraw = (dot) -> {
        if (allGlobalDiffs.length < 1) return;
        var ogX = dot.x;
        var distance = (13 * allGlobalDiffs.length) * 0.5;
        dot.x -= Std.int(distance * allGlobalDiffs.length * 0.5);
        dot.x += Std.int(dot.width * 0.5);
        for (z => i in allGlobalDiffs) {
            var colArray = (i.variation == 'erect') ? nightColors : normalColors;
            dot.color = colArray[(curSelectedDiffData.name == i.name) ? 1 : 0];
            dot.alpha = existsInCurDiffs(i.name) ? 1 : 0.4;
            dot.draw();
            dot.x += distance;
        }
        dot.x = ogX;
        dot.color = -1;
    };


    letterSort = new LetterSort(sortList);
    add(letterSort);
    letterSort.setPosition(Std.int(FlxG.width * 0.5) - 260, 90);

    album.antialiasing = true;
    album.setPosition(
        Std.int(FlxG.width * 0.75) - 18,
        Std.int(FlxG.height * 0.5) - 86
    );
    album.angle = 10.26;

    // look funkin crew !!!!!!!!! no texture atlas !!!!!!!!
    var startX = album.x;
    var startAngle = album.angle;
    album.x += 400;
    album.angle += 200;
    FlxTween.tween(album, {x: startX - 20, angle: startAngle - 10}, 0.3, {framerate: 12}).then(
        FlxTween.tween(album, {x: startX, angle: startAngle}, 0.6, {framerate: 12, ease: FlxEase.expoOut})
    );
    add(album);
    albumName.antialiasing = true;
    albumName.setPosition(
        Std.int(FlxG.width * 0.75) - 35,
        Std.int(FlxG.height * 0.5) + 140
    );
    add(albumName);

    // this should be the corner position of the album
    albumFlames.setPosition(
        Std.int(FlxG.width * 0.75) + 8,
        Std.int(FlxG.height * 0.5) - 107
    );
    albumStars.setPosition(
        Std.int(FlxG.width * 0.75) + 8,
        Std.int(FlxG.height * 0.5) - 107
    );

    add(albumFlames);
    add(albumStars);

    final TO_RAD = 0.017453292519943295; // FlxAngle.TO_RAD is null in hscript (pls fix ???)
    for (i in 0...10) {
        final xx = i * Math.cos(startAngle * TO_RAD) * 28.2;
        final yy = i * Math.sin(startAngle * TO_RAD) * 25.6; // off on purpose (thanks dave)

        var star = new FunkinSprite(xx, yy, Paths.image('menus/freeplay/freeplay-stars'));
        star.addAnim('star', 'difficulty stars', 24, true, null, null, 20, 36);
        star.addAnim('star-lit', 'difficulty stars', 6, true, null, [65], 20, 36);
        star.addAnim('dot', 'diffuculty dot' /* David Brown. */, 24, true, null, null, 5, 5);
        star.playAnim('dot', true);
        star.updateHitbox();
        star.antialiasing = true;
        albumStars.add(star);

        var flame = new FunkinSprite(xx, yy, Paths.image('menus/freeplay/freeplay-flame'));
        flame.addAnim('idle', 'fire loop full instance 1', 24, false, null,                   [0, 1], 55, 150);
        flame.addAnim('idle-loop', 'fire loop full instance 1', 24, true, null, [for (i in 2...9) i], 55, 150);
        flame.playAnim('idle', true);
        flame.updateHitbox();
        flame.antialiasing = true;
        // im lazy
        flame.extra['animTimer'] = new FlxTimer();
        flame.extra['animTimer'].onComplete = (_) -> {
            flame.exists = true;
        };
        albumFlames.add(flame);
		flame.exists = false;
    }

    albumStars.exists = albumFlames.exists = albumName.exists = false;
    new FlxTimer().start(1, (_) -> {
        albumStars.exists = albumFlames.exists = albumName.exists = true;
		updateStars(curStars);
    });
    
    fgBar.scrollFactor.set(0, 1.2);
    fgBar.makeGraphic(FlxG.width, 256, -1);
    fgBar.color = FlxColor.BLACK;
    fgBar.y = -fgBar.height + 64;
    add(fgBar);

    hintText.text = translate('freeplay.charHint', [CoolUtil.keyToString(Options.P1_CHANGE_MODE[0])]);
    hintText.alignment = 'center';
    hintText.font = Paths.font('5by7.ttf');
    hintText.color = 0x5F5F5F;
    hintText.screenCenter(0x01);
    hintText.x -= 47;
    hintText.y -= 100;
    FlxTween.tween(hintText, {y: 18}, 0.8, {ease: FlxEase.quartOut});
    add(hintText);

    var freeplayName = new FunkinText(8, 8, FlxG.width - 16, 'FREEPLAY', 48); // ik its static but this is nicer ok
    freeplayName.scrollFactor.set(0, 1.2);
    add(freeplayName);

    ostName.scrollFactor.set(0, 1.2);
    ostName.alignment = 'right';
    add(ostName);

    highscoreTxt.addAnim('idle', '', 24, false);
    highscoreTxt.playAnim('idle', true);
    highscoreTxt.updateHitbox();
    add(highscoreTxt);

    clearBox.x = FlxG.width - 12 - clearBox.width;
    highscoreTxt.x = clearBox.x - 16 - highscoreTxt.width;
    add(clearBox);

    // positioning is done in postUpdate
    add(clearPercent);

    scoreCounter.x = FlxG.width - 353;
    scoreCounter.y = 120;
    add(scoreCounter);
}

var afkTimer = 0;

function postCreate() {
    capsuleGroup.setPosition(Std.int(FlxG.width * 0.5 - 243), Std.int(FlxG.height * 0.5 - 111));

    regenSongList();

    // KILL FUNKIN CREW
    var stupidDiffIndex = -1;
    if (Options.freeplayLastDifficulty != null) {
        for (x => i in curDiffList) {
            if (i.name == Options.freeplayLastDifficulty.toLowerCase()) {
                stupidDiffIndex = x;
                break;
            }
        }
    }

    changeDifficulty(Math.abs(stupidDiffIndex), true, null, true);
    changeSort(0, true);
    letterSort.__animTimer = 1;
    lerpSelected = curSelected;

    Framerate.offset.y = 65;

    CoolUtil.playMusic(Paths.music('freeplayRandom'));
    FlxG.mouse.visible = true;

    var doOpeningRank = false;

    // watch what happens when i enable a bool i dont know !!!!
    // doOpeningRank = true;

    if (doOpeningRank) {
        var cap = capsuleGroup.members[curSelected];

        if (cap.rank == null) {
            FlxG.log.warn('lets not actually do anything..............new rank is null so');
            return;
        }
        FlxG.camera.zoom = 1.15;
        FlxTween.tween(FlxG.camera, {zoom: 1.1}, 0.6, {ease: FlxEase.sineIn});

        FlxG.sound.music.volume = 0;

        enableControls = false;
        cap.visible = cap.active = false;

        // dummy, pls replace when adding results screen
        var oldHighscore = {
            score: 0,
            accuracy: 0,
            hits: []
        };

        var rankColor = null;
        if (FlxG.save.data.useCNERatings) {
            rankColor = switch (cap.cneRank) {
                case 'f': 0xFFFF6666;
                case 'e': 0xFFFF9966;
                case 'd': 0xFFFFCC99;
                case 'c': 0xFFFFFF00;
                case 'b': 0xFFCCFF33;
                case 'a': 0xFF66CC99;
                case 's': 0xFF66CCFF;
                case 'spp': 0xFF99E6FF;
            }
        } else {
            rankColor = switch (cap.rank) {
                case 'good':
                    0xFFEF8764;
                case 'great':
                    0xFFEAF6FF;
                case 'excellent':
                    0xFFFDCB42;
                case 'perfect':
                    0xFFFF58B4;
                case 'perfect-gold':
                    0xFFFFB619;
                default:
                    0xFF6044FF;
            }
        }
    
        var overlay = new FunkinSprite();
        add(overlay);
        overlay.makeSolid(FlxG.width, FlxG.height, -1);
        overlay.screenCenter();
        overlay.scrollFactor.set();
        overlay.color = 0x000000;
        overlay.alpha = 0.75;

        var displayCap = new Capsule('menus/freeplay/' + getStyleKey('capsule', 'freeplayCapsule'));
        displayCap.meta = cap.meta;
        displayCap.loadData(cap.curMeta);
        displayCap.setDifficultyText(Std.parseInt(cap.diffText.text));
        displayCap.setRankFromHighscore(oldHighscore);
        addSharedCapsuleShit(displayCap);
        displayCap.zoomFactor = 0;
        displayCap.scale.set(2.07, 2.07);
        FlxTween.tween(displayCap.scale, {x: 2, y: 2}, 0.6, {ease: FlxEase.sineIn});
        displayCap.select();
        displayCap.selected = false; // no text scrolling
        add(displayCap);

        var isLoss = curSelectedDiffData.highscore.accuracy < 0.69;
        player?.playAnim((isLoss ? 'loss' : 'fistPump') + '-pre', true);

        var vignette = new FunkinSprite(0, 0, Paths.image('menus/freeplay/rank-vignette'));
        add(vignette);
        vignette.setGraphicSize(FlxG.width, FlxG.height);
        vignette.updateHitbox();
        vignette.screenCenter();
        vignette.antialiasing = true;
        vignette.blend = BlendMode.ADD;
        vignette.alpha = 0;
        vignette.color = rankColor;

        var sparks = new FunkinSprite();
        sparks.loadSprite(Paths.image('menus/freeplay/sparks'));
        sparks.addAnim('sparks', 'sparks', 24, false);
        sparks.playAnim('sparks', true);
        sparks.updateHitbox();
        sparks.antialiasing = true;

        var sparksAdd = new FunkinSprite();
        sparksAdd.loadSprite(Paths.image('menus/freeplay/sparks-add'));
        sparksAdd.addAnim('sparks', 'sparks', 24, false, null, null, 17, 17);
        sparksAdd.playAnim('sparks', true);
        sparksAdd.updateHitbox();
        sparksAdd.antialiasing = true;

        displayCap.setPosition(capsuleGroup.x, capsuleGroup.y + 50);

        new FlxTimer().start(0.6, (_) -> {
            displayCap.setRankFromHighscore(curSelectedDiffData.highscore);
            displayCap.rankBadge.scale.set(20, 20);
            FlxTween.tween(displayCap.rankBadge.scale, {x: 0.9, y: 0.9}, 0.1);

            displayCap.rankBadgeBlur.scale.set(20, 20);
            FlxTween.tween(displayCap.rankBadgeBlur.scale, {x: 0.9, y: 0.9}, 0.1);

            var rankSound = switch (displayCap.rank) {
                case 'loss': 'bad';
                case 'perfect' | 'perfect-gold': 'perfect';
                default: 'normal';
            };
            new FlxTimer().start(0.1, (_) -> {
                FlxG.sound.play(Paths.sound('ranks/in/' + rankSound));
                displayCap.scale.set(1.95, 1.95);
                FlxTween.tween(displayCap.scale, {x: 2, y: 2}, 0.5, {ease: FlxEase.backOut});
                new FlxTimer().start(1 / 30, (_) -> {
                    // this is not an int
                    var int = 5 * (1 - FlxEase.quadOut((_.loops - _.loopsLeft) / _.loops));
                    displayCap.frameOffset.set(FlxG.random.float(-3, 3), FlxG.random.float(-3, 3));
                    displayCap.angle = FlxG.random.float(-int, int * 0.5);
                    if (_.loopsLeft == 0) {
                        displayCap.frameOffset.set();
                        displayCap.angle = 0;
                    }
                }, 8);

                FlxTween.tween(FlxG.camera, {zoom: 1.05}, 0.3, {ease: FlxEase.elasticOut});

                add(sparksAdd);
                add(sparks);

                // destroyingin these crashes the game
                sparks.animation.onFinish.add((a) -> { remove(sparks, true); });
                sparksAdd.animation.onFinish.add((a) -> { remove(sparksAdd, true); });

                for (i in [sparks, sparksAdd]) {
                    i.x += displayCap.rankBadge.x * 2 - 50;
                    i.y += displayCap.rankBadge.y * 2 + 120;
                }
                sparksAdd.color = rankColor;
            });

            // pre slam
            new FlxTimer().start(0.4, (_) -> {
                FlxTween.tween(FlxG.camera, {zoom: 1}, 0.8, {ease: FlxEase.sineIn});
            });

            // slam
            new FlxTimer().start(0.6, (_) -> {
                FlxG.sound.play(Paths.sound('ranks/slam/' + ((displayCap.rank == 'perfect-gold') ? 'perfect' : displayCap.rank)));
                FlxTween.tween(displayCap, {x: capsuleGroup.x, y: capsuleGroup.y, zoomFactor: 1}, 0.5, {ease: FlxEase.linear});
                FlxTween.tween(displayCap.scale, {x: 1, y: 1}, 0.5, {ease: FlxEase.quartIn});
                FlxTween.tween(overlay, {alpha: 0}, 0.45, {ease: FlxEase.quartIn});
                new FlxTimer().start(0.5, (_) -> {
                    remove(overlay, true);
                    overlay.destroy();

                    remove(displayCap, true);
                    displayCap.destroy();

                    sparksAdd.destroy();
                    sparks.destroy();

                    cap.visible = cap.active = true;
                    FlxG.camera.zoom = 0.96;
                    FlxTween.cancelTweensOf(FlxG.camera, ['zoom']);
                    FlxTween.tween(FlxG.camera, {zoom: 1}, 0.8, {ease: FlxEase.elasticOut});
                    FlxG.camera.shake(0.0045, 0.35);

                    import flixel.addons.effects.FlxTrail;
                    var impactThing = new FunkinSprite(capsuleGroup.x, capsuleGroup.y);
                    impactThing.frames = cap.capsule.frames;
                    impactThing.frame = cap.capsule.frame;
                    impactThing.updateHitbox(); // funkin crew is dumb and gay
                    impactThing.origin.copyFrom(cap.capsule.origin);
                    impactThing.offset.copyFrom(cap.capsule.offset);
                    impactThing.alpha = 0;
                    add(impactThing);
                    FlxTween.tween(impactThing.scale, {x: 2.5, y: 2.5}, 0.5);
                    // FlxTween.tween(impactThing, {alpha: 0}, 0.5);

                    evilTrail = new FlxTrail(impactThing, null, 15, 0.03, 0.01, 0.069);
                    evilTrail.blend = BlendMode.ADD;
                    evilTrail.color = rankColor;
                    FlxTween.tween(evilTrail, {alpha: 0}, 0.6, {
                        ease: FlxEase.quadOut,
                        onComplete: function(_)
                        {
                            _.cancel();
                            remove(evilTrail, true);
                            evilTrail.destroy();
                        }
                    });
                    add(evilTrail);

                    vignette.alpha = 1;
                    FlxTween.tween(vignette, {alpha: 0}, 0.6, {ease: FlxEase.expoOut,
                        onComplete: (_) ->{
                            _.cancel();
                            remove(vignette, true);
                            vignette.destroy();
                        }
                    });

                    var distance = 5;
                    for (i in -distance...(distance + 1)) {
                        var target = capsuleGroup.members[cap.ID + i];
                        if (target == null) continue;
                        new FlxTimer().start(Math.abs(i) * 0.05, (_) -> {
                            if (i != 0) {
                                target.angle = 10 * FlxG.random.float(-1, 1) / Math.abs(i);
                                FlxTween.tween(target, {angle: 0}, 0.5, {ease: FlxEase.backOut});
                            }
                            new FlxTimer().start(1 / 30, (_) ->{
                                // this is not an int
                                var int = 15 * (1 - FlxEase.quadOut((_.loops - _.loopsLeft) / _.loops));
                                target.frameOffset.set(FlxG.random.float(-int, int), FlxG.random.float(-int, int));
                                if (_.loopsLeft == 0) {
                                    target.frameOffset.set();
                                }
                            }, 18);
                        });
                    }

                    player?.playAnim(isLoss ? 'loss' : 'fistPump', true);

                    new FlxTimer().start(0.6, (_) -> {
                        enableControls = true;
                        new FlxTimer().start(1.4, (_) -> {
                            FlxG.sound.music.time = 0;
                            FlxG.sound.music.fadeIn(2);
                        });
                    });
                });
            });
        });
    }

    // this is separated because other stuff (switching characters) uses it too
    var doOpeningFade = data?.doOpeningFade ?? false;
    // doOpeningFade = true;

    if (doOpeningFade) {
        // for some reason this works
        MusicBeatState.skipTransIn = true;
        var overlay = new FunkinSprite();
        add(overlay);
        overlay.makeSolid(FlxG.width, FlxG.height, -1);
        overlay.screenCenter();
        overlay.scrollFactor.set();
        overlay.color = 0xffffff;
        overlay.blend = BlendMode.SUBTRACT;
        overlay.alpha = 1;

        FlxTween.tween(overlay, {alpha: 0}, 0.5, {ease: FlxEase.sineOut, onComplete: (_) -> {
            _.cancel();
            remove(overlay);
            overlay.destroy();
        }});
    }
}
var blurShader = FunkinShader.fromFile('gaussian-blur');
blurShader._amount = 1;
function addSharedCapsuleShit(cap) {
    cap.glowColor1 = glowColor1;
    cap.glowColor2 = glowColor2;
    cap.text.textField.filters = textFilters;

    if (!Options.lowMemoryMode) {
        cap.rankBadgeBlur.shader = blurShader;
        for (i in [cap.weekText, cap.bpmText, cap.bpmStaticText, cap.diffStaticText, cap.diffText]) {
            i.shader = HANG_FUNKIN_CREW_BY_JUMPER_CABLES;
        }
        // has to be a new shader instance due to varying texture sizes (lame)
        // NOT ANYMORE !!!!!!!!!!!!!!!! thank u ralty
        cap.textBlur.shader = blurShader;
    }
}
var curSelected = 0;
var lerpSelected = 0;
var intendedScore = 0;
var lerpScore = 0;
var intendedAccuracy = 0;
var lerpAccuracy = 0;
var enableControls = true;
function update(elapsed) {
    var pressedDiff = false;
    afkTimer += elapsed;
    if (enableControls) {
        for (basic in turboBasics) basic.update(elapsed);

        if (controls.CHANGE_MODE || (FlxG.mouse.justPressed && (FlxG.mouse.x < FlxG.width * 0.25) && (FlxG.mouse.y > 260))) {
            enableControls = false;
            afkTimer = 0;
            CoolUtil.playMenuSFX(1).persist = true;
            FlxG.sound.music.fadeOut(1);

            bg.switchCharacter();

            final scrollStartDelay = Std.parseFloat(xml?.get('charSelectDelay')) ?? 0.45;

            player?.playAnim('charSelect', true);

            FlxTween.tween(FlxG.camera.scroll, {y: 250}, 0.9, {startDelay: scrollStartDelay, ease: FlxEase.backIn});
            FlxTween.tween(Framerate.offset, {y: 0}, 0.8, {startDelay: scrollStartDelay, ease: FlxEase.backIn});

            Options.freeplayLastSong = lastSong;
            Options.freeplayLastDifficulty = curSelectedDiffData.name;
            Options.freeplayLastVariation = curSelectedDiffData.variation; // this isnt used in this state but on the base one instead

            var overlay = new FunkinSprite();
            add(overlay);
            overlay.makeSolid(FlxG.width, FlxG.height, -1);
            overlay.screenCenter();
            overlay.scrollFactor.set();
            overlay.blend = BlendMode.SUBTRACT;
            overlay.color = 0x666600;
            overlay.alpha = 0;
            FlxTween.tween(overlay, {alpha: 1}, 0.15, {startDelay: scrollStartDelay + 0.4}).then(
                FlxTween.tween(overlay.colorTransform, {
                    redMultiplier: 1,
                    greenMultiplier: 1,
                    blueMultiplier: 1
                }, 0.3, {
                    onComplete: (_) -> {
                        // not done yet
                        FlxG.switchState(new ModState('CharacterSelectState'));
                    }
                })
            );
        }

        if (upTurboControl.activated || FlxG.mouse.wheel == 1) changeSelection(-1);
        if (downTurboControl.activated || FlxG.mouse.wheel == -1) changeSelection(1);

        if (FlxG.keys.justPressed.Q) changeSort(-1);
        if (FlxG.keys.justPressed.E) changeSort(1);

        if (controls.LEFT_P || (CoolUtil.mouseOverlaps(leftArrow) && FlxG.mouse.justPressed)) {
            changeDifficulty(-1);
            leftArrow.playAnim('select', true);
            pressedDiff = true;
        }
        if (controls.RIGHT_P || (CoolUtil.mouseOverlaps(rightArrow) && FlxG.mouse.justPressed)) {
            changeDifficulty(1);
            rightArrow.playAnim('select', true);
            pressedDiff = true;
        }

        if (FlxG.keys.justPressed.HOME) {
            changeSelection(-curSelected);
        }
        if (FlxG.keys.justPressed.END) {
            changeSelection(finalSongList.length - 1 - curSelected);
        }

        if (controls.ACCEPT) {
            selectSong(curSelected);
        }

        if (controls.BACK || FlxG.mouse.justPressedRight) {
            enableControls = false;
            FlxG.sound.music.stop();
            CoolUtil.playMenuSFX(2).persist = true;
            FlxG.switchState(new MainMenuState());
        }
    }

    lerpSelected = lerp(lerpSelected, curSelected, 0.25);

    capsuleGroup.forEach((c) -> {
        // cant use forEachAlive cus im setting exists
        if (!c.alive) return;
        if (enableControls && !pressedDiff && CoolUtil.mouseOverlaps(c) && FlxG.mouse.justPressed) {
            if (curSelected == c.ID) {
                selectSong(c.ID);
            } else changeSelection(c.ID - curSelected);
        }
        var diff = c.ID - lerpSelected;
        c.x = capsuleGroup.x + Math.sin(diff + 1) * 60.5 - 60.5;
        c.y = capsuleGroup.y + (diff + Math.min(diff, -1) + 1) * 115.5;
        c.scrollFactor.set(0, 0.4);
        c.exists = (diff > -1.6) && (diff < 4); // this holds everything together
    });
}
function destroy() {
	for (basic in turboBasics) basic.destroy();
    Framerate.offset.y = 0;
}
function changeSort(ch, ?silent) {
    silent ??= false;
    afkTimer = 0;
    curSelectedSort = FlxMath.wrap(curSelectedSort + ch, 0, sortList.length - 1);
    curSort = sortList[curSelectedSort].sort;
    regenSongRegistry(curSort, curTrackedVariation, curTrackedDiff);
    regenSongList();
    letterSort.sortReference.curSelected = curSelectedSort;
    letterSort.__animTimer = 0; // super accuracy
    letterSort.__animMult = FlxMath.signOf(ch);

    if (!silent) CoolUtil.playMenuSFX(0);
}
function changeSelection(ch, ?silent) {
    silent ??= false;

    afkTimer = 0;
    var pastDiff = curSelectedDiffData?.name ?? null;

    var pastSelected = curSelected;
    curSelected = FlxMath.wrap(curSelected + ch, 0, finalSongList.length - 1);
    if (capsuleGroup.members[pastSelected] != null) {
        capsuleGroup.members[pastSelected].deselect();
        if (!silent) capsuleGroup.members[pastSelected].clipTimer = 0;
    }

    if (capsuleGroup.members[curSelected] != null) {
        capsuleGroup.members[curSelected].select();
        if (!silent) capsuleGroup.members[curSelected].clipTimer = 0;
    }

    if (!silent) CoolUtil.playMenuSFX(0);

    refreshCSDD();
    var diffID = getCurDiffID(pastDiff, curDiffList);
    curSelectedDiff = diffID;
    changeDifficulty(0, true, false);

    final cap = capsuleGroup.members[curSelected];
    final save = (cap.name != null && curSelectedDiffData != null) ? (curSelectedDiffData.highscore) : null;

    intendedScore = save?.score ?? 0;
    intendedAccuracy = save?.accuracy ?? 0;

    lastSong = cap.name;

    albumStars.visible = albumFlames.visible = albumName.visible = album.visible = (cap.name != null);
    if (cap.name == null) {
        changeAlbum(curAlbum = albumDatas['__placeholder__']);
        updateStars(0);
        bg.onChangeSelection(cap);
        return;
    }
    final meta = cap?.curMeta ?? cap?.curMeta?.parent;
    var newAlbum = (meta?.customValues?.album) ?? '__placeholder__';
    if (curAlbum != newAlbum) {
        curAlbum = newAlbum;
        changeAlbum(albumDatas[newAlbum]);
    }
    updateStars(Reflect.field(meta?.customValues?.ratings, curSelectedDiffData.name) ?? 0);

    bg.onChangeSelection(cap);
}
var curStars = 0;
function updateStars(count:Int) {
	curStars = count;
    for (x => i in albumStars.members) {
        var isStar = Math.min(albumStars.members.length, count - 1) >= x;
        i.playAnim(isStar ? 'star' : 'dot', true);
        if (isStar) {
            i.globalCurFrame = (albumStars.members.length - x) * 2;
            if ((count - albumStars.members.length) > x) {
                i.playAnim('star-lit', true);
            }
        }
    }
    var lastFlamesVisible = albumFlames.visible;
    albumFlames.visible = count > albumFlames.members.length;
    if (!albumFlames.visible) return;
    for (x => i in albumFlames.members) {
        var isStar = Math.min(albumFlames.members.length, count - albumStars.members.length - 1) >= x;
        i.exists = false;
        i.playAnim('idle', true);
        if (!isStar) continue;
        i.extra['animTimer'].start((x + 1) * 0.1 + FlxG.random.float(-0.05, 0.05), i.extra['animTimer'].onComplete);
    }
}
var stupidAssTimer = new FlxTimer();
function changeAlbum(al) {
    album.loadGraphic(Paths.image(al?.image ?? 'menus/freeplay/albums/volume1'));
    album.setGraphicSize(262, 262);
    album.updateHitbox();

    

    // cheating here for a bit cus i dont like the anim names
    albumName.loadSprite(Paths.image(al?.text ?? 'menus/freeplay/albums/volume1-text'));
    albumName.addAnim('idle', 'switch',   24, false, null, null, (al?.data?.albumTitleOffsets[0] ?? 0) * -1, (al?.data?.albumTitleOffsets[1] ?? 0) * -1);
    albumName.addAnim('idle-loop', 'idle', 24, true, null, null, (al?.data?.albumTitleOffsets[0] ?? 0) * -1, (al?.data?.albumTitleOffsets[1] ?? 0) * -1);
    albumName.playAnim('idle', true);
    albumName.updateHitbox();

    var targetText = (al?.data?.albumOSTName != null) ? (al?.data?.albumOSTName) : 'OFFICIAL OST';
    if (ostName.text != targetText) {
        ostName.shader = i_like_pizza___i_like_burger;
        ostName.text = targetText;
    }

    final bump = 10;
    album.offset.y -= bump;
    if (stupidAssTimer != null) stupidAssTimer.cancel();
    stupidAssTimer.start(2 / 24, (_) -> {
        album.offset.y += bump;
        ostName.shader = null;
    });
}
var allGlobalDiffs = [];
var curSelectedDiff = 0;
var curSelectedDiffData = null;
var curDiffList = null;
var __nullCoalescingHatesMe = [];
function refreshCSDD() {
    curSelectedDiffData = null;
    curDiffList = null;
    var cap = capsuleGroup.members[curSelected];

    if (cap.name != null) {
        // KILL FUNKIN CREW
        __nullCoalescingHatesMe.resize(3);
        if (cap.curMeta != null) 
            __nullCoalescingHatesMe[0] = cap.curMeta.allDifficulties;
        if (Reflect.hasField(cap.curMeta, 'parent')) 
            __nullCoalescingHatesMe[1] = cap.curMeta.parent.allDifficulties;
        __nullCoalescingHatesMe[2] = allGlobalDiffs;

        while (curDiffList == null && __nullCoalescingHatesMe.length > 0) {
            curDiffList = __nullCoalescingHatesMe.shift();
        }
    } else {
        // force all diffs for random capsule
        curDiffList = allGlobalDiffs;
    }
    curSelectedDiff = FlxMath.wrap(curSelectedDiff, 0, curDiffList.length - 1);
    curSelectedDiffData = curDiffList[curSelectedDiff];
}
function changeDifficulty(ch, ?silent, ?sel, ?forceAnim) {
    silent ??= false;
    sel ??= true;
    forceAnim ??= false;

    afkTimer = 0;

    var pastSelectedDiff = curSelectedDiff;
    curSelectedDiff += ch;

    // KILL FUNKIN CREW
    refreshCSDD();

    if (!silent) CoolUtil.playMenuSFX(0);

    final diff = curSelectedDiffData.name;
    diffSprite.loadSprite(Paths.image('menus/freeplay/difficulties/' + diff));
    diffSprite.antialiasing = true;
    if (diffSprite.frames is FlxAtlasFrames) {
        diffSprite.addAnim('idle', 'idle0', 24, true);
        if (Options.flashingMenu) diffSprite.playAnim('idle', true);
    }

    if (forceAnim || ch != 0) {
        diffSprite.updateHitbox();
        diffSprite.setPosition(diffAnchorX, 116);
        diffSprite.x = Std.int(diffSprite.x - diffSprite.width * 0.5);
        diffSprite.y = Std.int(diffSprite.y - diffSprite.height * 0.5);

        final displacement = FlxMath.signOf(ch) * 400;
        if (displacement != 0) {
            diffSprite.x += displacement;
            FlxTween.cancelTweensOf(diffSprite, ['x']);
            FlxTween.tween(diffSprite, {x: diffSprite.x - displacement}, 0.2, {ease: FlxEase.circInOut});
        }
    }

    if (sel) {
        updateAllDiffs();
        changeSelection(0, true);
    }
}
var curTrackedVariation = (character == 'bf') ? null : character;
var curTrackedDiff = null;
function sortAlphabetical(x) {
    x.sort((a, b) -> {
        var nameA = (a?.displayName ?? a.name).toLowerCase();
        var nameB = (b?.displayName ?? b.name).toLowerCase();
        return (nameA < nameB) ? -1 : (nameA > nameB) ? 1 : 0;
    });
    return x;
}
function getRange(a, min, max) {
    var min = min;
    var max = max;
    return sortAlphabetical(a).filter((x) -> {
        var letter = StringTools.trim(x.name.toLowerCase()).charCodeAt(0);
        return (letter >= min) && (letter <= max);
    });
}

var curSelectedSort = 0;
var curSort = null;
function updateAllDiffs() {
    var diff = curSelectedDiffData;
    if (diff == null) return;
    var targetVariation = diff.variation;
    var targetDiff = diff.name;
    // KILL FUNKIN CREW
    if (diff.variation == character) {
        targetVariation = null;
    }
    if (curTrackedVariation != targetVariation) {
        curTrackedVariation = targetVariation;
        // implement letter sorting later?
        regenSongRegistry(curSort, diff.variation);
        regenSongList();
    }
    if (curTrackedDiff != targetDiff) {
        curTrackedDiff = targetDiff;
        
        // KILL FUNKIN CREW
        var dipshit = false;
        for (i in capsuleGroup.members) {
            if (i.curMeta == null) continue;
            if (!existsInCurDiffs(diff.name, i.curMeta.allDifficulties)) {
                dipshit = true;
                // implement letter sorting later?
                regenSongRegistry(curSort, curTrackedVariation, diff.name);
                regenSongList(true);
                break;
            }
        }
        if (!dipshit) {
            regenSongRegistry(curSort, curTrackedVariation, diff.name);
            regenSongList();
        }
    }
    capsuleGroup.forEach((cap) -> {
        if (cap.name == null) return;
        cap.setDifficultyText(Reflect.field(cap.curMeta?.customValues?.ratings, diff.name) ?? 0);

        var allDiffs = cap.curMeta?.parent?.allDifficulties ?? cap?.curMeta?.allDifficulties;
        if (allDiffs == null) return;
        var poop = allDiffs[getCurDiffID(diff.name, allDiffs)];
        cap.setRankFromHighscore(poop?.highscore);
    });
}
function selectSong(id) {
    enableControls = false;
    if (id == 0) {
        // no songs
        if (finalSongList.length > 1) {
            while (id == 0) {
                id = FlxG.random.int(1, finalSongList.length - 1);
            }
            changeSelection(id);
            new FlxTimer().start(0.4, (_) -> { selectSong(curSelected); });
        }
        else {
            var c = capsuleGroup.members[id];
            FlxTween.cancelTweensOf(c.frameOffset);
            c.frameOffset.y = -6;
            FlxTween.tween(c.frameOffset, {y: 0}, 0.7, {ease: FlxEase.elasticOut, framerate: 15});
            CoolUtil.playMenuSFX(2);
            enableControls = true;
        }
        return;
    }
    if (capsuleGroup.members[id] != null) {
        CoolUtil.playMenuSFX(1);

        player?.playAnim('confirm', true);

        var c = capsuleGroup.members[id];
        if (c.icon.visible) c.icon.playAnim('confirm', true);
        var flickerState = false;
        // because it was using a shared array i have to do this now
        c.text.textField.filters = [
            new GlowFilter(0xffffff, 1, 5, 5, 210, 1)
        ];
        new FlxTimer().start(1 / 24, (_) -> {
            flickerState = !flickerState;
            c.text.textField.filters[0].color = flickerState ? 0xffffff : 0xdddddd;
            c.text.color = flickerState ? 0xffffff : 0xdddddd;
            c.textBlur.color = flickerState ? 0xffffff : c.glowColor1;
        }, 19);
        c.text.blend = c.textBlur.blend = BlendMode.ADD;

        c.text.scale.set(1.7, 0.2);
        c.textBlur.scale.set(1.7, 0.2);
        new FlxTimer().start(1 / 24, function(_)
        {
            c.text.scale.set(0.4, 1.4);
            c.textBlur.scale.set(0.4, 1.4);
            new FlxTimer().start(2 / 24, function(_)
            {
                c.text.scale.set(1, 1);
                c.textBlur.scale.set(1, 1);
            });
        });

        Options.freeplayLastSong = c.name;
        Options.freeplayLastDifficulty = curSelectedDiffData.name;
        Options.freeplayLastVariation = curSelectedDiffData.variation;

        bg.select();

        new FlxTimer().start(Std.parseFloat(xml?.get('delay')) ?? 1.0, (_) -> {
            var overlay = new FunkinSprite();
            add(overlay);
            overlay.makeSolid(FlxG.width, FlxG.height, -1);
            overlay.screenCenter();
            overlay.scrollFactor.set();
            overlay.blend = BlendMode.SUBTRACT;
            overlay.alpha = 0;
            FlxG.sound.music.stop();
            FlxTween.tween(Framerate.offset, {y: 0}, 0.2, {ease: FlxEase.sineOut});
            FlxTween.tween(overlay, {alpha: 1}, 0.2, {
                ease: FlxEase.sineIn,
                onComplete: (_) -> {
                    PlayState.loadSong(
                        Options.freeplayLastSong,
                        Options.freeplayLastDifficulty,
                        Options.freeplayLastVariation
                    );
                    FlxG.switchState(new PlayState());
                }
            });
        });
    }
}
// cosmetic related, regular update is selection code
var hintTimer = 0;
function postUpdate(elapsed) {
    highscoreAnimTimerForNoReason -= elapsed;
    if (highscoreAnimTimerForNoReason <= 0) {
        highscoreAnimTimerForNoReason = FlxG.random.float(20, 60);
        highscoreTxt.playAnim('idle', true);
    }

    lerpScore = lerp(lerpScore, intendedScore, 0.3);
    scoreCounter.value = Math.round(lerpScore);

    lerpAccuracy = lerp(lerpAccuracy, intendedAccuracy, 0.3);
    clearPercent.text = Math.round(lerpAccuracy * 100);
    clearPercent.x = clearBox.x + clearBox.width - 34 - clearPercent.textWidth;

    hintTimer += elapsed * 2;
    var targetAmt:Float = (Math.sin(hintTimer) + 1) / 2;
    hintText.alpha = FlxMath.lerp(0.3, 0.9, targetAmt);

    if (afkTimer >= 60) {
        afkTimer = 0;
        player?.playAnim('afk', true);
    }
}

/////////////////////////////////////////////////////////////////
//region super backend
/////////////////////////////////////////////////////////////////

function regenSongRegistry(?extraSort, ?forcedVari, ?forcedDiff) {
    finalSongList.resize(0);
    var stupid = 0;
    while (stupid < fpList.songs.length) {
        var i = fpList.songs[stupid++];
        if (i == null) continue;

        if (!Reflect.hasField(i, 'week')) {
            for (j in swList.weeks) {
                var found = false;
                for (k in j.songs) {
                    if (k.name.toLowerCase() == i.name.toLowerCase()) {
                        Reflect.setField(i, 'week', j.id);
                        found = true;
                        break;
                    }
                }
                if (found) break;
            }
        }

        if (!Reflect.hasField(i, 'player'))
            Reflect.setField(i, 'player', 'bf');

        if (!Reflect.hasField(i, 'allDifficulties')) {
            Reflect.setField(i, 'allDifficulties', i.difficulties.copy().map((a) -> {
                name: a.toLowerCase(),
                variation: null,
                highscore: FunkinSave.getSongHighscore(
                    i.name,
                    a,
                    null
                )
            }));
            for (fuck in i.difficulties) {
                var foid = fuck.toLowerCase();
                var moid = 0;
                var noid = false;
                while (moid < allGlobalDiffs.length) {
                    var yeah = allGlobalDiffs[moid++];
                    if (yeah.name == foid) {
                        noid = true;
                        break;
                    }
                }
                if (noid) continue;
                allGlobalDiffs.push({
                    name: foid,
                    variation: null,
                    highscore: {
                        score: 0,
                        accuracy: 0,
                        hits: []
                    }
                });
            }

            // KILL FUNKIN CREW
            final newVarKey = __characterXML?.get('variation') ?? character;
            if (!i.variants.contains(newVarKey) && i.metas.get(newVarKey) == null) {
                var met = Chart.loadChartMeta(i.name, newVarKey, forcedDiff);
                if (met.variant != null) i.metas[newVarKey] = met;
            }

            if (i.metas.keys().array.length > 0) {
                for (n => m in i.metas) {
                    if (m == null ||(m.player ?? 'bf') != character) continue;
                    for (o in m.difficulties) {
                        var foid = o.toLowerCase();
                        var moid = 0;
                        var noid = false;
                        while (moid < i.allDifficulties.length) {
                            var yeah = i.allDifficulties[moid++];
                            if (yeah.name == foid) {
                                noid = true;
                                break;
                            }
                        }
                        if (noid) continue;
                        i.allDifficulties.push({
                            name: foid,
                            variation: n,
                            highscore: FunkinSave.getSongHighscore(
                                i.name,
                                foid,
                                n
                            )
                        });

                        moid = 0;
                        noid = false;
                        while (moid < allGlobalDiffs.length) {
                            var yeah = allGlobalDiffs[moid++];
                            if (yeah.name == foid) {
                                noid = true;
                                break;
                            }
                        }
                        if (noid) continue;
                        allGlobalDiffs.push({
                            name: foid,
                            variation: n,
                            highscore: {
                                score: 0,
                                accuracy: 0,
                                hits: []
                            }
                        });
                    }
                }
            }
        }

        var foundAlt = false;
        if (i.player != character) {
            var metasKeys = i.metas.keys().array;
            if (metasKeys.length < 1) continue;
            for (n => m in i.metas) {
                if ((m?.player ?? n) == character) {
                    // KILL FUNKIN CREW
                    var r = [i.allDifficulties];
                    if (character != 'bf') r.push(allGlobalDiffs);
                    for (q in r) {
                        for (p in q) {
                            if (p.variation == null) {
                                p.variation = n;
                                p.highscore = FunkinSave.getSongHighscore(
                                    m.name,
                                    p.name,
                                    n
                                );
                            }
                        }
                    }
                    if (!Reflect.hasField(m, 'parent'))
                        Reflect.setField(m, 'parent', i);
                    i = m;
                    foundAlt = true;
                    break;
                }
            }
            if (!foundAlt) continue;
        }

        if ((forcedVari != null) && (i.variant != forcedVari)) {
            var og = i;
            if (Reflect.hasField(i, 'parent')) {
                og = i.parent;
            }
            i = i.metas[forcedVari];
            if (i == null) continue;
            Reflect.setField(i, 'parent', og);
        }

        if ((i != null) && (forcedDiff != null)) {
            if (!existsInCurDiffs(forcedDiff.toLowerCase(), i.allDifficulties)) continue;
        }

        finalSongList.push(i);
    }

    if (extraSort != null)
        extraSort(finalSongList);

    finalSongList.insert(0, null); // random
}
var lastSong = Options.freeplayLastSong;
function regenSongList(?noUpdate) {
    noUpdate ??= false;
    var lastSongID = -1;
    if (lastSong == null) {
        lastSongID = 0;
    } else {
        lastSongID = 0;
        for (x => i in finalSongList) {
            if ((i != null) && (lastSong != null) && (lastSong.toLowerCase() == i.name.toLowerCase())) {
                lastSongID = x;
                break;
            }
        }
    }
    // -1 bounces back to Tutorial (or anything after random)
    lastSongID = Math.abs(lastSongID);

    var maxLength = Math.max(finalSongList.length, capsuleGroup.members.length);
    var i = 0;
    while (i < maxLength) {
        var cap = capsuleGroup.members[i];
        if (cap == null) {
            var c = new Capsule('menus/freeplay/' + getStyleKey('capsule', 'freeplayCapsule'));
            c.x = FlxG.width;
            c.y = i * 140;
            c.ID = i;
            addSharedCapsuleShit(c);
            capsuleGroup.add(c);
            cap = c;
        }

        // remove excess songs
        if (i >= finalSongList.length) {
            cap.kill();
        } else {
            if (!cap.alive) cap.revive();
            cap.meta = finalSongList[i];
            cap.loadData(finalSongList[i]);
            cap.deselect();
        }

        i++;
    }

    curSelected = lastSongID;
    changeDifficulty(0, true, !noUpdate);
    if (noUpdate) changeSelection(0, true);
}
function existsInCurDiffs(a:String, ?array) {
    array ??= curDiffList;
    var i = 0;
    while (i < array.length) {
        if ((array[i++].name.toLowerCase()) == (a.toLowerCase())) {
            return true;
        }
    }
    return false;
}

function getCurDiffID(a:String, ?array) {
    array ??= curDiffList;
    var i = 0;
    while (i < array.length) {
        if ((array[i++].name.toLowerCase()) == (a.toLowerCase())) {
            return i - 1;
        }
    }
    return -1;
}