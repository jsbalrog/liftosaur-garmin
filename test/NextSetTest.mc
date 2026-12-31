import Toybox.Lang;
import Toybox.Test;

// Which set comes next, as in Liftosaur (Progress_getNextEntry): supersets alternate, other exercises are
// finished first, then the next open exercise forward, wrapping to the first.
(:test)
module NextSetUtil {
    // Exercises as [id, warmups, sets, superset].
    function raw(spec) {
        var entries = [];
        for (var i = 0; i < spec.size(); i++) {
            var id = spec[i][0];
            var warmups = [];
            for (var j = 0; j < spec[i][1]; j++) {
                warmups.add(Fixtures.set(id + "w" + j, j, true, 10, "50lb", 60, []));
            }
            var sets = [];
            for (var j = 0; j < spec[i][2]; j++) {
                sets.add(Fixtures.set(id + j, j, false, 10, "50lb", 60, []));
            }
            entries.add({"entryId" => id, "exerciseId" => id, "equipment" => null, "name" => id, "superset" => spec[i][3],
                "hasUpdateScript" => false, "promptedVars" => [], "warmupSets" => warmups, "sets" => sets});
        }
        var r = Fixtures.workoutRaw([]);
        r["entries"] = entries;
        return r;
    }

    function controller(api, spec) {
        Store.clearAll();
        var c = new Controller(api, new FakeRec(), new FakeUi());
        c.boot();
        api.respond(200, Fixtures.response(raw(spec)));
        return c;
    }

    // The set the watch shows, by its id; "done" when none is left.
    function shown() {
        var p = Store.cursor();
        return p == null ? "done" : Store.workout()["entries"][p[0]]["sets"][p[1]]["setId"];
    }

    function log(c, setId) {
        var entries = Store.workout()["entries"];
        for (var i = 0; i < entries.size(); i++) {
            for (var j = 0; j < entries[i]["sets"].size(); j++) {
                if (setId.equals(entries[i]["sets"][j]["setId"])) {
                    c.logSetAt(i, j, 10, 50.0);
                }
            }
        }
        return shown();
    }

    // Logs whatever the watch shows until nothing is left.
    function follow(c) {
        var order = "";
        for (var i = 0; i < 30 && !shown().equals("done"); i++) {
            order += shown() + " ";
            log(c, shown());
        }
        return order;
    }
}

(:test)
function nextSetAlternatesInASuperset(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["a", 0, 2, "S"], ["b", 0, 2, "S"], ["c", 0, 1, null]]);
    Test.assertEqual(NextSetUtil.follow(c), "a0 b0 a1 b1 c0 ");
    return true;
}

(:test)
function nextSetFinishesALongerSupersetExerciseAlone(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["a", 0, 1, "S"], ["b", 0, 3, "S"], ["x", 0, 1, "S"], ["c", 0, 1, null]]);
    Test.assertEqual(NextSetUtil.follow(c), "a0 b0 x0 b1 b2 c0 ");
    return true;
}

(:test)
function nextSetKeepsSeparateSupersetsApart(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["a", 0, 2, "S"], ["b", 0, 2, "S"], ["c", 0, 2, "T"], ["d", 0, 2, "T"]]);
    Test.assertEqual(NextSetUtil.follow(c), "a0 b0 a1 b1 c0 d0 c1 d1 ");
    return true;
}

(:test)
function nextSetFinishesWarmupsBeforeAlternating(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["a", 2, 2, "S"], ["b", 1, 2, "S"]]);
    Test.assertEqual(NextSetUtil.follow(c), "aw0 aw1 a0 bw0 b0 a1 b1 ");
    return true;
}

(:test)
function nextSetGoesForwardPastAnUnfinishedExercise(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["a", 0, 2, null], ["b", 0, 1, null], ["c", 0, 1, null]]);
    Test.assertEqual(NextSetUtil.log(c, "a0"), "a1");
    // a1 is left open: on to c, and back to it only at the end.
    Test.assertEqual(NextSetUtil.log(c, "b0"), "c0");
    Test.assertEqual(NextSetUtil.log(c, "c0"), "a1");
    Test.assertEqual(NextSetUtil.log(c, "a1"), "done");
    return true;
}

// A real workout: the fourth curl was left open, and the watch kept going back to it.
(:test)
function nextSetFollowsAWorkoutWithSupersetsAndALeftoverSet(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["curl", 0, 4, null], ["thrust", 0, 2, null],
        ["abductor", 0, 2, "A"], ["calf", 0, 2, "A"], ["carry", 0, 1, null]]);
    NextSetUtil.log(c, "curl0");
    NextSetUtil.log(c, "curl1");
    Test.assertEqual(NextSetUtil.log(c, "curl2"), "curl3");
    Test.assertEqual(NextSetUtil.log(c, "thrust0"), "thrust1");
    Test.assertEqual(NextSetUtil.log(c, "thrust1"), "abductor0");
    Test.assertEqual(NextSetUtil.follow(c), "abductor0 calf0 abductor1 calf1 carry0 curl3 ");
    return true;
}

(:test)
function nextSetPassesSkippedSetsInASuperset(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["a", 0, 2, "S"], ["b", 0, 1, "S"], ["c", 0, 1, null]]);
    Test.assertEqual(NextSetUtil.log(c, "a0"), "b0");
    c.skipSet();
    Test.assertEqual(NextSetUtil.shown(), "a1");
    Test.assertEqual(NextSetUtil.log(c, "a1"), "c0");
    return true;
}

(:test)
function nextSetReturnsToAnUndoneSupersetSet(logger as Test.Logger) as Boolean {
    var c = NextSetUtil.controller(new FakeApi(), [["a", 0, 3, "S"], ["b", 0, 3, "S"]]);
    NextSetUtil.log(c, "a0");
    NextSetUtil.log(c, "b0");
    Test.assertEqual(NextSetUtil.log(c, "a1"), "b1");
    c.undoSet(0, 1);
    Test.assertEqual(NextSetUtil.shown(), "a1");
    Test.assertEqual(NextSetUtil.log(c, "a1"), "b1");
    return true;
}

(:test)
function nextSetAlternatesAfterASetLoggedOnThePhone(logger as Test.Logger) as Boolean {
    var api = new FakeApi();
    var spec = [["a", 0, 2, "S"], ["b", 0, 2, "S"]];
    var c = NextSetUtil.controller(api, spec);
    c.sync().poll();
    var raw = NextSetUtil.raw(spec);
    raw["entries"][0]["sets"][0]["completed"] = {"reps" => 10, "weight" => "50lb"};
    api.respond(200, Fixtures.response(raw));
    Test.assertEqual(NextSetUtil.shown(), "b0");
    return true;
}
