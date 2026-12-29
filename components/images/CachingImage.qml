import QtQuick
import Quickshell

// Fork: upstream replaced this with Visual (which also handles caching). Kept as a
// plain Image for MiDNight modules that rely on the Image API (status, mask effects).
Image {
    id: root

    property string path

    asynchronous: true
    fillMode: Image.PreserveAspectCrop
    source: path ? (/^[a-z]+:/.test(path) ? path : `file://${path.split("/").map(encodeURIComponent).join("/")}`) : ""
    sourceSize: {
        const dpr = (QsWindow.window as QsWindow)?.devicePixelRatio ?? 1;
        return Qt.size(width * dpr, height * dpr);
    }
}
