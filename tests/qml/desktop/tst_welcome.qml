import QtQuick
import QtTest
import "../../common"
import "../../services"

// Welcome: greeting → cards, step navigation, skip / finish mark it shown.
Item {
    id: top
    width: 2560
    height: 1440
    Rectangle { anchors.fill: parent; color: "#2a2b3d" }
    WelcomeOverlay { id: wel }

    TestCase {
        name: "Welcome"
        when: windowShown
        function test_flow() {
            ShellState.welcomeOpen = true;
            compare(ShellState.welcomeGreeting, true, "island greets first");
            tryCompare(wel, "cards", true, 4000);
            compare(ShellState.welcomeGreeting, false);
            wait(1500);
            if ("@SHOTS@" !== "") grabImage(top).save("@SHOTS@/welcome-0.png");
            for (let i = 1; i < wel.steps; i++) {
                wel.go(i);
                wait(700);
                if ("@SHOTS@" !== "") grabImage(top).save("@SHOTS@/welcome-" + i + ".png");
            }
            wel.go(99);
            compare(wel.step, wel.steps - 1);
            wel.finish(true);
            compare(Welcome.marked, 1);
            compare(ShellState.welcomeOpen, false);
            tryCompare(ShellState, "editToggles", 1);
        }
    }
}
