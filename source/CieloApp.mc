import Toybox.Application;
import Toybox.WatchUi;

class CieloApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        return [ new CieloView() ];
    }
}
