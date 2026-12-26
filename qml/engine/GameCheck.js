// WRITTEN BY CLAUDE OPUS 5.6

.pragma library
.import "GameEngine.js" as Engine

/*
  Checks the whole game before it starts, so an author can't miss a mistake that
  sits further on in the story. It starts at entry_scene and follows every jump
  and choice, so it checks every scene the player can reach.

  errors:   certainly wrong. The game does not start, ErrorPage.qml shows the list.
  warnings: possibly wrong. Only shown in the console.
*/

// Every command, and the keys it can have. "cmd" and "comment" are always allowed.
// Add new commands and keys here, or the check will warn about them.
var COMMAND_KEYS = {
    say:            ["speaker", "text", "text_key"],
    bg:             ["file", "transition"],     // transition is planned, it does nothing yet
    sprite:         ["id", "file", "position"],
    sprite_remove:  ["id", "transition"],       // transition is planned, it does nothing yet
    set:            ["var", "op", "value", "from"],
    label:          ["label"],
    jump:           ["scene", "label"],
    jump_if:        ["condition", "scene", "label"],
    choice:         ["options"],
    style:          ["category", "style"],
    audio_music:    ["action", "tracks", "loop", "volume", "fade_duration"],
    audio_sfx:      ["file", "volume"],
    audio_ambience: ["action", "id", "file", "volume", "fade_duration"],
    end:            []
}

var ACTIONS = {
    audio_music:    ["play", "set_volume", "stop", "pause", "resume"],
    audio_ambience: ["play", "set_volume", "stop", "stop_all"]
}

// "comment" is reserved for the author: at the top level of a file, and in every command
var SCENE_KEYS      = ["id", "commands", "comment"]
var OPTION_KEYS     = ["text", "text_key", "condition", "effects", "scene", "label"]
var FROM_KEYS       = ["var", "setting"]
var CONDITION_KEYS  = ["var", "setting", "op", "value"]

var SET_OPS         = ["set", "add", "sub", "mul"]
var CONDITION_OPS   = ["==", "!=", "<", "<=", ">", ">="]

var GAME_KEYS = ["comment", "format", "title", "tagline", "credits", "entry_scene", "save_label_variable", "default_styles",
                 "audio_channels", "languages", "toggles", "dropdowns", "sliders", "text_fields", "variables"]

// The parts of game.json where the author picks the names, and the keys that can be used for each name
var GAME_SECTION_KEYS = {
    audio_channels: ["label", "default", "hidden"],
    languages:      ["label", "options", "default"],
    toggles:        ["label", "default"],
    dropdowns:      ["label", "options", "default"],
    sliders:        ["label", "min", "max", "step_size", "default"],
    text_fields:    ["label", "default"],
    variables:      ["type", "default"]
}

var errors      = []
var warnings    = []
var names       = {}    // every variable and setting in game.json: names["panic"] = "variable"
var scenes      = {}    // every scene that is found: scenes["scene_0001"] = { commands: [], labels: {} }

function checkGame() {
    errors      = []
    warnings    = []
    names       = {}
    scenes      = {}

    collectNames()
    checkGameKeys()
    checkTitlePage()
    loadScenes()
    for (var id in scenes) {
        checkCommands(id)
        checkSceneEnd(id)
        checkEndlessLoops(id)
    }
    return { errors: errors, warnings: warnings }
}

//////////////////////////////
// --- Collecting everything

function collectNames() {
    var manifest = Engine.manifest
    addNames(manifest.variables,    "variable")
    addNames(manifest.toggles,      "toggle")
    addNames(manifest.dropdowns,    "dropdown")
    addNames(manifest.sliders,      "slider")
    addNames(manifest.text_fields,  "text field")

    // The engine creates this variable itself if it is not in game.json
    var saveName = manifest.save_label_variable
    if (saveName && !names.hasOwnProperty(saveName)) names[saveName] = "variable"
}

function addNames(section, kind) {
    for (var name in (section || {})) {
        if (names.hasOwnProperty(name))
            errors.push("game.json: \"" + name + "\" is used for a " + names[name] + " and for a " + kind)
        else
            names[name] = kind
    }
}

function loadScenes() {
    if (!Engine.manifest.entry_scene) {
        errors.push("game.json: \"entry_scene\" is missing")
        return
    }

    var tried   = {}
    var queue   = [{ id: Engine.manifest.entry_scene, from: "game.json: " }]
    for (var i = 0; i < queue.length; i++) {        // the queue grows while we find new scenes
        var id = queue[i].id
        if (tried.hasOwnProperty(id)) continue
        tried[id] = true

        var data = null
        try {
            data = Engine.loadJson(Engine.gamePath + "/script/" + id + ".json")
        } catch(e) {
            errors.push(queue[i].from + "scene \"" + id + "\" is missing, or is not valid JSON")
            continue
        }
        if (!data || !Array.isArray(data.commands)) {
            errors.push(id + ": has no \"commands\" list")
            continue
        }
        if (data.id !== undefined && data.id !== id)
            warnings.push(id + ": the \"id\" in this file is \"" + data.id + "\"")

        checkKeys(data, SCENE_KEYS, id + ": ")
        scenes[id] = { commands: data.commands, labels: collectLabels(id, data.commands) }
        data.commands.forEach(function(command, index) {
            jumpTargets(command).forEach(function(target) {
                if (target.scene) queue.push({ id: target.scene, from: place(id, index) })
            })
        })
    }
}

function collectLabels(id, commands) {
    var labels = {}
    commands.forEach(function(command, index) {
        if (command.cmd !== "label") return
        if (labels.hasOwnProperty(command.label))
            errors.push(place(id, index) + "there already is a label \"" + command.label + "\"")
        labels[command.label] = index
    })
    return labels
}

//////////////////////////////
// --- Checking

// A key that the engine doesn't know is ignored, so without a warning a typo would go unnoticed
function checkKeys(object, known, where) {
    if (!object || typeof object !== "object") return
    for (var key in object) {
        if (known.indexOf(key) === -1)
            warnings.push(where + "unknown key \"" + key + "\", it will be ignored")
    }
}

function checkGameKeys() {
    var manifest = Engine.manifest
    checkKeys(manifest, GAME_KEYS, "game.json: ")
    for (var section in GAME_SECTION_KEYS) {
        for (var name in (manifest[section] || {}))
            checkKeys(manifest[section][name], GAME_SECTION_KEYS[section], "game.json, " + section + ", \"" + name + "\": ")
    }
}

// The title page can't show the credits if one of these is wrong. Credits are often required
// by the license of the music and the images, so a game may never start without showing them.
function checkTitlePage() {
    var manifest = Engine.manifest
    var texts    = ["title", "tagline"]
    texts.forEach(function(key) {
        if (typeof manifest[key] !== "string") errors.push("game.json: \"" + key + "\" is missing, or is not a text")
    })

    if (manifest.credits === undefined) return      // a game without credits is allowed
    var correct = Array.isArray(manifest.credits) && manifest.credits.every(function(block) {
        return Array.isArray(block) && block.every(function(line) { return typeof line === "string" })
    })
    if (!correct) errors.push("game.json: \"credits\" should be a list of blocks, and every block a list of texts")
}

function checkCommands(id) {
    scenes[id].commands.forEach(function(command, index) {
        var where = place(id, index)

        if (!COMMAND_KEYS.hasOwnProperty(command.cmd)) {
            warnings.push(where + "unknown command, it will be skipped")
            return
        }
        checkKeys(command, COMMAND_KEYS[command.cmd].concat("cmd", "comment"), where)

        jumpTargets(command).forEach(function(target) { checkLabel(id, target, where) })

        switch (command.cmd) {
        case "bg":
            if (typeof command.file !== "string") errors.push(where + "\"file\" is missing, or is not a text")
            break
        case "set":
            checkSet(command, where)
            break
        case "jump_if":
            checkCondition(command.condition, where)
            break
        case "choice":
            if (!Array.isArray(command.options) || command.options.length === 0) {
                errors.push(where + "has no \"options\"")
                break
            }
            command.options.forEach(function(option) {
                checkKeys(option, OPTION_KEYS, where)
                checkText(option.text, where)
                checkCondition(option.condition, where);
                (option.effects || []).forEach(function(effect) {
                    checkKeys(effect, COMMAND_KEYS.set, where)
                    checkSet(effect, where)
                })
            })
            break
        case "say":
            checkText(command.speaker, where)
            checkText(command.text, where)
            break
        case "sprite":
            if (command.position !== undefined && !isPosition(command.position))
                errors.push(where + "unknown position \"" + command.position + "\"")
            break
        case "audio_music":
        case "audio_ambience":
            if (command.action === undefined)
                errors.push(where + "has no \"action\"")
            else if (ACTIONS[command.cmd].indexOf(command.action) === -1)
                errors.push(where + "unknown action \"" + command.action + "\"")
            break
        }
    })
}

function checkLabel(id, target, where) {
    if (!target.label) return
    var sceneId = target.scene || id
    if (!scenes.hasOwnProperty(sceneId)) return     // the scene did not load, that is already in the list
    if (!scenes[sceneId].labels.hasOwnProperty(target.label))
        errors.push(where + "there is no label \"" + target.label + "\" in " + sceneId)
}

function checkSet(set, where) {
    if (!isVariable(set["var"])) errors.push(where + "unknown variable \"" + set["var"] + "\"")
    checkOp(set.op, SET_OPS, where)
    checkKeys(set.from, FROM_KEYS, where)
    checkSource(set.from, where)
}

function checkCondition(condition, where) {
    if (!condition) return
    checkOp(condition.op, CONDITION_OPS, where)
    checkKeys(condition, CONDITION_KEYS, where)
    checkSource(condition, where)
}

function checkOp(op, known, where) {
    if (op !== undefined && known.indexOf(op) === -1) errors.push(where + "unknown op \"" + op + "\"")
}

// A condition, or the "from" of a set: both point at a variable or at a setting
function checkSource(source, where) {
    if (!source) return
    if (source["var"] !== undefined) {
        if (!isVariable(source["var"])) errors.push(where + "unknown variable \"" + source["var"] + "\"")
    } else if (source.setting !== undefined) {
        if (!isSetting(source.setting)) errors.push(where + "unknown setting \"" + source.setting + "\"")
    } else {
        errors.push(where + "needs a \"var\" or a \"setting\": " + JSON.stringify(source))
    }
}

function checkText(text, where) {
    if (text === undefined || text === null) return     // no speaker, or a text_key instead of a text
    if (typeof text !== "string") {
        errors.push(where + "should be a text between quotes: " + JSON.stringify(text))
        return
    }
    var found = text.match(/%([A-Za-z_][A-Za-z0-9_]*)%/g) || []     // same pattern as interpolate() in GameEngine.js
    found.forEach(function(match) {
        if (!names.hasOwnProperty(match.slice(1, -1))) warnings.push(where + "unknown name in text: " + match)
    })
}

function checkSceneEnd(id) {
    var commands = scenes[id].commands
    if (commands.length === 0) {
        errors.push(id + ": has no commands")
        return
    }
    var last = commands[commands.length - 1]
    if (last.cmd === "end") return

    var targets = jumpTargets(last)
    var alwaysJumps = (last.cmd === "jump" || last.cmd === "choice") && targets.length > 0
                      && targets.every(function(target) { return !!(target.label || target.scene) })
    if (!alwaysJumps) errors.push(id + ": should finish with a \"jump\" or an \"end\"")
}

// The game crashes on a loop in which it never has to wait for the player. We follow the story
// from the start of the scene and from every label, for as long as there is only one way it can go.
// If we come back where we started, there is no way out.
function checkEndlessLoops(id) {
    var starts = [0]
    for (var label in scenes[id].labels) {
        if (scenes[id].labels[label] !== 0) starts.push(scenes[id].labels[label])
    }

    starts.forEach(function(index) {
        var visited = {}
        var step    = nextStep({ scene: id, index: index })
        while (step !== null) {
            if (step.scene === id && step.index === index) {
                errors.push(place(id, index) + "endless loop starts here, without a \"say\" or a \"choice\"")
                return
            }
            var key = step.scene + ":" + step.index
            if (visited.hasOwnProperty(key)) return     // a loop, but it does not start here
            visited[key] = true
            step = nextStep(step)
        }
    })
}

// The one place the story goes to from here, or null if it waits, stops, or depends on a condition
function nextStep(step) {
    var command = scenes[step.scene].commands[step.index]
    if (!command) return null
    if (["say", "choice", "end"].indexOf(command.cmd) !== -1) return null
    if (command.cmd === "jump_if" && command.condition) return null

    if ((command.cmd === "jump" || command.cmd === "jump_if") && (command.scene || command.label)) {
        var sceneId = command.scene || step.scene
        if (!scenes.hasOwnProperty(sceneId)) return null
        if (!command.label) return { scene: sceneId, index: 0 }
        if (!scenes[sceneId].labels.hasOwnProperty(command.label)) return null
        return { scene: sceneId, index: scenes[sceneId].labels[command.label] }
    }
    return { scene: step.scene, index: step.index + 1 }
}

//////////////////////////////
// --- Helpers

function place(id, index) {
    var command = scenes.hasOwnProperty(id) ? scenes[id].commands[index].cmd : "label"
    return id + ", command " + (index + 1) + " (" + command + "): "
}

// Every object in a command that can hold a "label" and a "scene" to go to
function jumpTargets(command) {
    if (command.cmd === "jump" || command.cmd === "jump_if") return [command]
    if (command.cmd === "choice" && Array.isArray(command.options)) return command.options
    return []
}

function isVariable(name) {
    return names.hasOwnProperty(name) && names[name] === "variable"
}

function isSetting(name) {
    return names.hasOwnProperty(name) && names[name] !== "variable"
}

function isPosition(position) {
    if (["left", "center", "right"].indexOf(position) !== -1) return true
    return /^\s*-?\d+(\.\d+)?%\s*,\s*-?\d+(\.\d+)?%?\s*$/.test(position)     // "60%,100" or "60%,100%"
}
