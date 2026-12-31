import Toybox.Lang;

// The number pad's keys, what they do to the typed text, and where they sit on the screen.
module Keypad {
    const KEYS = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", :del, :ok];
    const WHOLE_DIGITS = 4;
    const DECIMALS = 2;

    // The typed text after a key; a key that would make a bad number changes nothing.
    function press(text, key) {
        if (key == :del) {
            return text.length() > 0 ? text.substring(0, text.length() - 1) : text;
        }
        var point = text.find(".");
        if (key.equals(".")) {
            return point != null ? text : (text.length() == 0 ? "0." : text + ".");
        }
        if (text.equals("0")) {
            return key;
        }
        var full = point == null ? text.length() >= WHOLE_DIGITS : text.length() - point > DECIMALS;
        return full ? text : text + key;
    }

    function value(text) {
        return text.length() == 0 ? null : text.toFloat();
    }

    // The highlighted key for Up and Down; null until a button is used on a touch watch.
    function move(focus, dir) {
        return focus == null ? 0 : (focus + dir + KEYS.size()) % KEYS.size();
    }

    // [x, y, w, h] of each key: three columns under the typed text, and OK below them.
    function rects(w, h, isRound) {
        var rowH = h / 6;
        var gap = h / 80 > 2 ? h / 80 : 2;
        // The first and last rows of digits are as far from the middle, so one chord fits both.
        var gridW = isRound ? Layout.chord(w / 2, h / 2, rowH) : w * 9 / 10;
        var cellW = (gridW - gap * 2) / 3;
        var x0 = (w - cellW * 3 - gap * 2) / 2;
        var out = [];
        for (var i = 0; i < KEYS.size() - 1; i++) {
            out.add([x0 + (i % 3) * (cellW + gap), rowH * (1 + i / 3) + gap / 2, cellW, rowH - gap]);
        }
        var okW = w * 2 / 5;
        out.add([(w - okW) / 2, rowH * 5 + gap / 2, okW, rowH * 7 / 10]);
        return out;
    }
}
