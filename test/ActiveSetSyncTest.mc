import Toybox.Lang;
import Toybox.Test;

(:test)
module ActiveSetSyncUtil {
    function seed() {
        Store.clearAll();
        Store.setWorkout(SlimWorkout.slim(Fixtures.workoutRaw([])));
        var view = new ActiveSetView();
        view.current();
        return view;
    }

    function update(weight, reps, completed) {
        var raw = Fixtures.workoutRaw([]);
        var set = raw["entries"][0]["warmupSets"][0];
        set["weight"] = weight;
        set["reps"] = reps;
        set["completed"] = completed;
        Store.setWorkout(SlimWorkout.slim(raw));
    }

    function scenario(phoneWeight, phoneReps, watchWeight, watchReps, expectedWeight, expectedReps) {
        var view = seed();
        update("60kg", 8, null);
        // Start a fresh screen at the agreed 60 kg / 8 reps baseline.
        view = new ActiveSetView();
        view.current();
        if (watchWeight != null) {
            view.setValue([Prompt.field("weight", "Weight", watchWeight, 2.5, 0, null, :weight, "kg")]);
        }
        if (watchReps != null) {
            view.setValue([Prompt.field("reps", "Reps", watchReps, 1, 0, null, :reps, null)]);
        }
        var api = new FakeApi();
        var sync = new Sync(api, new FakeListener());
        sync.poll();
        var raw = Fixtures.workoutRaw([]);
        raw["entries"][0]["warmupSets"][0]["weight"] = phoneWeight;
        raw["entries"][0]["warmupSets"][0]["reps"] = phoneReps;
        api.respond(200, Fixtures.response(raw));
        view.current();
        Test.assertEqual(view._weight, expectedWeight);
        Test.assertEqual(view._reps, expectedReps);
        return true;
    }

}

(:test)
function activeSetFollowsPhoneWeightWithoutEdits(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("65kg", 8, null, null, 65.0, 8);
}

(:test)
function activeSetFollowsPhoneRepsWithoutEdits(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("60kg", 10, null, null, 60.0, 10);
}

(:test)
function activeSetFollowsBothPhoneFieldsWithoutEdits(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("65kg", 10, null, null, 65.0, 10);
}

(:test)
function activeSetKeepsWatchWeightOnPhoneConflict(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("65kg", 8, 62.5, null, 62.5, 8);
}

(:test)
function activeSetKeepsWatchRepsOnPhoneConflict(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("60kg", 10, null, 9, 60.0, 9);
}

(:test)
function activeSetFollowsPhoneWeightWithWatchReps(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("65kg", 8, null, 9, 65.0, 9);
}

(:test)
function activeSetFollowsPhoneRepsWithWatchWeight(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("60kg", 10, 62.5, null, 62.5, 10);
}

(:test)
function activeSetKeepsBothWatchFieldsOnPhoneConflict(logger as Test.Logger) as Boolean {
    return ActiveSetSyncUtil.scenario("65kg", 10, 62.5, 9, 62.5, 9);
}

(:test)
function activeSetReturningToWeightBaselineFollowsLatestPhoneValue(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.toggleField();
    view.adjust(1);
    ActiveSetSyncUtil.update("50kg", 8, null);
    view.current();
    ActiveSetSyncUtil.update("55kg", 9, null);
    view.current();
    Test.assertEqual(view._weight, 42.5);
    Test.assertEqual(view._reps, 9);
    Test.assert(view._field == :weight);
    view.adjust(-1);
    view.current();
    Test.assertEqual(view._weight, 55.0);
    return true;
}

(:test)
function activeSetReturningToRepsBaselineFollowsLatestPhoneValue(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.adjust(1);
    ActiveSetSyncUtil.update("50kg", 8, null);
    view.current();
    ActiveSetSyncUtil.update("55kg", 9, null);
    view.current();
    Test.assertEqual(view._reps, 6);
    Test.assertEqual(view._weight, 55.0);
    view.adjust(-1);
    view.current();
    Test.assertEqual(view._reps, 9);
    return true;
}

(:test)
function activeSetTouchConfirmationKeepsEditMadeWhilePhoneUpdates(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var editor = view.editField(:weight);
    editor.step(1);
    ActiveSetSyncUtil.update("50kg", 8, null);
    editor.next();
    view.current();
    Test.assertEqual(view._weight, 42.5);
    Test.assertEqual(view._reps, 8);
    return true;
}

(:test)
function activeSetTouchCancellationFollowsPhoneUpdates(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var editor = view.editField(:reps);
    editor.step(1);
    ActiveSetSyncUtil.update("50kg", 8, null);
    editor.back();
    view.current();
    Test.assertEqual(view._weight, 50.0);
    Test.assertEqual(view._reps, 8);
    return true;
}

(:test)
function activeSetTouchUnchangedConfirmationFollowsPhoneUpdates(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var editor = view.editField(:weight);
    ActiveSetSyncUtil.update("50kg", 8, null);
    editor.next();
    view.current();
    Test.assertEqual(view._weight, 50.0);
    Test.assertEqual(view._reps, 8);
    return true;
}

(:test)
function activeSetTouchUnchangedConfirmationDoesNotUndoRefresh(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var editor = view.editField(:weight);
    ActiveSetSyncUtil.update("50kg", 8, null);
    view.current();
    editor.next();
    view.current();
    Test.assertEqual(view._weight, 50.0);
    Test.assertEqual(view._reps, 8);
    return true;
}

(:test)
function activeSetTouchUnchangedRepsDoNotUndoRefresh(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var editor = view.editField(:reps);
    ActiveSetSyncUtil.update("50kg", 8, null);
    view.current();
    editor.next();
    view.current();
    Test.assertEqual(view._reps, 8);
    Test.assertEqual(view._weight, 50.0);
    return true;
}

(:test)
function activeSetTouchWeightUsesEditorUnitAfterRefresh(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var editor = view.editField(:weight);
    editor.step(1);
    ActiveSetSyncUtil.update("100lb", 8, null);
    view.current();
    editor.next();
    view.current();
    Test.assertEqual(view._unit, "lb");
    Test.assert(TestUtil.near(view._weight, Weight.convert(42.5, "kg", "lb")));
    Test.assertEqual(view._reps, 8);
    return true;
}

(:test)
function activeSetSavedCompletedEditFollowsPhoneBeforeNextDraw(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view._pos = [0, 0];
    ActiveSetSyncUtil.update("40kg", 5, {"reps" => 5, "weight" => "40kg"});
    view.current();
    view.toggleField();
    view.adjust(1);
    var api = new FakeApi();
    var controller = new Controller(api, new FakeRec(), new FakeUi());
    var app = Toybox.Application.getApp();
    var original = app.controller;
    app.controller = controller;
    try {
        view.logSet();
        Test.assertEqual(api.last()["body"]["completed"]["weight"], "42.5kg");
        var raw = Fixtures.workoutRaw(["squatw"]);
        raw["entries"][0]["warmupSets"][0]["completed"]["weight"] = "45kg";
        api.respond(200, Fixtures.response(raw));
        // Inspect that same completed set, before any intermediate redraw.
        view._pos = [0, 0];
        view.current();
        Test.assertEqual(view._weight, 45.0);
    } finally {
        app.controller = original;
    }
    return true;
}

(:test)
function activeSetPromptSaveFollowsLaterPhoneValues(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view._pos = [0, 0];
    ActiveSetSyncUtil.update("40kg", 5, {"reps" => 5, "weight" => "40kg"});
    view.current();
    view.toggleField();
    view.adjust(1);
    var api = new FakeApi();
    var controller = new Controller(api, new FakeRec(), new FakeUi());
    var app = Toybox.Application.getApp();
    var original = app.controller;
    app.controller = controller;
    try {
        var log = new PromptLog(view, [0, 0], {"reps" => 5, "weight" => "42.5kg"}, 42.5, true);
        log.run([]);
        Test.assertEqual(api.last()["body"]["completed"]["weight"], "42.5kg");
        var raw = Fixtures.workoutRaw(["squatw"]);
        raw["entries"][0]["warmupSets"][0]["completed"]["weight"] = "45kg";
        api.respond(200, Fixtures.response(raw));
        view._pos = [0, 0];
        view.current();
        Test.assertEqual(view._weight, 45.0);
    } finally {
        app.controller = original;
    }
    return true;
}

(:test)
function activeSetRefreshesPhoneWeightAndReps(logger as Test.Logger) as Boolean {
    Store.clearAll();
    Store.setWorkout(SlimWorkout.slim(Fixtures.workoutRaw([])));
    var view = new ActiveSetView();
    view.current();
    Test.assertEqual(view._weight, 40.0);
    var api = new FakeApi();
    var sync = new Sync(api, new FakeListener());
    sync.poll();
    var raw = Fixtures.workoutRaw([]);
    raw["entries"][0]["warmupSets"][0]["weight"] = "45kg";
    raw["entries"][0]["warmupSets"][0]["reps"] = 8;
    api.respond(200, Fixtures.response(raw));
    view.current();
    Test.assertEqual(view._weight, 45.0);
    Test.assertEqual(view._reps, 8);
    return true;
}

(:test)
function activeSetKeepsButtonWeightEditButRefreshesReps(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.toggleField();
    view.adjust(1);
    ActiveSetSyncUtil.update("50kg", 8, null);
    view.current();
    Test.assertEqual(view._weight, 42.5);
    Test.assertEqual(view._reps, 8);
    // Repeated redraws must not turn a local edit into an untouched field.
    view.current();
    Test.assertEqual(view._weight, 42.5);
    return true;
}

(:test)
function activeSetKeepsRepsEditButRefreshesWeight(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.adjust(1);
    ActiveSetSyncUtil.update("50kg", 8, null);
    view.current();
    Test.assertEqual(view._reps, 6);
    Test.assertEqual(view._weight, 50.0);
    return true;
}

(:test)
function activeSetKeepsTouchWeightEditButRefreshesReps(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.setValue([Prompt.field("weight", "Weight", 47.5, 2.5, 0, null, :weight, "kg")]);
    ActiveSetSyncUtil.update("50kg", 8, null);
    view.current();
    Test.assertEqual(view._weight, 47.5);
    Test.assertEqual(view._reps, 8);
    return true;
}

(:test)
function activeSetRefreshesCompletedResults(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view._pos = [0, 0];
    ActiveSetSyncUtil.update("40kg", 5, {"reps" => 5, "weight" => "42kg"});
    view.current();
    ActiveSetSyncUtil.update("40kg", 5, {"reps" => 7, "weight" => "45kg"});
    view.current();
    Test.assertEqual(view._reps, 7);
    Test.assertEqual(view._weight, 45.0);
    return true;
}

(:test)
function activeSetRefreshesUnitsAndWeightAvailability(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    ActiveSetSyncUtil.update("100lb", 5, null);
    view.current();
    Test.assertEqual(view._unit, "lb");
    Test.assertEqual(view._step, 5.0);
    Test.assertEqual(view._weight, 100.0);
    ActiveSetSyncUtil.update(null, 5, null);
    view.current();
    Test.assert(view._weight == null);
    return true;
}

(:test)
function activeSetConvertsLocalWeightWhenServerChangesUnit(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.toggleField();
    view.adjust(1);
    ActiveSetSyncUtil.update("100lb", 5, null);
    view.current();
    Test.assertEqual(view._unit, "lb");
    Test.assert(TestUtil.near(view._weight, Weight.convert(42.5, "kg", "lb")));
    return true;
}

(:test)
function activeSetFollowsServerAgainAfterEditsMatch(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.toggleField();
    view.adjust(1);
    ActiveSetSyncUtil.update("42.5kg", 5, null);
    view.current();
    ActiveSetSyncUtil.update("45kg", 5, null);
    view.current();
    Test.assertEqual(view._weight, 45.0);
    return true;
}

(:test)
function activeSetResetsEditsForAnotherSetAndCompletion(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.adjust(1);
    view._pos = [0, 1];
    view.current();
    Test.assertEqual(view._reps, 5);
    Test.assertEqual(view._weight, 100.0);
    view._pos = [0, 0];
    view.current();
    view.adjust(1);
    ActiveSetSyncUtil.update("40kg", 5, {"reps" => 9, "weight" => "45kg"});
    view.current();
    Test.assertEqual(view._reps, 9);
    Test.assertEqual(view._weight, 45.0);
    ActiveSetSyncUtil.update("40kg", 5, null);
    view.current();
    Test.assertEqual(view._reps, 5);
    Test.assertEqual(view._weight, 40.0);
    return true;
}

(:test)
function activeSetResetsEditsForReplacementWorkout(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view.adjust(1);
    var raw = Fixtures.workoutRaw([]);
    raw["startTime"] = Fixtures.START + 1000l;
    Store.setWorkout(SlimWorkout.slim(raw));
    view.current();
    Test.assertEqual(view._reps, 5);
    return true;
}

(:test)
function activeSetSubmissionUsesRefreshedPhoneValues(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var api = new FakeApi();
    var controller = new Controller(api, new FakeRec(), new FakeUi());
    var app = Toybox.Application.getApp();
    var original = app.controller;
    app.controller = controller;
    try {
        controller.sync().poll();
        var raw = Fixtures.workoutRaw([]);
        raw["entries"][0]["warmupSets"][0]["weight"] = "45kg";
        raw["entries"][0]["warmupSets"][0]["reps"] = 8;
        api.respond(200, Fixtures.response(raw));
        view.logSet();
        Test.assertEqual(api.last()["body"]["completed"]["weight"], "45kg");
        Test.assertEqual(api.last()["body"]["completed"]["reps"], 8);
    } finally {
        app.controller = original;
    }
    return true;
}

(:test)
function activeSetButtonsStepWeightToMultiplesAndBack(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    ActiveSetSyncUtil.update("102.5lb", 5, null);
    view.current();
    view.toggleField();
    view.adjust(1);
    Test.assertEqual(view._weight, 105.0);
    view.adjust(1);
    Test.assertEqual(view._weight, 110.0);
    view.adjust(-1);
    view.adjust(-1);
    Test.assertEqual(view._weight, 102.5);
    view.adjust(-1);
    Test.assertEqual(view._weight, 100.0);
    return true;
}

(:test)
function activeSetReopenedEditorStillStopsAtTheStartingWeight(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    ActiveSetSyncUtil.update("102.5lb", 5, null);
    view.current();
    var editor = view.editField(:weight);
    editor.step(1);
    editor.next();
    Test.assertEqual(view._weight, 105.0);
    editor = view.editField(:weight);
    editor.step(-1);
    editor.next();
    Test.assertEqual(view._weight, 102.5);
    return true;
}

(:test)
function activeSetLoggedSetStopsAtItsLoggedWeight(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    view._pos = [0, 0];
    ActiveSetSyncUtil.update("102.5lb", 5, {"reps" => 5, "weight" => "101lb"});
    view.current();
    view.toggleField();
    view.adjust(1);
    Test.assertEqual(view._weight, 105.0);
    view.adjust(-1);
    Test.assertEqual(view._weight, 101.0);
    return true;
}

(:test)
function activeSetTypedWeightReplacesTheTarget(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    ActiveSetSyncUtil.update("102.5lb", 5, null);
    view.current();
    KeypadUtil.press(view.typeWeight(), ["1", "0", "5", ".", "5", :ok]);
    Test.assertEqual(view._weight, 105.5);
    // Typing selects the weight, and the starting weight stays a stop.
    Test.assert(view._field == :weight);
    view.adjust(-1);
    Test.assertEqual(view._weight, 105.0);
    view.adjust(-1);
    Test.assertEqual(view._weight, 102.5);
    return true;
}

(:test)
function activeSetTypedWeightIsLogged(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    var api = new FakeApi();
    var controller = new Controller(api, new FakeRec(), new FakeUi());
    var app = Toybox.Application.getApp();
    var original = app.controller;
    app.controller = controller;
    try {
        KeypadUtil.press(view.typeWeight(), ["4", "1", ".", "2", "5", :ok]);
        view.logSet();
        Test.assertEqual(api.last()["body"]["completed"]["weight"], "41.25kg");
    } finally {
        app.controller = original;
    }
    return true;
}

(:test)
function activeSetTypedWeightNeedsAWeight(logger as Test.Logger) as Boolean {
    var view = ActiveSetSyncUtil.seed();
    ActiveSetSyncUtil.update(null, 5, null);
    Test.assert(view.typeWeight() == null);
    return true;
}

(:test)
module OneSidedUtil {
    // Changes the reps on the set screen of a one-sided set (5 programmed), then goes through the
    // Input screen, changing the fields by steps. Returns the values sent to Liftosaur.
    function logged(repsChange, steps, rec) {
        Store.clearAll();
        var raw = Fixtures.workoutRaw([]);
        raw["entries"][0]["warmupSets"][0]["isUnilateral"] = true;
        Store.setWorkout(SlimWorkout.slim(raw));
        var view = new ActiveSetView();
        view.current();
        view.adjust(repsChange);
        var api = new FakeApi();
        var app = Toybox.Application.getApp();
        var original = app.controller;
        app.controller = new Controller(api, rec, new FakeUi());
        try {
            var input = view.logSet();
            for (var i = 0; i < steps.size(); i++) {
                if (steps[i] != 0) {
                    input.step(steps[i]);
                }
                input.next();
            }
            return api.last()["body"]["completed"];
        } finally {
            app.controller = original;
        }
    }
}

(:test)
function oneSidedSetTappedThroughSavesTheChangedRepsOnBothSides(logger as Test.Logger) as Boolean {
    var c = OneSidedUtil.logged(-1, [0, 0], new FakeRec());
    Test.assertEqual(c["reps"], 4);
    Test.assertEqual(c["repsLeft"], 4);
    return true;
}

(:test)
function oneSidedSetSendsEachSideAndLapsTheRightReps(logger as Test.Logger) as Boolean {
    var rec = new FakeRec();
    rec.active = true;
    // Left 4 + 1, right 4 - 1.
    var c = OneSidedUtil.logged(-1, [1, -1], rec);
    Test.assertEqual(c["repsLeft"], 5);
    Test.assertEqual(c["reps"], 3);
    Test.assertEqual(rec.lastReps, 3);
    return true;
}
