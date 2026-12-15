import QtQuick

ListView {
    function revealSelection() {
        if (currentIndex < 0 || currentIndex >= count)
            return;
        cancelFlick();
        forceLayout();
        positionViewAtIndex(currentIndex, ListView.Contain);
    }

    // Keyboard selection and viewport resizing can arrive in the same frame.
    onCurrentIndexChanged: Qt.callLater(revealSelection)
    onCountChanged: Qt.callLater(revealSelection)
    onHeightChanged: Qt.callLater(revealSelection)
}
