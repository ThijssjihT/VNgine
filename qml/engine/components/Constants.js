.pragma library

var gameFormat      = 1
var saveFormat      = 1

var appVersion      = "0.5"
var appRelease      = "0-prealpha"

var dbName          = Qt.application.name
var dbVersion       = "1.0"
var dbDescription   = "VNgine data"
var dbSize          = 1000000

var thumbScreenFraction = 0.4   // as a fraction of screen width

var textSettings = {
    textSpeed:          "fast",
    autoAdvance:        false,
    autoAdvanceDelay:   3.0
}

var autoAdvanceDelayRange = { min: 1.0, max: 10.0, step: 0.5 }

var typewriterIntervals = { slow: 40, fast: 15, instant: 0} // ms per character, keyed by the textSpeed setting

var audioChannels = [
    { key: "music",      label: "Music",         defaultVolume: 80,  hidden: false },
    { key: "voice",      label: "Voice",         defaultVolume: 100, hidden: true  },  // until voice is built
    { key: "sfx",        label: "Sound effects", defaultVolume: 80,  hidden: false },
    { key: "ambience",   label: "Ambience",      defaultVolume: 80,  hidden: false },
    { key: "text_sfx",   label: "Text sounds",   defaultVolume: 40,  hidden: true  }
]

var defaultAudioFadeDurations = {
    musicCrossfade:     800,
    defaultFade:        800,
    volumeSlider:       100,
    storyEnds:          500,
    sessionReset:       200
}

var audioVolumeRange = 100  //DO NOT CHANGE. Range 0-audioVolumeRange. Changing this will not change existing settings. New volumes will take the old absolute values and references them to the new range.

//AI generated list:
// How languages are shown in Settings. Codes that are not listed are shown as the code itself.
var languageNames = {
    cs: "Čeština",
    da: "Dansk",
    de: "Deutsch",
    en: "English",
    es: "Español",
    et: "Eesti",
    fi: "Suomi",
    fr: "Français",
    hu: "Magyar",
    it: "Italiano",
    ja: "日本語",
    ko: "한국어",
    nb: "Norsk bokmål",
    nl: "Nederlands",
    pl: "Polski",
    pt: "Português",
    ru: "Русский",
    sv: "Svenska",
    tr: "Türkçe",
    uk: "Українська",
    zh: "中文"
}
