import Toybox.Lang;
import Toybox.Test;

(:test)
module KeypadUtil {
    function type(keys) {
        var text = "";
        for (var i = 0; i < keys.size(); i++) {
            text = Keypad.press(text, keys[i]);
        }
        return text;
    }

    function weightField() {
        return Prompt.field("weight", "Weight (lb)", 102.5, 5.0, 0, null, :weight, "lb");
    }

    function pad(f) {
        return new KeypadView(f, new Lang.Method(KeypadUtil, :noop));
    }

    function noop(f) {
    }

    function press(view, keys) {
        for (var i = 0; i < keys.size(); i++) {
            view.press(keys[i]);
        }
    }
}

(:test)
function keypadTypesAnyWeight(logger as Test.Logger) as Boolean {
    Test.assertEqual(KeypadUtil.type(["1", "0", "5", ".", "5"]), "105.5");
    Test.assertEqual(Keypad.value("105.5"), 105.5);
    Test.assertEqual(Keypad.value("61.25"), 61.25);
    Test.assertEqual(Keypad.value("0"), 0.0);
    Test.assertEqual(Keypad.value("105."), 105.0);
    Test.assert(Keypad.value("") == null);
    return true;
}

(:test)
function keypadAcceptsOnlyWellFormedNumbers(logger as Test.Logger) as Boolean {
    Test.assertEqual(KeypadUtil.type([".", "5"]), "0.5");
    Test.assertEqual(KeypadUtil.type(["1", ".", "2", ".", "5"]), "1.25");
    Test.assertEqual(KeypadUtil.type(["0", "0", "7"]), "7");
    Test.assertEqual(KeypadUtil.type(["6", "1", ".", "2", "5", "9"]), "61.25");
    Test.assertEqual(KeypadUtil.type(["1", "2", "3", "4", "5"]), "1234");
    Test.assertEqual(KeypadUtil.type(["1", "2", "3", "4", ".", "5"]), "1234.5");
    return true;
}

(:test)
function keypadDeletesTheLastCharacter(logger as Test.Logger) as Boolean {
    Test.assertEqual(KeypadUtil.type(["1", "0", :del]), "1");
    Test.assertEqual(KeypadUtil.type(["1", :del]), "");
    Test.assertEqual(KeypadUtil.type([:del]), "");
    return true;
}

(:test)
function keypadButtonsReachEveryKeyAndWrap(logger as Test.Logger) as Boolean {
    var focus = 0;
    for (var i = 0; i < Keypad.KEYS.size(); i++) {
        Test.assertEqual(focus, i);
        focus = Keypad.move(focus, 1);
    }
    Test.assertEqual(focus, 0);
    Test.assertEqual(Keypad.KEYS[Keypad.move(0, -1)], :ok);
    // A touch watch shows no highlight until a button is used.
    Test.assertEqual(Keypad.move(null, 1), 0);
    return true;
}

(:test)
function keypadKeysStayOnTheScreenWithoutOverlap(logger as Test.Logger) as Boolean {
    var screens = [[218, 218, true], [260, 260, true], [454, 454, true], [320, 360, false]];
    for (var s = 0; s < screens.size(); s++) {
        var w = screens[s][0];
        var h = screens[s][1];
        var rects = Keypad.rects(w, h, screens[s][2]);
        Test.assertEqual(rects.size(), 13);
        for (var i = 0; i < rects.size(); i++) {
            var r = rects[i];
            var top = screens[s][2] ? Layout.chord(w / 2, h / 2, r[1]) : w;
            var bottom = screens[s][2] ? Layout.chord(w / 2, h / 2, r[1] + r[3]) : w;
            var room = top < bottom ? top : bottom;
            Test.assert(r[0] >= (w - room) / 2 - 1 && r[0] + r[2] <= (w + room) / 2 + 1);
            Test.assert(r[1] >= 0 && r[1] + r[3] <= h);
            for (var j = 0; j < i; j++) {
                var o = rects[j];
                Test.assert(r[0] >= o[0] + o[2] || o[0] >= r[0] + r[2] || r[1] >= o[1] + o[3] || o[1] >= r[1] + r[3]);
            }
        }
    }
    return true;
}

(:test)
function keypadViewSetsTheTypedWeight(logger as Test.Logger) as Boolean {
    var f = KeypadUtil.weightField();
    KeypadUtil.press(KeypadUtil.pad(f), ["1", "0", "5", ".", "5", :ok]);
    Test.assertEqual(f["value"], 105.5);
    return true;
}

(:test)
function keypadViewKeepsTheWeightWhenNothingWasTyped(logger as Test.Logger) as Boolean {
    var f = KeypadUtil.weightField();
    KeypadUtil.press(KeypadUtil.pad(f), [:ok]);
    Test.assertEqual(f["value"], 102.5);
    // Back drops what was typed, one character at a time, and changes nothing.
    var view = KeypadUtil.pad(f);
    view.press("9");
    view.back();
    Test.assertEqual(view.text, "");
    view.back();
    Test.assertEqual(f["value"], 102.5);
    return true;
}

(:test)
function keypadViewWorksWithButtonsAlone(logger as Test.Logger) as Boolean {
    var f = KeypadUtil.weightField();
    var view = KeypadUtil.pad(f);
    view.focus = 0;
    view.move(1);
    view.enter();
    Test.assertEqual(view.text, "2");
    view.move(-1);
    view.move(-1);
    view.enter();
    Test.assertEqual(f["value"], 2.0);
    // Without a highlight (typed by touch) Start confirms.
    view = KeypadUtil.pad(f);
    view.focus = null;
    KeypadUtil.press(view, ["7", "0"]);
    view.enter();
    Test.assertEqual(f["value"], 70.0);
    return true;
}
