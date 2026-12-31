import Toybox.Lang;
import Toybox.Test;

(:test)
module CountdownUtil {
    // A workout resting for 90 s, with no buzz given yet.
    function resting() {
        var c = ControllerUtil.startedController(new FakeApi(), new FakeRec(), new FakeUi());
        c.logSet(5, 40.0);
        Haptics.restBuzzedAt = null;
        Haptics.restTickedAt = null;
        Prefs.setRestCountdown(true);
        return c;
    }

    function endOf(rest) {
        return rest["at"] + rest["dur"];
    }
}

(:test)
function restCountsDownInItsLastThreeSeconds(logger as Test.Logger) as Boolean {
    var rest = {"at" => 1000, "dur" => 90};
    Test.assert(!Rest.isCountdown(rest, 1000));
    Test.assert(!Rest.isCountdown(rest, 1086));
    Test.assert(Rest.isCountdown(rest, 1087));
    Test.assert(Rest.isCountdown(rest, 1088));
    Test.assert(Rest.isCountdown(rest, 1089));
    // Zero has its own, longer buzz.
    Test.assert(!Rest.isCountdown(rest, 1090));
    Test.assert(!Rest.isCountdown(rest, 1095));
    Test.assert(!Rest.isCountdown(null, 1000));
    return true;
}

(:test)
function controllerTicksOnEachOfTheLastThreeSecondsThenBuzzes(logger as Test.Logger) as Boolean {
    var c = CountdownUtil.resting();
    var end = CountdownUtil.endOf(Store.rest());
    Test.assert(c.checkRest(end - 4) == null);
    Test.assertEqual(c.checkRest(end - 3), :tick);
    Test.assertEqual(c.checkRest(end - 2), :tick);
    Test.assertEqual(c.checkRest(end - 1), :tick);
    Test.assertEqual(c.checkRest(end), :over);
    Test.assert(c.checkRest(end + 1) == null);
    return true;
}

// The set screen and the sync clock both check the rest, so each second is checked twice.
(:test)
function controllerTicksOncePerSecond(logger as Test.Logger) as Boolean {
    var c = CountdownUtil.resting();
    var end = CountdownUtil.endOf(Store.rest());
    Test.assertEqual(c.checkRest(end - 3), :tick);
    Test.assert(c.checkRest(end - 3) == null);
    Test.assertEqual(c.checkRest(end - 2), :tick);
    Test.assert(c.checkRest(end - 2) == null);
    return true;
}

(:test)
function controllerCountsDownAgainAfterRestIsExtended(logger as Test.Logger) as Boolean {
    var c = CountdownUtil.resting();
    var rest = Store.rest();
    var end = CountdownUtil.endOf(rest);
    Test.assertEqual(c.checkRest(end - 2), :tick);
    Store.setRest(Look.adjustRest(rest, 15, end - 2));
    Test.assert(c.checkRest(end - 1) == null);
    Test.assert(c.checkRest(end) == null);
    Test.assertEqual(c.checkRest(end + 12), :tick);
    Test.assertEqual(c.checkRest(end + 15), :over);
    return true;
}

(:test)
function controllerDoesNotTickAfterRestIsSkipped(logger as Test.Logger) as Boolean {
    var c = CountdownUtil.resting();
    var end = CountdownUtil.endOf(Store.rest());
    c.skipRest();
    Test.assert(c.checkRest(end - 2) == null);
    Test.assert(c.checkRest(end) == null);
    return true;
}

(:test)
function controllerOnlyBuzzesAtZeroWithTheCountdownOff(logger as Test.Logger) as Boolean {
    var c = CountdownUtil.resting();
    var end = CountdownUtil.endOf(Store.rest());
    Prefs.setRestCountdown(false);
    var results = [c.checkRest(end - 3), c.checkRest(end - 2), c.checkRest(end - 1), c.checkRest(end)];
    // Settings outlive the test, so this goes back on before anything can fail.
    Prefs.setRestCountdown(true);
    Test.assert(results[0] == null);
    Test.assert(results[1] == null);
    Test.assert(results[2] == null);
    Test.assertEqual(results[3], :over);
    return true;
}

(:test)
function restCountdownSettingIsRemembered(logger as Test.Logger) as Boolean {
    Prefs.setRestCountdown(false);
    var off = Prefs.restCountdown();
    Prefs.setRestCountdown(true);
    Test.assert(!off);
    Test.assert(Prefs.restCountdown());
    return true;
}
