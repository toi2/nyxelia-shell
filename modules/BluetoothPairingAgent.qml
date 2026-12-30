import Quickshell
import qs.services

// Loads the pairing service at startup, so devices can ask to pair at any time
Scope {
    readonly property int request: BtPairing.request
}
