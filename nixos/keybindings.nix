{ pkgs, ... }:

let
  winvol = "${import ./volume-curve.nix { inherit pkgs; }}/bin/winvol";

  # Quickshell control centre (shell/ControlCentre.qml) over IPC.
  controlCentre = "${pkgs.quickshell}/bin/qs ipc call controlCentre";

  # Switch between kanshi display profiles (defined in display-profiles.nix).
  # Usage: display-profile only|extended
  # Tries each candidate in order; kanshi rejects profiles that don't match
  # the connected monitors, so the first one that fits wins.
  displayProfile = pkgs.writeShellScript "display-profile" ''
    case "$1" in
      only)     candidates="xiaomi-only lg-only external-only" ;;
      extended) candidates="xiaomi-extended lg-extended external-extended" ;;
      *)        echo "usage: display-profile only|extended" >&2; exit 2 ;;
    esac

    for p in $candidates; do
      if ${pkgs.kanshi}/bin/kanshictl switch "$p" >/dev/null 2>&1; then
        ${pkgs.libnotify}/bin/notify-send -t 2000 "Display" "Profile: $p"
        exit 0
      fi
    done

    ${pkgs.libnotify}/bin/notify-send -t 3000 "Display" "No '$1' profile matches the connected monitors"
    exit 1
  '';
in
{
  wayland.windowManager.hyprland.settings = {
    "$mod" = "SUPER";

    # Application commands.
    # These applications should be installed from a separate packages.nix file.
    "$terminal" = "ghostty";
    "$browser" = "firefox";
    "$fileManager" = "nemo";
    "$launcher" = "rofi -show drun";
    "$launcherAlt" = "rofi -show";
    "$screenshotsPath" = "~/Pictures/screenshots";

    bind = [
      # ---------- Windows / Focus ----------
      "$mod, H, movefocus, l"
      "$mod, J, movefocus, d"
      "$mod, K, movefocus, u"
      "$mod, L, movefocus, r"

      # Move active window inside the current layout.
      "$mod SHIFT, H, movewindow, l"
      "$mod SHIFT, J, movewindow, d"
      "$mod SHIFT, K, movewindow, u"
      "$mod SHIFT, L, movewindow, r"

      # Layout / floating behavior.
      "$mod, TAB, cyclenext"
      "$mod SHIFT, F, togglefloating"
      "$mod, W, killactive"

      # Hyprland session actions.
      "$mod CTRL, R, exec, hyprctl reload"
      "$mod CTRL, Q, exit"

      # Control centre (toggles, sliders, outputs, notifications, power)
      "$mod, N, exec, ${controlCentre} toggle"

      # ---------- Apps ----------
      "$mod, Return, exec, $terminal"
      "$mod, B, exec, $browser"
      "$mod, E, exec, $fileManager"
      "$mod, M, exec, $launcher"
      "$mod SHIFT, M, exec, $launcherAlt"

      # ---------- Screenshots ----------
      ", Print, exec, mkdir -p $screenshotsPath && grim -g \"$(slurp)\" $screenshotsPath/screenshot-$(date +%Y-%m-%d-%H-%M-%S).png"
      "SHIFT, Print, exec, grim -g \"$(slurp)\" - | wl-copy"
      "CTRL, Print, exec, grim -g \"$(slurp)\" - | swappy -f -"
      "SUPER, Print, exec, mkdir -p $screenshotsPath && grim $screenshotsPath/screenshot-$(date +%Y-%m-%d-%H-%M-%S).png"

      # ---------- Screen temperature ----------
      # Qtile used: redshift -O 3500 / redshift -x.
      # In Hyprland we will use hyprsunset. These binds require the
      # hyprsunset service/process to be started from autostart.nix later.
      "$mod, R, exec, hyprctl hyprsunset temperature 3500"
      "$mod SHIFT, R, exec, hyprctl hyprsunset identity"

      # ---------- Displays (kanshi profiles) ----------
      "$mod, F1, exec, ${displayProfile} only"      # external only, laptop off
      "$mod, F2, exec, ${displayProfile} extended"  # external + laptop

      # ---------- Workspaces ----------
      "$mod, 1, workspace, 1"
      "$mod, 2, workspace, 2"
      "$mod, 3, workspace, 3"
      "$mod, 4, workspace, 4"

      "$mod SHIFT, 1, movetoworkspace, 1"
      "$mod SHIFT, 2, movetoworkspace, 2"
      "$mod SHIFT, 3, movetoworkspace, 3"
      "$mod SHIFT, 4, movetoworkspace, 4"

      # ---------- Power ----------
      # Control centre with keyboard focus on the power row
      # (Left/Right to move, Enter to activate, Esc to close).
      "$mod SHIFT, Q, exec, ${controlCentre} power"
    ];

    bindel = [
      # ---------- Multimedia Keys ----------
      # Windows-like volume curve (see volume-curve.nix).
      ", XF86AudioLowerVolume, exec, ${winvol} down 2"
      ", XF86AudioRaiseVolume, exec, ${winvol} up 2"
      ", XF86MonBrightnessUp, exec, brightnessctl set +10%"
      ", XF86MonBrightnessDown, exec, brightnessctl set 10%-"
    ];

    bindl = [
      ", XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
    ];

    bindm = [
      # ---------- Mouse ----------
      "$mod, mouse:272, movewindow"
      "$mod, mouse:273, resizewindow"
    ];
  };
}
