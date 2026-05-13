{
  description = "DankMaterialShell bar pill showing NVIDIA GPU utilization and VRAM usage (read via nvidia-smi).";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = {
    self,
    nixpkgs,
    flake-utils,
  }:
    flake-utils.lib.eachDefaultSystem (
      system: let
        pkgs = nixpkgs.legacyPackages.${system};
      in {
        # The plugin is two text files. The derivation copies them into
        # the layout DMS's plugin loader expects. Consumers wire it up
        # via `programs.dank-material-shell.plugins.<name>.src = …`.
        packages.default = pkgs.runCommand "dms-gpu-pill" {} ''
          mkdir -p $out
          cp ${./plugin.json} $out/plugin.json
          cp ${./GpuWidget.qml} $out/GpuWidget.qml
        '';

        # `nix flake check` — validate plugin.json parses.
        checks.plugin-json-valid = pkgs.runCommand "plugin-json-valid" {} ''
          ${pkgs.jq}/bin/jq -e '.id and .name and .component' ${./plugin.json} > /dev/null
          touch $out
        '';
      }
    );
}
