# dms-gpu-pill

A [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) bar pill
showing NVIDIA GPU utilization and VRAM usage. Reads `nvidia-smi` on a timer —
no daemon, no NVML dependency, works with the proprietary driver on every
NVIDIA card from Kepler through Blackwell.

**NVIDIA only.** AMD users should look at
[`navidagz/dms-amd-gpu-monitor`](https://github.com/navidagz/dms-amd-gpu-monitor)
or similar.

## What it looks like

Vertical bar (default DMS):

```
🪧       ← developer_board (the "this is a graphics card" icon)
42%      ← GPU utilization
1.9G     ← VRAM used (absolute GB)
```

The two values use different units (`%` vs `G`) so each one is self-
explanatory at a glance — no need to remember "top is utilization,
bottom is VRAM."

Horizontal bar:

```
🪧  42% GPU  1.9G VRAM
```

The pill inherits its sizing, colors, and theme from DMS's standard
bar-widget machinery (`Theme.barIconSize`, `Theme.barTextSize`, etc.), so
it matches the rest of your bar without configuration.

## Install

### Imperative (any DMS install)

```bash
git clone https://github.com/joshsymonds/dms-gpu-pill \
  ~/.config/DankMaterialShell/plugins/gpuPill
dms ipc call plugins reload gpuPill
```

Then add `gpuPill` to your bar's widget list in
`~/.config/DankMaterialShell/settings.json` (or via the in-shell Bar
Settings UI).

### Nix flake (NixOS via the DMS home-manager module)

```nix
# flake.nix
inputs.dms-gpu-pill.url = "github:joshsymonds/dms-gpu-pill";

# home-manager
programs.dank-material-shell.plugins.gpuPill = {
  src = inputs.dms-gpu-pill.packages.${pkgs.system}.default;
  settings = {
    # intervalMs = 5000;  # default; lower for snappier updates
  };
};
```

## Settings

All optional.

| Key | Default | Description |
|---|---|---|
| `intervalMs` | `5000` | nvidia-smi poll interval in milliseconds. GPU util naturally jitters with bursts; 5 s reads cleanly. |

## How it works

Every `intervalMs`, the plugin runs:

```
nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu \
           --format=csv,noheader,nounits
```

and parses the resulting CSV. Field meanings:

- `utilization.gpu` — instantaneous GPU compute load 0–100
- `memory.used` — VRAM used (MiB)
- `memory.total` — total VRAM (MiB)
- `temperature.gpu` — GPU core temperature (°C)

The vertical pill surfaces utilization and VRAM-as-percent. Temperature is
parsed and held in plugin state for use by a future popout (or by power
users extending the widget).

## Multi-GPU systems

The pill currently shows the **first GPU** in `nvidia-smi`'s output. If
you have two NVIDIA cards and want to monitor a specific one, you'd need
a small extension — open an issue or PR.

iGPU + dGPU laptops: the dGPU is typically the only one nvidia-smi
returns, so this Just Works.

## License

MIT — see [LICENSE](./LICENSE).
