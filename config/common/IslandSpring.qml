import QtQuick

// Slightly under-damped spring (≈ ζ 0.8, ~2 % overshoot) – only for the Dynamic Island
// morph: the island is the physical object and may bounce a little. See Theme.qml → Motion.
SpringAnimation {
    spring: Theme.springStiffness
    damping: Theme.springDampingIsland
    mass: 1.0
    epsilon: 0.25
}
