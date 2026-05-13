// dms-gpu-pill: NVIDIA GPU utilization + VRAM in a DMS bar pill.
//
// Data source: `nvidia-smi --query-gpu=...`. This is the boring, stable
// invocation that has worked on every NVIDIA card from Kepler forward
// and continues to work on Blackwell (RTX 50-series). NOT NVML — we
// shell out the CSV and parse it, same as dgop, gpustat, htop's NVIDIA
// plugin, and basically every other lightweight monitor. nvidia-smi
// ships with the proprietary driver so there's nothing extra to install.
//
// Rendering follows the rhythm established by DMS's CpuMonitor /
// RamMonitor and the sibling dms-bandwidth-pill: small identity icon
// (`developer_board` — PCB with components, reads as graphics card)
// over two stacked compact values. Polled every 5 s by default.
import QtQuick
import Quickshell.Io
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginComponent {
    id: root
    pluginId: "gpuPill"

    // ── Settings (configurable via pluginData) ─────────────────────────
    // 5 s polling is the same default the bandwidth pill landed on — at
    // shorter intervals the values jitter visibly during GPU bursts and
    // the visual churn distracts more than it informs.
    property int intervalMs: (pluginData && pluginData.intervalMs) ? pluginData.intervalMs : 5000

    // ── Live state ─────────────────────────────────────────────────────
    property int utilPct: 0      // GPU utilization 0-100
    property real vramUsedMB: 0  // VRAM used in MB
    property real vramTotalMB: 0 // Total VRAM in MB
    property int tempC: 0        // Temperature in °C
    property bool haveData: false

    // ── Helpers ───────────────────────────────────────────────────────
    // VRAM shown as absolute GB so it's distinguishable at a glance from
    // the util percentage above it (different unit = self-explanatory).
    // One decimal for sub-10GB readings, no decimal at >=10GB to stay
    // within the pill's 4-char width budget. Examples: "0.5G", "1.9G",
    // "9.9G", "12G", "16G".
    function _formatVramGB(mb) {
        const gb = mb / 1024;
        if (gb < 10)
            return gb.toFixed(1) + "G";
        return Math.round(gb) + "G";
    }

    // ── Poll ──────────────────────────────────────────────────────────
    // nvidia-smi's --query-gpu output is one CSV line per GPU. We take
    // the first one. Fields requested:
    //   utilization.gpu  (int, %)
    //   memory.used      (int, MiB)
    //   memory.total     (int, MiB)
    //   temperature.gpu  (int, °C)
    Process {
        id: nvidiaProc
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: {
                let raw = collector.text;
                if (typeof raw === "function")
                    raw = raw();
                const content = String(raw).trim();
                if (!content)
                    return;
                // First non-empty line is the first GPU. Multi-GPU
                // systems would need a per-GPU setting; we ship with
                // "first GPU" because that's the user's primary on a
                // single-card desktop and the most common case.
                const line = content.split("\n")[0];
                const fields = line.split(",");
                if (fields.length < 4)
                    return;
                root.utilPct = parseInt(fields[0].trim(), 10) || 0;
                root.vramUsedMB = parseFloat(fields[1].trim()) || 0;
                root.vramTotalMB = parseFloat(fields[2].trim()) || 0;
                root.tempC = parseInt(fields[3].trim(), 10) || 0;
                root.haveData = true;
            }
        }
    }

    Timer {
        interval: root.intervalMs
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: nvidiaProc.running = true
    }

    // ── Vertical bar pill ──────────────────────────────────────────────
    // Reference pattern from DMS-shipped ColorDemoPlugin and the
    // dms-bandwidth-pill: Column directly as the pill content, no
    // BasePill wrapper (the bar's WidgetHost wraps the plugin's content
    // in its own pill chrome; double-wrapping caps height to a 2-row
    // assumption and clips the bottom value).
    //
    // Three rows:
    //   developer_board icon (PCB → "this is the graphics card")
    //   utilPct%             (GPU compute load — the primary metric)
    //   vramPct%             (VRAM usage as % of total)
    //
    // Both values use Theme.fontSizeSmall directly to bypass the bar's
    // fontScale multiplier; at large fontScale the text would overflow
    // the 36px pill width.
    verticalBarPill: Component {
        Column {
            spacing: 2

            DankIcon {
                name: "developer_board"
                size: Theme.iconSizeSmall
                color: Theme.widgetIconColor
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                text: root.haveData ? root.utilPct + "%" : "--"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.widgetTextColor
                anchors.horizontalCenter: parent.horizontalCenter
            }

            StyledText {
                text: root.haveData ? root._formatVramGB(root.vramUsedMB) : "--"
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.widgetTextColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    // ── Horizontal bar pill ────────────────────────────────────────────
    // On a horizontal bar we have width to spare, so we can afford the
    // identity icon followed by labeled values inline.
    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingS

            DankIcon {
                name: "developer_board"
                size: Theme.barIconSize(root.barThickness, undefined, root.barConfig ? root.barConfig.maximizeWidgetIcons : false, root.barConfig ? root.barConfig.iconScale : 1.0)
                color: Theme.widgetIconColor
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                text: root.haveData ? root.utilPct + "% GPU" : "GPU --"
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig ? root.barConfig.fontScale : 1.0, root.barConfig ? root.barConfig.maximizeWidgetText : false)
                color: Theme.widgetTextColor
                anchors.verticalCenter: parent.verticalCenter
            }

            StyledText {
                text: root.haveData ? root._formatVramGB(root.vramUsedMB) + " VRAM" : ""
                font.pixelSize: Theme.barTextSize(root.barThickness, root.barConfig ? root.barConfig.fontScale : 1.0, root.barConfig ? root.barConfig.maximizeWidgetText : false)
                color: Theme.widgetTextColor
                anchors.verticalCenter: parent.verticalCenter
                visible: root.haveData
            }
        }
    }
}
