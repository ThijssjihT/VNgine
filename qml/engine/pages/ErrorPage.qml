// WRITTEN BY CLAUDE OPUS 5.6

import QtQuick 2.6
import Sailfish.Silica 1.0

// Shown instead of the title page when GameCheck.js finds a mistake in the game.
// Do not use Engine.manifest here: game.json itself can be the file with the mistake.
Page {
    property var errors: []

    backNavigation: false       // there is no game to go back to

    SilicaFlickable {
        anchors.fill:   parent
        contentHeight:  column.height + Theme.paddingLarge

        VerticalScrollDecorator {}

        Column {
            id:         column
            width:      parent.width
            spacing:    Theme.paddingLarge

            PageHeader { title: qsTr("This game can't start") }

            Label {
                x:              Theme.horizontalPageMargin
                width:          parent.width - 2 * x
                text:           qsTr("There are mistakes in the files of this game. If you are a player, please send this list to the maker of the game.")
                color:          Theme.highlightColor
                wrapMode:       Text.Wrap
            }

            Repeater {
                model: errors

                Label {
                    x:              Theme.horizontalPageMargin
                    width:          column.width - 2 * x
                    text:           modelData
                    textFormat:     Text.PlainText
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode:       Text.Wrap
                }
            }
        }
    }
}
