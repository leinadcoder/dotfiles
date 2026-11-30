# Tsukimi wallpaper: the generator (tsukimi.py) with the palette from
# theme.nix baked in, and where the system timer (modules/tsukimi.nix)
# keeps the picture. hyprpaper, hyprlock and (later) the lock and login
# screens all read that one file.
#
#   tsukimi OUT.png WIDTH HEIGHT [YYYY-MM-DD HH:MM]   (default: now, local time)
{ pkgs }:

let
  theme = import ../theme.nix;

  palette = pkgs.writeText "tsukimi-palette.json" (builtins.toJSON theme.wallpaper);

  generator = pkgs.writers.writePython3Bin "tsukimi-generate" {
    libraries = with pkgs.python3Packages; [ numpy pillow ];
    flakeIgnore = [ "E501" ];
  } (builtins.readFile ./tsukimi.py);
in
rec {
  package = pkgs.writeShellScriptBin "tsukimi" ''
    exec ${generator}/bin/tsukimi-generate --palette ${palette} "$@"
  '';

  # One 16:9 picture; other aspect ratios are cover-cropped by the readers.
  width = 3840;
  height = 2160;

  dir = "/var/cache/tsukimi";               # systemd CacheDirectory
  path = "${dir}/current.png";
}
