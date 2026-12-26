import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Types an exact weight into a Prompt field. By touch, tap the keys; with buttons, Up and Down move the
// highlight and Start presses the key. done is called with the field after OK.
class KeypadView extends WatchUi.View {
    var text = "";
    var focus;
    var _field;
    var _done;

    function initialize(f, done) {
        View.initialize();
        _field = f;
        _done = done;
        focus = System.getDeviceSettings().isTouchScreen ? null : 0;
    }

    function press(key) {
        if (key == :ok) {
            confirm();
            return;
        }
        text = Keypad.press(text, key);
        WatchUi.requestUpdate();
    }

    function confirm() {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        var v = Keypad.value(text);
        if (v != null) {
            _field["value"] = v;
            _done.invoke(_field);
        }
    }

    function move(dir) {
        focus = Keypad.move(focus, dir);
        WatchUi.requestUpdate();
    }

    function enter() {
        press(focus == null ? :ok : Keypad.KEYS[focus]);
    }

    function back() {
        if (text.length() > 0) {
            press(:del);
        } else {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
    }

    function rects(w, h) {
        return Keypad.rects(w, h, System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND);
    }

    function tap(xy) {
        var s = System.getDeviceSettings();
        var keys = rects(s.screenWidth, s.screenHeight);
        for (var i = 0; i < keys.size(); i++) {
            var r = keys[i];
            if (xy[0] >= r[0] && xy[0] <= r[0] + r[2] && xy[1] >= r[1] && xy[1] <= r[1] + r[3]) {
                focus = null;
                press(Keypad.KEYS[i]);
                return;
            }
        }
    }

    // The largest font whose digits leave some room in a key.
    function keyFont(height) {
        var fonts = [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL, Graphics.FONT_TINY];
        for (var i = 0; i < fonts.size(); i++) {
            if (Theme.capH(fonts[i]) * 3 / 2 <= height) {
                return fonts[i];
            }
        }
        return Graphics.FONT_XTINY;
    }

    function onUpdate(dc) {
        Theme.clear(dc);
        var keys = rects(dc.getWidth(), dc.getHeight());
        var font = keyFont(keys[0][3]);
        // The old weight in grey until something is typed.
        var isTyped = text.length() > 0;
        var shown = isTyped ? text : Prompt.text(_field);
        Theme.twoTone(dc, dc.getHeight() / 10, font, shown, isTyped ? Theme.GREEN : Theme.GREY, " " + _field["unit"], Theme.GREY);
        for (var i = 0; i < keys.size(); i++) {
            var r = keys[i];
            var key = Keypad.KEYS[i];
            dc.setColor(key == :ok ? Theme.PURPLE : Theme.BOX, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(r[0], r[1], r[2], r[3], r[3] / 3);
            if (i == focus) {
                dc.setColor(Theme.TEXT, Graphics.COLOR_TRANSPARENT);
                dc.setPenWidth(r[3] / 14 > 2 ? r[3] / 14 : 2);
                dc.drawRoundedRectangle(r[0] + 1, r[1] + 1, r[2] - 2, r[3] - 2, r[3] / 3);
                dc.setPenWidth(1);
            }
            var label = key == :ok ? "OK" : (key == :del ? "DEL" : key);
            dc.setColor(Theme.TEXT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(r[0] + r[2] / 2, r[1] + r[3] / 2, key == :ok || key == :del ? Graphics.FONT_XTINY : font, label,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }
}

// Buttons go through onKey, so a tap (which the behavior maps to onSelect) reaches onTap.
class KeypadDelegate extends WatchUi.BehaviorDelegate {
    var _view;

    function initialize(view) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onKey(evt) {
        var key = evt.getKey();
        if (key == WatchUi.KEY_ENTER) {
            _view.enter();
        } else if (key == WatchUi.KEY_UP) {
            _view.move(-1);
        } else if (key == WatchUi.KEY_DOWN) {
            _view.move(1);
        } else if (key == WatchUi.KEY_ESC) {
            _view.back();
        } else {
            return false;
        }
        return true;
    }

    function onTap(evt) {
        _view.tap(evt.getCoordinates());
        return true;
    }

    function onSwipe(evt) {
        if (evt.getDirection() == WatchUi.SWIPE_RIGHT) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }

    function onSelect() { return false; }
    function onBack() { return false; }
    function onNextPage() { return false; }
    function onPreviousPage() { return false; }
}
