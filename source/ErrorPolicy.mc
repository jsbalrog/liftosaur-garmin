import Toybox.Communications;
import Toybox.Lang;

(:background)
module ErrorPolicy {
    function errorField(data, key) {
        if (data instanceof Dictionary && data["error"] instanceof Dictionary) {
            return data["error"][key];
        }
        return null;
    }

    function message(data) {
        return errorField(data, "message");
    }

    // The workout in a 200 body, null when there is none, or :bad when the body is not the API's
    // (a proxy or captive-portal page can answer 200).
    function workout(data) {
        if (!(data instanceof Dictionary) || !(data["data"] instanceof Dictionary)) {
            return :bad;
        }
        var w = data["data"]["workout"];
        if (w == null) {
            return null;
        }
        return w instanceof Dictionary && w["entries"] instanceof Array ? w : :bad;
    }

    // What GET /history/<startTime> says about a workout that is gone: true when it was finished, false when
    // it was discarded, null when the reply doesn't tell. A finished workout's history id is its start time.
    function finished(status, data) {
        var action = decide(status, data);
        if (action.equals("tooLarge")) {
            return true;
        }
        if (action.equals("ok")) {
            return data instanceof Dictionary && data["data"] instanceof Dictionary && data["data"]["id"] != null ? true : null;
        }
        return status == 404 && "not_found".equals(errorField(data, "code")) ? false : null;
    }

    function decide(status, data) {
        if (status == 200) {
            return "ok";
        }
        if (status == Communications.NETWORK_RESPONSE_TOO_LARGE || status == Communications.NETWORK_RESPONSE_OUT_OF_MEMORY) {
            return "tooLarge";
        }
        if (status < 0) {
            return "retry";
        }
        if (status == 401) {
            return "badKey";
        }
        if (status == 403) {
            return "premium";
        }
        var code = errorField(data, "code");
        if (status == 404) {
            if (code == null) {
                // A 404 without a Liftosaur error body comes from a proxy or a bad address, not the API.
                return "retry";
            }
            return "no_active_workout".equals(code) ? "noWorkout" : "refetch";
        }
        if (status == 409) {
            return "workout_already_active".equals(code) ? "adoptCurrent" : "refetch";
        }
        if (status == 422) {
            return "haltProgram";
        }
        if (status >= 500) {
            return "retry";
        }
        return "haltBug";
    }
}
