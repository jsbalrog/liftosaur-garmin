import Toybox.Lang;

module Rest {
    const COUNTDOWN = 3;

    function remaining(rest, nowSec) {
        if (rest == null) {
            return 0;
        }
        var left = rest["at"] + rest["dur"] - nowSec;
        return left > 0 ? left : 0;
    }

    function overtime(rest, nowSec) {
        if (rest == null) {
            return 0;
        }
        var over = nowSec - rest["at"] - rest["dur"];
        return over > 0 ? over : 0;
    }

    // The last seconds of a rest, which each get a short buzz.
    function isCountdown(rest, nowSec) {
        var left = remaining(rest, nowSec);
        return left > 0 && left <= COUNTDOWN;
    }

    function clock(seconds) {
        return (seconds / 60).toString() + ":" + (seconds % 60).format("%02d");
    }
}
