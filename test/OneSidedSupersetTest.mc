import Toybox.Lang;
import Toybox.Test;

// One-sided exercises in a superset, logged through the screens: a (with RPE) and b alternate, then c.
(:test)
function oneSidedSupersetAlternatesAndKeepsEachSide(logger as Test.Logger) as Boolean {
    var raw = NextSetUtil.raw([["a", 0, 2, "S"], ["b", 0, 2, "S"], ["c", 0, 1, null]]);
    for (var i = 0; i < 2; i++) {
        for (var j = 0; j < 2; j++) {
            raw["entries"][i]["sets"][j]["isUnilateral"] = true;
            raw["entries"][i]["sets"][j]["logRpe"] = i == 0;
        }
    }
    Store.clearAll();
    var api = new FakeApi();
    var app = Toybox.Application.getApp();
    var original = app.controller;
    app.controller = new Controller(api, new FakeRec(), new FakeUi());
    try {
        app.controller.boot();
        api.respond(200, Fixtures.response(raw));
        var view = new ActiveSetView();
        var order = "";
        for (var n = 0; n < 4; n++) {
            var c = view.current();
            order += c[1]["setId"] + " ";
            view.adjust(-n);
            var input = view.logSet();
            Test.assertEqual(input.fields.size(), c[0]["entryId"].equals("a") ? 3 : 2);
            Test.assertEqual(input.fields[0]["value"], 10 - n);
            input.step(1);
            input.next();
            Test.assertEqual(input.fields[1]["value"], 10 - n);
            input.next();
            if (input.fields.size() == 3) {
                input.next();
            }
        }
        Test.assertEqual(order, "a0 b0 a1 b1 ");
        Test.assertEqual(NextSetUtil.shown(), "c0");
        var w = Store.workout();
        for (var n = 0; n < 4; n++) {
            var done = w["entries"][n % 2]["sets"][n / 2]["completed"];
            Test.assertEqual(done["repsLeft"], 11 - n);
            Test.assertEqual(done["reps"], 10 - n);
        }
        // The next exercise is not one-sided: it logs at once.
        Test.assert(view.logSet() == null);
        Test.assertEqual(NextSetUtil.shown(), "done");
    } finally {
        app.controller = original;
    }
    return true;
}
