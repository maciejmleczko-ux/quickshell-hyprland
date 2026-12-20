import QtQuick
import "../../common"

// Small smooth area chart of `values` (oldest first). `maxValue` 0 = auto (max of values).
Canvas {
    id: root

    property var values: []
    property real maxValue: 0
    property color color: Theme.accent
    property real lineWidth: Theme.px(1.5)
    property real fillAlpha: 0.22

    onValuesChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const v = Array.from(root.values || []);
        if (v.length < 2 || width <= 0 || height <= 0) return;
        const max = root.maxValue > 0 ? root.maxValue : Math.max(1e-9, ...v);
        const lw = root.lineWidth;
        const h = height - lw;
        const pts = v.map((y, i) => [i / (v.length - 1) * width, lw / 2 + h - Math.min(1, Math.max(0, y / max)) * h]);

        const trace = () => {
            ctx.moveTo(pts[0][0], pts[0][1]);
            for (let i = 1; i < pts.length; i++) {
                const p0 = pts[i - 1], p1 = pts[i];
                const mx = (p0[0] + p1[0]) / 2;
                ctx.bezierCurveTo(mx, p0[1], mx, p1[1], p1[0], p1[1]);
            }
        };

        const c = root.color;
        const grad = ctx.createLinearGradient(0, 0, 0, height);
        grad.addColorStop(0, Qt.rgba(c.r, c.g, c.b, root.fillAlpha));
        grad.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));
        ctx.beginPath();
        trace();
        ctx.lineTo(width, height);
        ctx.lineTo(0, height);
        ctx.closePath();
        ctx.fillStyle = grad;
        ctx.fill();

        ctx.beginPath();
        trace();
        ctx.lineWidth = lw;
        ctx.lineJoin = "round";
        ctx.lineCap = "round";
        ctx.strokeStyle = c;
        ctx.stroke();
    }
}
