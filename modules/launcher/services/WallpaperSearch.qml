pragma Singleton

import QtQuick
import Caelestia.Config
import qs.services
import qs.utils

Searcher {
    id: searcher

    list: WallpaperExtras.list
    key: "relativePath"
    useFuzzy: GlobalConfig.launcher.useFuzzy.wallpapers
    extraOpts: useFuzzy ? ({}) : ({
            forward: false
        })
}
