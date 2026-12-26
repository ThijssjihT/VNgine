pragma Singleton
import QtQuick 2.6
import QtQuick.LocalStorage 2.0
import "../GameEngine.js" as Engine
import "Constants.js" as Constants

QtObject {
    id: settings

    property var _db: null          //for database connection
    property var _settings: ({})    //stores the settings
    property var _keyIndex: ({})    //mapping plain key to internal storage key
    property bool ready: false

    signal settingChanged(string key, var value)

    function initialize() {
        _db = LocalStorage.openDatabaseSync(
                    Constants.dbName, Constants.dbVersion,
                    Constants.dbDescription, Constants.dbSize)
        _db.transaction(function(tx) {tx.executeSql("CREATE TABLE IF NOT EXISTS settings (key TEXT PRIMARY KEY, value TEXT)")})
        _applyManifest(Engine.manifest)
        _loadFromDatabase()
    }

    function get(key, fromScript) {
        if (_settings.hasOwnProperty(key) && !fromScript)
            return _settings[key]
        if (_keyIndex.hasOwnProperty(key))
            return _settings[_keyIndex[key]]
        console.warn("Unknown setting: " + key)
        return undefined
    }

    function set(key, value) {
        if (_settings[key] === value) return
        _settings[key] = value
        _db.transaction(function(tx) { tx.executeSql("INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)", [key, JSON.stringify(value)])})
        settingChanged(key, value)
    }

    function _applyManifest(manifest) {
        //engine defaults
        for (var key in Constants.textSettings)
            _settings[key] = Constants.textSettings[key]

        //load audio channels from manifest
        var overrideChannels = manifest.audio_channels || {}
        var visible = 0
        Constants.audioChannels.forEach(function(ch) {      //for every default channel
            var override = overrideChannels[ch.key] || {}   //check if there are overrides
            _settings["audio_" + ch.key + "_label"] = (override.label !== undefined) ? override.label : ch.label
            var volume = (override["default"] !== undefined) ? override["default"] : ch.defaultVolume
            if (typeof volume !== "number" || isNaN(volume)) {
                console.warn("game.json: audio channel \"" + ch.key + "\" default is not a number, using " + ch.defaultVolume)
                volume = ch.defaultVolume
            }
            if (volume > Constants.audioVolumeRange || volume < 0) {
                console.warn("game.json: audio channel \"" + ch.key + "\" default " + volume + " is outside 0.." + Constants.audioVolumeRange + ", capped")
                volume = Math.max(0, Math.min(Constants.audioVolumeRange, volume))
            }
            if (volume !== Math.floor(volume))
                console.warn("game.json: audio channel \"" + ch.key + "\" default " + volume + " is not a whole number. This will run, but might be very quiet. Use an integer between 0 and " + Constants.audioVolumeRange + " instead.")
            _settings["audio_" + ch.key + "_value"] = volume
            var hidden = (override.hidden !== undefined) ? override.hidden : ch.hidden
            if (!hidden) _settings["audio_channel_" + (visible++) + "_key"] = ch.key
        } )
        Object.keys(overrideChannels).forEach(function(key) {
            var known = Constants.audioChannels.some(function(ch) { return ch.key === key })
            if (!known) console.warn("game.json: unknown audio channel \"" + key + "\" ignored")
        })
        _settings["numChannels"] = visible

        //load language from manifest
        _settings["numLanguageSelectors"] = 0
        if (manifest.languages) {
            var languages = Object.keys(manifest.languages)
            _settings["numLanguageSelectors"] = languages.length
            languages.forEach(function(languageSelector, index) {
                _settings["language_selector_" + index + "_key"]        = languageSelector
                _settings["language_" + languageSelector + "_label"]    = manifest.languages[languageSelector].label
                _settings["language_" + languageSelector + "_options"]  = manifest.languages[languageSelector].options
                _settings["language_" + languageSelector + "_value"]    = manifest.languages[languageSelector].default
            })
        }

        //load optional and variable dropdown menus
        _settings["numDropdowns"] = 0
        if (manifest.dropdowns) {
            var dropdowns = Object.keys(manifest.dropdowns)
            _settings["numDropdowns"] = dropdowns.length
            dropdowns.forEach(function(dropDown, index) {
                _settings["dropdown_key_" + index + "_key"]     = dropDown
                _settings["dropdown_" + dropDown + "_label"]    = manifest.dropdowns[dropDown].label
                _settings["dropdown_" + dropDown + "_options"]  = manifest.dropdowns[dropDown].options
                _settings["dropdown_" + dropDown + "_value"]    = manifest.dropdowns[dropDown].default
                _keyIndex[dropDown] = "dropdown_" + dropDown + "_value"
            })
        }

        //load optional and variable toggles
        _settings["numToggles"] = 0
        if (manifest.toggles) {
            var toggles = Object.keys(manifest.toggles)
            _settings["numToggles"] = toggles.length
            toggles.forEach(function(toggle, index) {
                _settings["toggle_key_" + index + "_key"]   = toggle
                _settings["toggle_" + toggle + "_label"]    = manifest.toggles[toggle].label
                _settings["toggle_" + toggle + "_value"]    = manifest.toggles[toggle].default
                _keyIndex[toggle] = "toggle_" + toggle + "_value"
            })
        }

        // load optional and variable sliders
        _settings["numSliders"] = 0
        if (manifest.sliders) {
            var sliders = Object.keys(manifest.sliders)
            _settings["numSliders"] = sliders.length
            sliders.forEach(function(slider, index) {
                _settings["slider_key_" + index + "_key"]   = slider
                _settings["slider_" + slider + "_label"]    = manifest.sliders[slider].label
                _settings["slider_" + slider + "_min"]      = manifest.sliders[slider].min
                _settings["slider_" + slider + "_max"]      = manifest.sliders[slider].max
                _settings["slider_" + slider + "_stepSize"] = manifest.sliders[slider].step_size
                _settings["slider_" + slider + "_value"]    = manifest.sliders[slider].default
                _keyIndex[slider] = "slider_" + slider + "_value"
            })
        }

        // load optional and variable text fields
        _settings["numTextFields"] = 0
        if (manifest.text_fields) {
            var textFields = Object.keys(manifest.text_fields)
            _settings["numTextFields"] = textFields.length
            textFields.forEach(function(textField, index) {
                _settings["textField_key_" + index + "_key"]    = textField
                _settings["textField_" + textField + "_label"]  = manifest.text_fields[textField].label
                _settings["textField_" + textField + "_value"]  = manifest.text_fields[textField].default
                _keyIndex[textField] = "textField_" + textField + "_value"
            })
        }
    }

    function _loadFromDatabase() {
        _db.transaction(function(tx) {
            var result = tx.executeSql("SELECT key, value FROM settings")
            for (var i = 0; i < result.rows.length; i++) {
                var row = result.rows.item(i)
                if (_settings.hasOwnProperty(row.key)) {
                    _settings[row.key] = JSON.parse(row.value)
                }
            }
        })
    }

    function revertAll() {
        _db.transaction(function(tx) {
            tx.executeSql("DELETE FROM settings")
        })

        _settings = ({})
        _keyIndex = ({})
        _applyManifest(Engine.manifest)

        var keys = Object.keys(_settings)
        for (var i = 0; i < keys.length; i++) {
            settingChanged(keys[i], _settings[keys[i]])
        }
    }
}
