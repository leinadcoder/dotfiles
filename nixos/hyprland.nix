{ ... }:

let
  theme = import ./theme.nix;
  focus = theme.focus;
  hypr = theme.fmt.hypr;

  # Picture-in-picture video windows. Firefox titles them
  # "Picture-in-Picture"; Chromium browsers (Brave, Chrome) use
  # "Picture in picture" with an empty class, so match the title only.
  pip = "title:^(Picture[- ]in[- ][Pp]icture)$";
in
{
  imports = [
    ./keybindings.nix
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    xwayland.enable = true;

    settings = {
      # Default monitor behavior:
      # Use preferred resolution, automatic position and scale 1.
      # kanshi (home.nix) owns the real layout and overrides this.
      monitor = [
        ",preferred,auto,1"
      ];

      # `exec` runs on every config reload (nrs, Super+Ctrl+R). Hyprland
      # re-applies the monitor rule above on reload, which would turn the
      # laptop screen back on, so let kanshi re-apply its profile.
      exec = [
        "kanshictl reload"
      ];

      # Environment variables commonly needed for Wayland desktop apps.
      env = [
        "XDG_CURRENT_DESKTOP,Hyprland"
        "XDG_SESSION_TYPE,wayland"
        "XDG_SESSION_DESKTOP,Hyprland"
        "QT_QPA_PLATFORM,wayland;xcb"
        "QT_WAYLAND_DISABLE_WINDOWDECORATION,1"
        "MOZ_ENABLE_WAYLAND,1"
        "NIXOS_OZONE_WL,1"
      ];

      input = {
        kb_layout = "us";
        kb_variant = "intl";
        follow_mouse = 1;

        touchpad = {
          natural_scroll = true;
          tap-to-click = true;
          disable_while_typing = true;
        };

        sensitivity = 0;
      };

      general = {
        gaps_in = 4;
        gaps_out = 4;
        border_size = 1;

        # Qtile used MonadTall/MonadWide/Max. Master is the closest initial
        # match for a main-window workflow similar to MonadTall.
        layout = "master";

        # "Depth + dim": a faint blue edge on the focused window, a
        # near-invisible one elsewhere. Depth comes from the shadow below.
        "col.active_border" = hypr focus.activeBorder;
        "col.inactive_border" = hypr focus.inactiveBorder;

        resize_on_border = false;
        allow_tearing = false;
      };

      decoration = {
        rounding = 6;

        active_opacity = 1.0;
        inactive_opacity = 1.0;
        fullscreen_opacity = 1.0;

        # Inactive windows are dimmed slightly; video players opt out
        # through the nodim rules below.
        dim_inactive = true;
        dim_strength = focus.dimStrength;

        shadow = {
          enabled = true;
          range = focus.shadow.range;
          render_power = focus.shadow.renderPower;
          offset = focus.shadow.offset;
          color = hypr focus.shadow.active;
          color_inactive = hypr focus.shadow.inactive;
        };

        blur = {
          enabled = true;
          size = 3;
          passes = 1;
          vibrancy = 0.16;
        };
      };

      animations = {
        enabled = true;

        bezier = [
          "easeOutQuint,0.23,1,0.32,1"
          "easeInOutCubic,0.65,0.05,0.36,1"
          "linear,0,0,1,1"
        ];

        animation = [
          "windows,1,4,easeOutQuint"
          "windowsOut,1,4,easeInOutCubic"
          "border,1,8,linear"
          "fade,1,4,easeOutQuint"
          "workspaces,1,4,easeOutQuint"
        ];
      };

      master = {
        new_status = "master";
        mfact = 0.55;
      };

      dwindle = {
        pseudotile = true;
        preserve_split = true;
      };

      misc = {
        disable_hyprland_logo = true;
        disable_splash_rendering = true;
        force_default_wallpaper = 0;
        mouse_move_enables_dpms = true;
        key_press_enables_dpms = true;
        # If the lock screen dies, the session stays locked and hyprlock can
        # take it over (quickshell.nix lock-screen script).
        allow_session_lock_restore = true;
      };

      gesture = [ 
        "3, horizontal, workspace"
      ];

      # Blur behind the shell's popovers (OSD, control centre, notifications).
      # ignorealpha keeps their shadows unblurred (see theme.nix). The bar
      # ("quickshell-bar") is deliberately not blurred, and fades in by
      # itself (shell/Bar.qml), so Hyprland doesn't animate it.
      layerrule = [
        "noanim, quickshell-bar"
        "blur, quickshell-popover"
        "ignorealpha ${toString theme.popover.blurIgnoreAlpha}, quickshell-popover"
      ];

      # Initial floating rules migrated from Qtile's floating_layout rules.
      # We can expand these once we see real app classes/titles in Hyprland.
      windowrulev2 = [
        "float,title:^(confirmreset)$"
        "float,title:^(makebranch)$"
        "float,title:^(maketag)$"
        "float,title:^(branchdialog)$"
        "float,class:^(ssh-askpass)$"
        "float,class:^(pinentry)$"
        "float,title:^(pinentry)$"

        # Don't dim video you're watching while working in another window.
        "nodim,class:^(mpv)$"
        "nodim,${pip}"

        # Picture-in-picture: a floating video in the bottom-right
        # corner that follows you across workspaces (pin) and keeps its
        # aspect ratio when resized.
        "float,${pip}"
        "pin,${pip}"
        "keepaspectratio,${pip}"
        "size 480 270,${pip}"
        "move 100%-w-16 100%-w-16,${pip}"
      ];
    };
  };
}
