{ config, pkgs, ... }:

let
  tsukimi = import ./wallpaper { inherit pkgs; };
  hyprctl = "${config.wayland.windowManager.hyprland.finalPackage}/bin/hyprctl";

  # Show the new picture after the system timer (modules/tsukimi.nix) redraws
  # it. hyprpaper caches images by path and ignores a preload of a path it
  # already has, so `reload` alternates between two spellings of the same
  # file (…/tsukimi/current.png and …/tsukimi//current.png). It preloads the
  # new one before it swaps, so there is no blank frame.
  reloadWallpaper = pkgs.writeShellScript "tsukimi-reload" ''
    active=$(${hyprctl} hyprpaper listactive 2>/dev/null) || exit 0   # hyprpaper not running
    case "$active" in
      *"${tsukimi.dir}//"*) next=${tsukimi.path} ;;
      *) next=${tsukimi.dir}//current.png ;;
    esac
    exec ${hyprctl} hyprpaper reload ",$next"
  '';
in
{
  # The old wallpaper stays deployed until phase 8.5 (clean-up).
  home.file.".local/share/wallpapers/nixos-hyprland.png".source =
    ./assets/wallpapers/nixos-hyprland.png;

  # Hyprpaper configuration: the Tsukimi picture on every monitor
  # (cover-cropped to each one's aspect ratio).
  home.file.".config/hypr/hyprpaper.conf".text = ''
    preload = ${tsukimi.path}
    wallpaper = ,${tsukimi.path}
    splash = false
  '';

  systemd.user.paths.tsukimi-reload = {
    Unit.Description = "Watch the Tsukimi wallpaper";
    Path.PathChanged = tsukimi.path;
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.services.tsukimi-reload = {
    Unit.Description = "Show the redrawn Tsukimi wallpaper in hyprpaper";
    Service = {
      Type = "oneshot";
      ExecStart = "${reloadWallpaper}";
    };
  };
}
