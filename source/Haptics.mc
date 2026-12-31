import Toybox.Attention;
import Toybox.Lang;

module Haptics {
    // The rest (by its start time) that already buzzed; shared, because each set slides in as a new screen.
    var restBuzzedAt = null;
    // The last second that ticked in the countdown to the end of a rest.
    var restTickedAt = null;

    function buzz(ms) {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(100, ms)]);
        }
    }
}
