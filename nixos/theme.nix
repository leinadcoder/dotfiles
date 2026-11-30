# Shared visual language for the Hyprland desktop.
# Import it from visual modules with:
#   let theme = import ./theme.nix; in
#
# Translucent colours are stored as { hex; alpha; } pairs and turned into
# strings with the `fmt` helpers below, so no module builds colour strings
# by hand:
#   theme.fmt.hypr theme.focus.activeBorder  -> "rgba(3b82c44d)"   (Hyprland)
#   theme.fmt.css  theme.focus.activeBorder  -> "rgba(59, 130, 196, 0.3)"
#   theme.fmt.qml  theme.focus.activeBorder  -> "#4d3b82c4"        (QML #AARRGGBB)
let
  colors = {
    background = "#0b1017";
    backgroundAlpha = "#0b1017f2";
    backgroundRgba = "rgba(11, 16, 23, 0.95)";

    surface = "#121a24";
    surfaceAlpha = "#121a24e8";
    surfaceRgba = "rgba(18, 26, 36, 0.91)";
    surfaceElevated = "#182230";
    surfaceHover = "#1d2a3a";

    border = "#26364a";
    foreground = "#e6edf5";
    foregroundMuted = "#8e9bab";
    inactive = "#536174";

    accent = "#2f6ea8";
    accentActive = "#3b82c4";
    accentSoft = "#183b5d";

    success = "#8bd49c";
    warning = "#f6c177";
    urgent = "#ff9b8f";
    shadow = "#000000";
  };

  # --- colour helpers (builtins only; theme.nix takes no arguments) -------
  hexDigits = [ "0" "1" "2" "3" "4" "5" "6" "7" "8" "9" "a" "b" "c" "d" "e" "f" ];
  digitValue = {
    "0" = 0; "1" = 1; "2" = 2; "3" = 3; "4" = 4; "5" = 5; "6" = 6; "7" = 7;
    "8" = 8; "9" = 9; "a" = 10; "b" = 11; "c" = 12; "d" = 13; "e" = 14; "f" = 15;
    "A" = 10; "B" = 11; "C" = 12; "D" = 13; "E" = 14; "F" = 15;
  };
  # "#rrggbb" -> 6 hex chars; rejects anything else so typos fail the build.
  rgbHex = hex:
    if builtins.match "#[0-9a-fA-F]{6}" hex != null
    then builtins.substring 1 6 hex
    else throw "theme.nix: expected #rrggbb, got ${hex}";
  channel = hex: i:
    let h = rgbHex hex; d = n: digitValue.${builtins.substring n 1 h}; in
    d i * 16 + d (i + 1);
  byteHex = n: builtins.elemAt hexDigits (n / 16) + builtins.elemAt hexDigits (n - (n / 16) * 16);
  alphaByte = a: builtins.floor (a * 255 + 0.5);
  # Trim float noise for CSS output (0.30000001 -> 0.3).
  alphaCss = a:
    let s = toString (builtins.floor (a * 100 + 0.5) / 100.0); in
    builtins.head (builtins.match "([0-9]+(\\.[0-9]*[1-9])?)\\.?0*" s);

  fmt = {
    hypr = { hex, alpha ? 1.0 }: "rgba(${rgbHex hex}${byteHex (alphaByte alpha)})";
    css = { hex, alpha ? 1.0 }:
      "rgba(${toString (channel hex 0)}, ${toString (channel hex 2)}, ${toString (channel hex 4)}, ${alphaCss alpha})";
    qml = { hex, alpha ? 1.0 }: "#${byteHex (alphaByte alpha)}${rgbHex hex}";
  };
in
{
  inherit colors fmt;

  # Window focus, "Depth + dim": the focused window reads by its shadow,
  # not its border. Consumed by hyprland.nix.
  focus = {
    activeBorder = { hex = colors.accentActive; alpha = 0.30; };
    inactiveBorder = { hex = colors.border; alpha = 0.25; };
    dimStrength = 0.12;
    shadow = {
      range = 16;
      renderPower = 3;
      offset = "0 4";
      active = { hex = colors.shadow; alpha = 0.50; };
      inactive = { hex = colors.shadow; alpha = 0.22; };
    };
  };

  fonts = {
    interface = "Noto Sans";
    monospace = "JetBrainsMono Nerd Font";
    waybar = "Noto Sans, JetBrainsMono Nerd Font";
    size = {
      small = 10;
      normal = 11;
      bar = 13;
    };
  };

  metrics = {
    radius = 9;
    radiusSmall = 7;
    borderWidth = 1;
    barHeight = 38;
  };

  icons = {
    theme = "Papirus-Dark";
    distro = "";
  };
}
