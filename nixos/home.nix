{ config, pkgs, ... }:

let
  theme = import ./theme.nix;
  c = theme.colors;

  # After kanshi moves or enables an output, Hyprland 0.52 doesn't always
  # repaint all of it (a moved monitor's bar stayed partly black until
  # something damaged the whole screen). Once the profile settles, damage
  # every output: setting a `decoration:` keyword makes Hyprland repaint and
  # re-layout all monitors. It is set to its current value (theme.nix), so
  # nothing changes. Not `forcerendererreload`: that mode-sets every output a
  # second time, which raced the first one ("Cannot commit when a page-flip
  # is awaiting") and could leave a screen showing a stale frame.
  redrawOutputs = pkgs.writeShellScript "redraw-outputs" ''
    sleep 1
    ${pkgs.hyprland}/bin/hyprctl keyword decoration:dim_strength ${toString theme.focus.dimStrength} >/dev/null
  '';
in
{
  imports = [
    ./packages.nix
    ./hyprland.nix
    ./quickshell.nix
    ./zsh.nix
    ./rofi.nix
    ./ghostty.nix
    ./autostart.nix
    ./hyprpaper.nix
    ./modules/hyprlock.nix
    ./modules/hypridle.nix
  ];

  services.kanshi = {
    enable = true;
    settings = map
      (p: p // { profile = p.profile // { exec = [ "${redrawOutputs}" ]; }; })
      (import ./display-profiles.nix);
  };

  # kanshi only reads its config at startup and the unit has no reload
  # command, so restart it whenever the config changes; otherwise a rebuild
  # keeps the old profiles and hooks running until the next login.
  systemd.user.services.kanshi.Unit.X-Restart-Triggers = [
    "${config.xdg.configFile."kanshi/config".source}"
  ];

  gtk = {
    enable = true;

    font = {
      name = "Noto Sans";
      size = 10;
    };

    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };

    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };

    cursorTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
      size = 20;
    };

    gtk3.extraConfig = {
      gtk-application-prefer-dark-theme = true;
    };

    gtk4.extraConfig = {
      gtk-application-prefer-dark-theme = true;
    };

    gtk3.extraCss = ''
      /*
       * Deep Blue — Nemo (colours from theme.nix)
       * Settings limited to the file manager.
       */

      .nemo-window {
        background-color: ${c.background};
        color: ${c.foreground};
      }

      /* Top bar, menu, and bottom area */
      .nemo-window menubar,
      .nemo-window toolbar,
      .nemo-window .toolbar,
      .nemo-window .primary-toolbar,
      .nemo-window statusbar {
        background-color: ${c.surface};
        color: ${c.foreground};
        border-color: ${c.border};
      }

      /* Main area */
      .nemo-window .view,
      .nemo-window iconview,
      .nemo-window treeview,
      .nemo-window scrolledwindow {
        background-color: ${c.background};
        color: ${c.foreground};
      }

      /* Sidebar */
      .nemo-window .sidebar {
        background-color: ${c.surfaceLow};
        color: ${c.foreground};
        border-right: 1px solid ${c.border};
      }

      .nemo-window .sidebar row {
        min-height: 28px;
        margin: 1px 6px;
        padding: 1px 4px;
        border-radius: 6px;
      }

      .nemo-window .sidebar row:hover {
        background-color: ${c.surfaceHover};
      }

      .nemo-window .sidebar row:selected {
        background-color: ${c.accentSoft};
        color: ${c.foreground};
      }

      /* Route buttons */
      .nemo-window .path-bar button {
        min-height: 28px;
        padding: 2px 9px;
        background-color: ${c.surfaceElevated};
        color: ${c.foreground};
        border-color: transparent;
        border-radius: 6px;
        box-shadow: none;
      }

      .nemo-window .path-bar button:hover {
        background-color: ${c.surfaceHover};
      }

      .nemo-window .path-bar button:active,
      .nemo-window .path-bar button:checked {
        background-color: ${c.accentSoft};
        color: ${c.foreground};
      }

      /* Location and search fields */
      .nemo-window entry {
        background-color: ${c.surfaceElevated};
        color: ${c.foreground};
        border: 1px solid ${c.border};
        border-radius: 6px;
        box-shadow: none;
      }

      .nemo-window entry:focus {
        border-color: ${c.accentActive};
        box-shadow: inset 0 0 0 1px ${c.accentActive};
      }

      /* File selection */
      .nemo-window .view:selected,
      .nemo-window iconview:selected,
      .nemo-window treeview:selected {
        background-color: ${c.accentSoft};
        color: ${c.foreground};
      }

      /* List view heaers */
      .nemo-window treeview header button {
        background-color: ${c.surface};
        color: ${c.foregroundMuted};
        border-color: ${c.border};
        border-radius: 0;
        box-shadow: none;
      }

      .nemo-window treeview header button:hover {
        background-color: ${c.surfaceElevated};
        color: ${c.foreground};
      }

      /* Discreet Scrollbars */
      .nemo-window scrollbar slider {
        min-width: 6px;
        min-height: 6px;
        background-color: ${c.inactive};
        border-radius: 999px;
      }

      .nemo-window scrollbar slider:hover {
        background-color: ${c.foregroundMuted};
      }

      /* Nemo's secondary controls */
      .nemo-window button {
        background-image: none;
        background-color: ${c.surfaceElevated};
        color: ${c.foreground};
        border: 1px solid ${c.border};
        border-radius: 6px;
        box-shadow: none;
        text-shadow: none;
      }

      .nemo-window button:hover {
        background-color: ${c.surfaceHover};
        border-color: ${c.borderStrong};
      }

      .nemo-window button:active,
      .nemo-window button:checked {
        background-color: ${c.accentSoft};
        border-color: ${c.accent};
        color: ${c.foreground};
      }

      .nemo-window button:disabled {
        background-color: ${c.surfaceLow};
        border-color: ${c.borderMuted};
        color: ${c.inactive};
      }

      /* Keep button groups together */
      .nemo-window .linked button {
        border-radius: 0;
      }

      .nemo-window .linked button:first-child {
        border-radius: 6px 0 0 6px;
      }

      .nemo-window .linked button:last-child {
        border-radius: 0 6px 6px 0;
      }

      .nemo-window .linked button:only-child {
        border-radius: 6px;
      }
    '';
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      gtk-theme = "adw-gtk3-dark";
      icon-theme = "Papirus-Dark";
      cursor-theme = "Adwaita";
      color-scheme = "prefer-dark";
    };
  };

  # Replace these values when we integrate this module into the final flake.
  home.username = "leinad";
  home.homeDirectory = "/home/leinad";

  # Keep this aligned with the Home Manager release used by the flake.
  home.stateVersion = "25.11";

  # Let Home Manager manage itself for this user.
  programs.home-manager.enable = true;

  # Basic environment defaults for the desktop session.
  home.sessionVariables = {
    EDITOR = "nvim";
    TERMINAL = "ghostty";
    BROWSER = "firefox";
  };

  home.packages = with pkgs; [
    adw-gtk3
    papirus-icon-theme
    noto-fonts
  ];

  home.pointerCursor = {
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 20;

    gtk.enable = true;
    x11.enable = true;
  };

  xdg.mimeApps = {
    enable = true;

    # mimeapps.list is a read-only Home Manager symlink, so browsers can't set
    # themselves as default; declare it here or the first installed one wins.
    defaultApplications = {
      "inode/directory" = "nemo.desktop";

      "text/html" = "firefox.desktop";
      "application/xhtml+xml" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/about" = "firefox.desktop";
      "x-scheme-handler/unknown" = "firefox.desktop";
    };
  };
}
