import Quickshell
import QtQuick
import "../"

Text {
    property string symbol: ""
    property bool readout: false
    property bool heading: false
    property string fontRole: symbol ? "icon" : readout ? "readout" : heading ? "heading" : "body"
    readonly property string pixelGlyph: AppearanceStyle.pixelGlyph(symbol)
    text: pixelGlyph || symbol
    font.family: pixelGlyph ? AppearanceStyle.pixelIconFamily : AppearanceStyle.familyFor(fontRole)
    renderType: QsWindow.window?.shellTextRenderType ?? Design.shellTextRenderType
    font.hintingPreference: renderType === Text.NativeRendering ? Font.PreferVerticalHinting : Font.PreferDefaultHinting
}
