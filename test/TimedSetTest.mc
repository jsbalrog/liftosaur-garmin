import Toybox.Lang;
import Toybox.Test;

(:test)
function timedSetPhasesAndClock(logger as Test.Logger) as Boolean {
    var run = TimedSet.begin(100, 60);
    Test.assertEqual(TimedSet.phase(run, 102), :ready);
    Test.assertEqual(TimedSet.readyLeft(run, 102), 3);
    Test.assertEqual(TimedSet.text(run, 102), "3");
    Test.assertEqual(TimedSet.phase(run, 105), :work);
    Test.assertEqual(TimedSet.elapsed(run, 105), 0);
    Test.assertEqual(TimedSet.elapsed(run, 135), 30);
    Test.assert(TestUtil.near(TimedSet.fraction(run, 135), 0.5));
    Test.assertEqual(TimedSet.text(run, 117), "0:12");
    Test.assertEqual(TimedSet.isDone(run, 164), false);
    Test.assertEqual(TimedSet.isDone(run, 165), true);
    Test.assert(TestUtil.near(TimedSet.fraction(run, 200), 1.0));
    return true;
}

(:test)
function timedSetSkipsGetReady(logger as Test.Logger) as Boolean {
    var run = TimedSet.begin(100, 60);
    run = TimedSet.skipReady(run, 102);
    Test.assertEqual(TimedSet.phase(run, 102), :work);
    Test.assertEqual(TimedSet.elapsed(run, 112), 10);
    return true;
}

(:test)
function timedSetCompletedBody(logger as Test.Logger) as Boolean {
    var one = TimedSet.completed({"reps" => 1}, [55]);
    Test.assertEqual(one["setTimer"], 55);
    Test.assertEqual(one["reps"], 1);
    Test.assert(!one.hasKey("setTimerLeft"));
    var two = TimedSet.completed({"reps" => 1, "weight" => "10kg"}, [40, 60]);
    Test.assertEqual(two["setTimerLeft"], 40);
    Test.assertEqual(two["setTimer"], 60);
    Test.assertEqual(two["weight"], "10kg");
    return true;
}

// Liftosaur fills missing left reps with the programmed reps, not the reps the set was logged with.
(:test)
function timedSetSendsTheRepsForBothSides(logger as Test.Logger) as Boolean {
    var two = TimedSet.completed({"reps" => 3}, [40, 60]);
    Test.assertEqual(two["reps"], 3);
    Test.assertEqual(two["repsLeft"], 3);
    Test.assert(!TimedSet.completed({"reps" => 3}, [55]).hasKey("repsLeft"));
    return true;
}

(:test)
module TimedInputUtil {
    // Starts the first set (5 x 40 kg) as a 30 s hold with extra values, on a controller with a fake API.
    // Returns [timer view, api, rec]; restore puts the app's own controller back.
    var _original;

    function start(extra) {
        Store.clearAll();
        var raw = Fixtures.workoutRaw([]);
        var set = raw["entries"][0]["warmupSets"][0];
        set["setTimer"] = 30;
        var keys = extra.keys();
        for (var i = 0; i < keys.size(); i++) {
            set[keys[i]] = extra[keys[i]];
        }
        Store.setWorkout(SlimWorkout.slim(raw));
        var api = new FakeApi();
        var rec = new FakeRec();
        rec.active = true;
        var app = Toybox.Application.getApp();
        _original = app.controller;
        app.controller = new Controller(api, rec, new FakeUi());
        var view = new ActiveSetView();
        view.current();
        return [view.logSet(), api, rec];
    }

    function restore() {
        var app = Toybox.Application.getApp();
        app.controller = _original;
    }
}

// Liftosaur refuses a set that asks for RPE without one, which stops the sync.
(:test)
function timedSetWithRpeAsksForItAfterTheHold(logger as Test.Logger) as Boolean {
    var t = TimedInputUtil.start({"logRpe" => true, "rpe" => 7});
    try {
        var input = t[0].finishSide(28);
        // Nothing is logged until the RPE is in.
        Test.assertEqual(t[1].pending(), 0);
        Test.assertEqual(t[2].laps, 0);
        Test.assert(input != null);
        Test.assertEqual(input.fields.size(), 1);
        Test.assertEqual(input.fields[0]["key"], "rpe");
        input.step(1);
        input.next();
        var c = t[1].last()["body"]["completed"];
        Test.assert(TestUtil.near(c["rpe"], 7.5));
        Test.assertEqual(c["setTimer"], 28);
        Test.assertEqual(c["reps"], 5);
        Test.assertEqual(c["weight"], "40kg");
        Test.assertEqual(t[2].laps, 1);
    } finally {
        TimedInputUtil.restore();
    }
    return true;
}

(:test)
function timedOneSidedSetAsksOnceAfterBothSides(logger as Test.Logger) as Boolean {
    var t = TimedInputUtil.start({"logRpe" => true, "askWeight" => true, "isUnilateral" => true});
    try {
        Test.assert(t[0].finishSide(20) == null);
        var input = t[0].finishSide(30);
        Test.assertEqual(input.fields.size(), 2);
        input.step(1);
        input.next();
        input.next();
        var c = t[1].last()["body"]["completed"];
        Test.assertEqual(c["setTimerLeft"], 20);
        Test.assertEqual(c["reps"], 5);
        Test.assertEqual(c["repsLeft"], 5);
        Test.assertEqual(c["setTimer"], 30);
        Test.assertEqual(c["weight"], "42.5kg");
        Test.assert(TestUtil.near(c["rpe"], 8.0));
    } finally {
        TimedInputUtil.restore();
    }
    return true;
}

(:test)
function timedSetWithoutInputsLogsWhenTheHoldEnds(logger as Test.Logger) as Boolean {
    var t = TimedInputUtil.start({});
    try {
        Test.assert(t[0].finishSide(30) == null);
        Test.assertEqual(t[1].last()["body"]["completed"]["setTimer"], 30);
        Test.assertEqual(t[2].laps, 1);
    } finally {
        TimedInputUtil.restore();
    }
    return true;
}
