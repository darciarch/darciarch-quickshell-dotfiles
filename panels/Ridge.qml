import QtQuick
import qs.common
import qs.services

// Load history as a mountain range: memory is the far violet range, CPU the near
// coral one. Each step down to the right is the lit face of a peak.
Canvas {
    id: root

    readonly property var cpu: SysInfo.cpuHistory
    readonly property var memory: SysInfo.memoryHistory

    onCpuChanged: requestPaint()
    onWidthChanged: requestPaint()
    Connections { target: Theme; function onCoralChanged(): void { root.requestPaint(); } }
    Component.onCompleted: requestPaint()

    function range(ctx: var, history: var, top: real, scale: real, shade: color, lit: color, fade: color): void {
        const step = width / (SysInfo.samples - 1);
        const offset = SysInfo.samples - history.length;
        const px = i => (offset + i) * step;
        const py = i => height - Math.max(2, (height - top) * Math.min(1, history[i] / scale));

        const paint = (color, only) => {
            const fill = ctx.createLinearGradient(0, top, 0, height);
            fill.addColorStop(0, color);
            fill.addColorStop(1, fade);
            ctx.fillStyle = fill;
            ctx.beginPath();
            for (let i = 0; i < history.length - 1; i++) {
                if (only && history[i + 1] >= history[i])
                    continue;
                ctx.moveTo(px(i), py(i));
                ctx.lineTo(px(i + 1) + 0.5, py(i + 1));
                // Lit faces lean to the right on their way down, like real slopes
                ctx.lineTo(px(i + 1) + 0.5, height);
                ctx.lineTo(only ? px(i) + step * 0.6 : px(i), height);
                ctx.closePath();
            }
            ctx.fill();
        };
        paint(shade, false);
        paint(lit, true);
    }

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        if (cpu.length < 2)
            return;

        // Stay inside the round bottom left corner of the panel
        const r = Theme.panelRadius;
        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.lineTo(width, 0);
        ctx.lineTo(width, height);
        ctx.lineTo(r, height);
        ctx.arcTo(0, height, 0, height - r, r);
        ctx.closePath();
        ctx.clip();
        range(ctx, memory, 4, 80, Theme.violet, Theme.violet, Theme.violetDark);
        // A calm machine would be a flat line at 0-100, so the highest peak sets the scale
        range(ctx, cpu, 4, Math.max(25, ...cpu), Qt.darker(Theme.coral, 1.28), Theme.coral, Theme.violet);
    }
}
