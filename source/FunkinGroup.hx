import flixel.util.FlxSignal1;
import flixel.graphics.frames.FlxFrame;
import flixel.math.FlxAngle;
import flixel.addons.effects.FlxSkewedSprite;
import openfl.geom.ColorTransform;
import flixel.FlxLayer;

/*
 * its kind of like CustomGroup except transforms are More advanced
 * and actually do stack unlike FlxSpriteGroup
 * (thats what i would say if i could get FunkinGroup inside FunkinGroup working)
 *
 * this should only be used when necessary, dont overuse it as its
 * quite complicated and can tear down performance
 * (would defnitely run better in source)
 * pls credit if used outside of this project ok thx
 */
class FunkinGroup extends FunkinSprite {
    // this is the heart of the entire thing
    // does matrix calculations for me without having to copy paste code...yay
    static var ____dummyLayer:FlxLayer = new FlxLayer();

    public function new() {
		super();
	}

    //////////////////////////////////////////////////////////////////////////////////////////////
    // parity with FlxGroup
    var length/*(get, null)*/:Int;
    function get_length():Int return members.length;

    public var memberAdded:FlxSignal1 = new FlxSignal1();
    public var memberRemoved:FlxSignal1 = new FlxSignal1();

	public var members:Array<FlxSprite> = [];
	public function add(a) { 
        members.push(a);
        memberAdded.dispatch(a);
        return a;
    }

	public function insert(x, a) {
        members.insert(x, a);
        memberAdded.dispatch(a);
        return a;
    }

	public function remove(a, ?s) {
        memberRemoved.dispatch(a);
        members.remove(a, s);
        return a;
    }

	public function forEach(f) {
		for (i in members) {
			if (i != null) f(i);
		}
	}
	public function forEachAlive(f) {
		for (i in members) {
			if (i == null || !i.alive || !i.exists) continue;
			f(i);
		}
	}
    override function destroy() {
		while (members.length > 0) {
            var bember = members.shift();
			bember.kill();
			bember.destroy();
		}
		super.destroy();
	}

    override public function update(elapsed) {
		super.update(elapsed);
		for (child in members) {
            if (child == null || !child.alive || !child.active || !child.exists) continue;
            child.update(elapsed);
        }
	}

    //////////////////////////////////////////////////////////////////////////////////////////////
    // bullshit land

    override public function isOnScreen(camera:FlxCamera) {
        return (
            x > ((camera.scroll.x * scrollFactor.x) - width ) && x < ((camera.scroll.x * scrollFactor.x) + camera.width) &&
            y > ((camera.scroll.y * scrollFactor.y) - height) && y < ((camera.scroll.y * scrollFactor.y) + camera.height)
        ) || forceIsOnScreen;
    }

    static var ____dumpCT = new ColorTransform();
	override public function draw() {
        if (!visible || alpha <= 0 || !alive || !exists) return;
        var oldDefaultCameras = FlxCamera._defaultCameras;
		if (_cameras != null) FlxCamera._defaultCameras = _cameras;

        for (camera in FlxCamera._defaultCameras) {
            if (!isOnScreen(camera)) return;
        }

        // having a layer prevents drawing to camera!!!!! waow
        final ____layer = layer;
        layer = ____dummyLayer;
        super.draw();
        layer = ____layer;

        ____dumpCT.__copyFrom(colorTransform);
		for (child in members) {
            if (!child.visible || !child.exists || !child.alive) continue;
            
            final ogX = camera.scroll.x, ogY = camera.scroll.y;
            camera.scroll.set();
            ____dumpCT.concat(child.colorTransform);

            // having a layer prevents drawing to camera!!!!! waow
            child.layer = ____dummyLayer;
            child.draw();
            child.layer = null;

            child._matrix.concat(_matrix);
            child._matrix.translate(
                -ogX * child.scrollFactor.x * scrollFactor.x,
                -ogY * child.scrollFactor.y * scrollFactor.y
            );

            for (camera in FlxCamera._defaultCameras) {
                if (layer != null) {
                    layer.drawPixels(
                        child, camera,
                        child._frame,
                        child.framePixels,
                        child._matrix,
                        ____dumpCT,
                        child.blend ?? blend,
                        antialiasing && child.antialiasing,
                        child.shaderEnabled ? child.shader : null,
                        child.wrapMode
                    );
                } else {
                    camera.drawPixels(
                        child._frame,
                        child.framePixels,
                        child._matrix,
                        ____dumpCT,
                        child.blend ?? blend,
                        antialiasing && child.antialiasing,
                        child.shaderEnabled ? child.shader : null,
                        child.wrapMode
                    );
                }
            }

            // reset everything
            child._matrix.identity();
            camera.scroll.set(ogX, ogY);
            ____dumpCT.__copyFrom(colorTransform);

            #if FLX_DEBUG
            FlxBasic.visibleCount++;
            #end
        }
        
        FlxCamera._defaultCameras = oldDefaultCameras;
	}
}

//////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////

/*
// example script
var group = new FunkinGroup();
var groupCam = new FlxCamera();
function postCreate() {
    add(group);

    var test1 = new FunkinSprite(0, 0, Paths.image('menus/menuBG'));
    test1.setGraphicSize(400, 400);
    test1.updateHitbox();
    group.add(test1);

    var test2 = new FlxSprite(300, 300, Paths.image('icon'));
    group.add(test2);

    var richard = new FunkinSprite(0, 0, Paths.image('characters/gf'));
    richard.useRenderTexture = true;
    richard.antialiasing = true;
    richard.scale.set(0.67, 0.67);
    richard.addAnim('ou', 'GF Dancing Beat', 67, true);
    richard.playAnim('ou', true);
    richard.updateHitbox();
    richard.screenCenter();
    group.add(richard);

    // errors for now
    var group2 = new FunkinGroup();
    group.add(group2);

    var test3 = new FlxSprite(200, 100, Paths.image('mario'));
    group2.add(test2);

    group.antialiasing = true;

    //FlxG.cameras.add(groupCam, false);
    //groupCam.bgColor = 0x99000000;
    //group.camera = groupCam;
}

function postUpdate(elapsed) {
    final fuck = elapsed * 150;

    if (controls.LEFT) group.x -= fuck;
    if (controls.DOWN) group.y += fuck;
    if (controls.UP) group.y -= fuck;
    if (controls.RIGHT) group.x += fuck;

    if (FlxG.keys.pressed.Q) group.angle -= fuck * 0.5;
    if (FlxG.keys.pressed.E) group.angle += fuck * 0.5;

    if (FlxG.keys.pressed.J) group.scale.x -= fuck * 0.015;
    if (FlxG.keys.pressed.K) group.scale.y += fuck * 0.015;
    if (FlxG.keys.pressed.I) group.scale.y -= fuck * 0.015;
    if (FlxG.keys.pressed.L) group.scale.x += fuck * 0.015;

    if (FlxG.keys.pressed.NUMPADFOUR ) group.skew.x -= fuck * 0.55;
    if (FlxG.keys.pressed.NUMPADTWO  ) group.skew.y += fuck * 0.55;
    if (FlxG.keys.pressed.NUMPADEIGHT) group.skew.y -= fuck * 0.55;
    if (FlxG.keys.pressed.NUMPADSIX  ) group.skew.x += fuck * 0.55;
}
*/