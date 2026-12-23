import QtQuick 2.6
import Sailfish.Silica 1.0
import "../pages"
import "../components" as Components
import "../GameEngine.js" as Engine
import "../GameCheck.js" as GameCheck

ApplicationWindow {
    initialPage:            Component { GameScreen { } }            // Put the GameScreen as the root of the PageStack
    cover:                  Qt.resolvedUrl("../cover/CoverPage.qml")   // GameScreen will not be our first page, but having
    allowedOrientations:    defaultAllowedOrientations              // our first page at the root of the pageStack simplifies
                                                                    // our PageStack design enourmously

    function findErrors() {
        try {
            Engine.loadManifest(Qt.resolvedUrl("../../game"))
        } catch(e) {
            console.warn("GameCheck error: " + e.message)
            return [e.message]                                          // Nothing else can be checked without game.json
        }

        var startTime   = Date.now()
        var result      = GameCheck.checkGame()
        console.log("GameCheck: " + result.errors.length + " errors, " + result.warnings.length + " warnings, took " + (Date.now() - startTime) + " ms")
        result.errors.forEach(function(text)    { console.warn("GameCheck error: " + text) })
        result.warnings.forEach(function(text)  { console.warn("GameCheck warning: " + text) })
        return result.errors
    }

    Component.onCompleted: {
        var errors = findErrors()   // Load the game manifest, and check the entire game for errors
        if (errors.length > 0) {                                        // Don't start a game with mistakes in it
            pageStack.push(Qt.resolvedUrl("../pages/ErrorPage.qml"), { errors: errors }, PageStackAction.Immediate)
            return
        }

        Engine.setEngineDefaultsPath(Qt.resolvedUrl("../engine_defaults")) // Setting path for engine defaults
        Components.Settings.initialize()                                // We initialize settings
        Engine.setSettingsProvider(Components.Settings.get)             // Passing the Settings.get function into a Engine variable. This stuff is complicated!!! Something to do with scope, and the inability to import Settings into the engine, while we need settings from Settings in the engine.
        Components.SaveManager.initialize()

        var game = pageStack.currentPage    // GameScreen is already pushed to root
        var preloaded = Components.SaveManager.loadMostRecentSave()

        try {
            if (preloaded) {
                game.resumeLoaded()
            } else {
                game.beginNew()
            }
        } catch(e) {
            console.warn("Could not start the game: " + e)
            game.playable = false
        }

        if (pageStack.currentPage === game) // if loaded game immediately ends, a double TitlePage is pushed. This prevents this.
            pageStack.push(Qt.resolvedUrl("../pages/TitlePage.qml"), {gameScreen: game, hasPreloadedSave: !!preloaded}, PageStackAction.Immediate)
    }
}
