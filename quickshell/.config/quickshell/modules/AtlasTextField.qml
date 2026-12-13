import QtQuick.Controls

TextField {
    id: field

    readonly property string fontRole: "body"
    font.family: AppearanceStyle.bodyFamily
    palette: AtlasPalette {}
    placeholderTextColor: Colours.onSurfaceVariant

    ContextMenu.onRequested: {
        const menu = field.ContextMenu.menu;
        if (menu)
            menu.font.family = Qt.binding(() => AppearanceStyle.bodyFamily);
    }
}
