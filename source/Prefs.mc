import Toybox.Application;
import Toybox.Lang;

// Settings that are on by default, set in Garmin Connect or from the workout menu.
module Prefs {
    function showClock() {
        return isOn("showClock");
    }

    function setShowClock(on) {
        set("showClock", on);
    }

    // Short buzzes before a rest ends.
    function restCountdown() {
        return isOn("restCountdown");
    }

    function setRestCountdown(on) {
        set("restCountdown", on);
    }

    function isOn(key) {
        try {
            return Application.Properties.getValue(key) != false;
        } catch (e) {
            return true;
        }
    }

    function set(key, on) {
        try {
            Application.Properties.setValue(key, on);
        } catch (e) {
        }
    }
}
