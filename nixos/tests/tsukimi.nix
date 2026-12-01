# Wallpaper check: renders Tsukimi (wallpaper/, palette from theme.nix) at
# the four reference times, 960x540, and compares them with
# tests/baselines/tsukimi-<name>.png like the screenshot tests (common.nix).
# The renderer is deterministic for a date and time. record = true only
# renders (the PNGs are the output); see update-baselines.sh.
{ pkgs, record }:

let
  inherit (pkgs) lib;
  common = import ./common.nix { inherit pkgs; };
  tsukimi = (import ../wallpaper { inherit pkgs; }).package;

  times = {
    night = "2026-11-30 23:00";
    dawn = "2026-11-30 06:30";
    day = "2026-11-30 13:00";
    dusk = "2026-11-30 19:00";
  };
  states = map (name: "tsukimi-${name}") (builtins.attrNames times);

  # compare.py SHOTS_DIR OUT
  compare = pkgs.writeText "compare.py" (common.comparePython + ''

    import sys
    compare_shots(sys.argv[1], sys.argv[2], ${builtins.toJSON states}, {})
  '');
in
pkgs.runCommand (if record then "tsukimi-renders" else "tsukimi-check") { } ''
  mkdir -p $out/shots
  ${lib.concatStrings (lib.mapAttrsToList (name: time: ''
    ${tsukimi}/bin/tsukimi $out/shots/tsukimi-${name}.png 960 540 ${time}
  '') times)}
  ${lib.optionalString (!record) "${pkgs.python3}/bin/python3 ${compare} $out/shots $out"}
''
