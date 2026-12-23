pragma Singleton

import QtQuick 2.6
import QtQuick.LocalStorage 2.0
import "Constants.js" as Constants
import "../GameEngine.js" as Engine

QtObject {
    id: saveManager

    property var    _db:                null    // database connection
    property var    _pending:           null    // staged save data awaiting save slot choice
    property var    _pendingLoad:       null    // fetched save data held until loading is finalized
    property bool   ready:              false

    function pendingLabel() {
        return _pending ? _pending.presetLabel : ""
    }

    function pendingSlot() {
        return _pending ? _pending.slot : -1
    }

    function pendingScreen() {
        return _pendingLoad ? _pendingLoad.screen : null
    }

    function clearPendingLoad() {
        _pendingLoad = null
    }

    function clearSaveData() {
        _pending = null
    }

    function getFlag(key) {
        if (!_db) initialize()
        var result
        _db.transaction(function(tx) {
            var rs = tx.executeSql("SELECT value FROM flags WHERE key = ?", key)
            if (rs.rows.length > 0)
                result = (rs.rows.item(0).value == 1)
        })
        return result
    }

    function setFlag(key, value) {
        _db.transaction(function(tx) {
            tx.executeSql("INSERT OR REPLACE INTO flags (key, value) VALUES (?, ?)", [key, value ? 1 : 0])
        })
    }

    function stagePendingSave(sceneId, cmdIndex, variables, screen, presetLabel) {
        // This is called by GameScreen, to save game state into a variable
        // while GameScreen is still visible, before a pageStack.push() is called
        var commandIndex    = cmdIndex
        var currentCommand  = Engine.commands[cmdIndex - 1].cmd

        if (currentCommand === "choice") commandIndex--
        _pending = {
            sceneId:        sceneId,        //What scene we are in
            cmdIndex:       commandIndex,   //What row we are on at this scene
            anchor:         Engine.anchorFromIndex(commandIndex), //What row we are on counted from the nearest label
            variables:      variables,      //JS object containing all variables and their values
            screen:         screen,         //JS object containing instructions for building up everything the player sees and hears (graphics, text, styles, sound)
            presetLabel:    presetLabel,    //User overwritable save game label
            slot:           -1
        }
    }

    function finalizePending(slot, label) {
        // This is called by Save.qml to add the last information to _pending
        _pending.slot           = slot
        _pending.presetLabel    = label
    }

    function commitSave(screenshotPath) {
        //saves the gamestate
        if (!_pending) return false
        if (_pending.slot < 0) return false
        if (!_pending.presetLabel || (_pending.presetLabel === "")) _pending.presetLabel = "untitled"
        if (!_db) initialize()

        _db.transaction(function(tx) {
            tx.executeSql(
                        "INSERT OR REPLACE INTO saves " +
                        "(slot, format, scene_id, cmd_index, anchor_label, anchor_offset,variables, screen, label, screenshot, saved_at) " +
                        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                        [_pending.slot, Constants.saveFormat, _pending.sceneId, _pending.cmdIndex, _pending.anchor.label, _pending.anchor.offset, JSON.stringify(_pending.variables), JSON.stringify(_pending.screen), _pending.presetLabel, screenshotPath, Math.floor(Date.now() / 1000) ])
        })
        clearSaveData()
        return true
    }

    function deleteSave(slot) {
        if (!_db) initialize()

        _db.transaction(function(tx) {
            tx.executeSql("DELETE FROM saves WHERE slot = ?", [slot])
        })

        //var filename    = StandardPaths.data + "/save_" + slot + ".jpg"
        //if (Qt.fileExists(filename)) Qt.removeFile(filename)

        // Yeah, it seems to be impossible to delete files
        // So we can create screenshots, but when we delete a save
        // the images are orphaned.
        // This sucks
        return
    }

    function renameSave(slot, newLabel) {  //AI generated function. Whatever. This looks good.
        if (!_db) initialize()
        if (!newLabel || newLabel === "") newLabel = "untitled"
        _db.transaction(function(tx) {
            tx.executeSql("UPDATE saves SET label = ? WHERE slot = ?", [newLabel, slot])
        })
    }

    function loadSavedGame(slot) {
        if (!_db) initialize()

        var result = null

        _db.transaction(function(tx) {
            var rawdata = tx.executeSql(
                        "SELECT scene_id, cmd_index, anchor_label, anchor_offset, variables, screen, label, screenshot, saved_at " +
                        "FROM saves WHERE slot = ?",
                        [slot])
            if (rawdata.rows.length === 0) return

            var row = rawdata.rows.item(0)

            result = {
                slot:           slot,
                sceneId:        row.scene_id,
                cmdIndex:       row.cmd_index,
                anchor:         { label: row.anchor_label, offset: row.anchor_offset },
                variables:      JSON.parse(row.variables),
                screen:         JSON.parse(row.screen),
                label:          row.label,
                screenshot:     row.screenshot,
                savedAt:        row.saved_at
            }
        })

        if (!result) return
        _pendingLoad = result
        return result
    }

    function listSavedGames() {
        if (!_db) initialize()

        var saves   = []
        var maxSlot = 0

        _db.transaction(function(tx) {
            var rawdata = tx.executeSql(
                "SELECT slot, label, screenshot, saved_at " +
                "FROM saves ORDER BY slot DESC")

            if (rawdata.rows.length > 0) maxSlot = rawdata.rows.item(0).slot

            for (var i = 0; i < rawdata.rows.length; i++) {
                var row = rawdata.rows.item(i)
                saves.push({
                    slot:       row.slot,
                    label:      row.label,
                    screenshot: row.screenshot,
                    savedAt:    row.saved_at
                })
            }
        })

        return { saves: saves, maxSlot: maxSlot }
    }

    function slotHasSave(slot) {
        if (!_db) initialize()

        var exists = false

        _db.transaction(function(tx) {
            var rs = tx.executeSql(
                "SELECT 1 FROM saves WHERE slot = ?",
                [slot])
            exists = rs.rows.length > 0
        })

        return exists
    }

    function loadMostRecentSave() {
        if (!_db) initialize()

        var result = null

        _db.transaction(function(tx) {
            var rawdata = tx.executeSql(
                "SELECT scene_id, cmd_index, anchor_label, anchor_offset, variables, screen, label, screenshot, saved_at, slot " +
                "FROM saves ORDER BY saved_at DESC LIMIT 1")

            if (rawdata.rows.length === 0) return

            var row = rawdata.rows.item(0)

            result = {
                slot:       row.slot,
                sceneId:    row.scene_id,
                cmdIndex:   row.cmd_index,
                anchor:     { label: row.anchor_label, offset: row.anchor_offset },
                variables:  JSON.parse(row.variables),
                screen:     JSON.parse(row.screen),
                label:      row.label,
                screenshot: row.screenshot,
                savedAt:    row.saved_at
            }
        })

        if (!result) return
        _pendingLoad = result
        return result
    }

    function finishLoading() {
        if (!_pendingLoad) return
        Engine.loadScene(_pendingLoad.sceneId)
        Engine.cmdIndex = Engine.indexFromAnchor(_pendingLoad.anchor, _pendingLoad.cmdIndex)

        // Default variables and values are loaded and will
        // be overwritten. This prevents errors when variables
        // have been added after game update.
        var saved = _pendingLoad.variables
        for (var name in saved) {
            if (saved.hasOwnProperty(name))
                Engine.variables[name] = saved[name]
        }
    }

    function initialize() {
        if (ready) return
        _db = LocalStorage.openDatabaseSync(
            Constants.dbName, Constants.dbVersion,
            Constants.dbDescription, Constants.dbSize)
        _db.transaction(function(tx) {
            tx.executeSql(
                "CREATE TABLE IF NOT EXISTS saves (" +
                "  slot             INTEGER PRIMARY KEY, " +
                "  format           INTEGER NOT NULL, " +
                "  scene_id         TEXT    NOT NULL, " +
                "  anchor_label     TEXT, " +
                "  anchor_offset    INTEGER NOT NULL, " +
                "  cmd_index        INTEGER NOT NULL, " +
                "  variables        TEXT    NOT NULL, " +
                "  screen           TEXT, " +
                "  label            TEXT, " +
                "  screenshot       TEXT, " +
                "  saved_at         INTEGER NOT NULL)")
            tx.executeSql("CREATE TABLE IF NOT EXISTS flags (key TEXT PRIMARY KEY, value TEXT)")
        })
        ready = true
    }
}
