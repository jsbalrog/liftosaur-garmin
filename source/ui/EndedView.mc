import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The workout was finished, discarded or replaced on the phone. outcome: see Look.endedText.
class EndedView extends WatchUi.View {
    var _outcome;

    function initialize(outcome) {
        View.initialize();
        _outcome = outcome;
    }

    function onUpdate(dc) {
        Theme.clear(dc);
        var rows = [
            [:icon],
            [:big, "Workout ended", Theme.GREEN],
            [:small, "Ended on your phone", Theme.GREY],
            [:small, Look.endedText(_outcome), Theme.TEXT]
        ];
        if (!_outcome.equals("checking")) {
            rows.add([:pill, "EXIT", Theme.PURPLE]);
        }
        Theme.drawRows(dc, rows);
    }
}

class EndedDelegate extends WatchUi.BehaviorDelegate {
    var _outcome;

    function initialize(outcome) {
        BehaviorDelegate.initialize();
        _outcome = outcome;
    }

    // Back still leaves during the check, which saves the activity (LiftosaurApp.onStop).
    function onSelect() {
        if (_outcome.equals("checking")) {
            return true;
        }
        System.exit();
    }

    function onBack() {
        System.exit();
    }

    // Menu: stay in the app and see what is next.
    function onMenu() {
        getController().boot();
        return true;
    }
}
