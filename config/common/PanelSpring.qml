import QtQuick

// Critically damped spring for panels, tiles and indicators (no overshoot).
// Values and how they map to Apple's response / damping ratio: see Theme.qml → Motion.
// Use inside a Behavior so it starts from the current value and velocity:
//     Behavior on x { enabled: !Theme.reduceMotion; PanelSpring {} }
// Lower `epsilon` for small ranges (scale, opacity): e.g. PanelSpring { epsilon: 0.002 }.
SpringAnimation {
    spring: Theme.springStiffness
    damping: Theme.springDampingPanel
    mass: 1.0
    epsilon: 0.25
}
