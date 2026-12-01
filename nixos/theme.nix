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
#   theme.fmt.hex8 theme.focus.activeBorder  -> "#3b82c44d"        (rofi, CSS #RRGGBBAA)
# Without alpha, fmt.hypr gives Hyprland's opaque form: "rgb(3b82c4)".
let
  colors = {
    background = "#0b1017";

    surface = "#121a24";
    surfaceLow = "#0f1620";              # between background and surface (sidebars)
    surfaceElevated = "#182230";
    surfaceHover = "#1d2a3a";

    border = "#26364a";
    borderStrong = "#36506c";            # hovered controls
    borderMuted = "#1b2938";             # disabled controls
    foreground = "#e6edf5";
    foregroundMuted = "#8e9bab";
    inactive = "#536174";

    accent = "#2f6ea8";
    accentActive = "#3b82c4";
    accentSoft = "#183b5d";

    success = "#8bd49c";
    warning = "#f6c177";
    urgent = "#ff9b8f";
    urgentSoft = "#3a2226";              # tinted background for urgent buttons
    shadow = "#000000";
    deep = "#070b10";                    # darkest navy: the wallpaper's ridges and water, the login dim
  };

  metrics = {
    radius = 9;
    radiusSmall = 7;
    borderWidth = 1;
    barHeight = 38;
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
    hypr = { hex, alpha ? null }:
      if alpha == null then "rgb(${rgbHex hex})"
      else "rgba(${rgbHex hex}${byteHex (alphaByte alpha)})";
    css = { hex, alpha ? 1.0 }:
      "rgba(${toString (channel hex 0)}, ${toString (channel hex 2)}, ${toString (channel hex 4)}, ${alphaCss alpha})";
    qml = { hex, alpha ? 1.0 }: "#${byteHex (alphaByte alpha)}${rgbHex hex}";
    hex8 = { hex, alpha ? 1.0 }: "#${rgbHex hex}${byteHex (alphaByte alpha)}";
  };
in
{
  inherit colors fmt metrics;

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

  # Translucent panels outside the shell: rofi's window, the greeter frame.
  surfaceTranslucent = { hex = colors.surface; alpha = 0.91; };

  # Lock screen. inputFill/textShadow: hyprlock (modules/hyprlock.nix, the
  # fallback); the rest: the Quickshell lock (shell/lock.qml). Sizes in
  # logical px, letter spacing in em.
  lock = {
    inputFill = { hex = colors.surface; alpha = 0.90; };
    textShadow = { hex = colors.shadow; alpha = 0.60; };

    dim = { hex = colors.shadow; alpha = 0.34; };   # over the wallpaper
    top = 0.26;                          # clock top, fraction of the screen height
    clock = {
      size = 104;
      weight = 300;                      # Light
      letterSpacing = -0.02;
      format = "HH:mm";
      shadow = { y = 4; blur = 18; color = { hex = colors.shadow; alpha = 0.45; }; };
    };
    date = {
      size = 17;
      gap = 14;                          # under the clock
      format = "dddd, d MMMM yyyy";
    };
  };

  # Login screen (shell/greeter.qml). Sizes in logical px, times in ms.
  login = {
    dim = { hex = colors.deep; alpha = 0.22; };     # over the wallpaper
    top = 0.32;                          # avatar top, fraction of the screen height
    avatar = {
      size = 112;
      ring = 2;
      ringColor = { hex = colors.accentActive; alpha = 0.35; };
      shadow = { y = 14; blur = 36; color = { hex = colors.shadow; alpha = 0.50; }; };
      fill = colors.accentSoft;          # behind the picture, or the initial
      initial = { size = 44; weight = 500; };  # a user without a picture
    };
    name = {
      size = 24;
      weight = 600;
      gap = 18;                          # under the avatar
    };
    clock = {
      size = 14;
      top = 28;
      letterSpacing = 0.02;
      format = "ddd d MMM  HH:mm";
    };
    # Restart and shut down, bottom right; the first click arms (urgentSoft
    # fill, urgent edge and icon, as the control centre's PowerRow).
    power = {
      size = 44;
      radius = 22;
      gap = 10;                          # between the buttons
      right = 32;
      bottom = 24;
      iconSize = 18;
      fill = { hex = colors.surface; alpha = 0.55; };
      borderWidth = 1;
      border = { hex = colors.border; alpha = 0.70; };
      note = { size = 12; height = 16; gap = 8; };  # "Click … again to confirm", above
      disarmMs = 3000;
    };
    # Two or more users (board D): ← [side] [selected] [side] →, pips under
    # the prompt. Arrows look like the power buttons.
    carousel = {
      arrowGap = 28;                     # arrow <-> avatar strip
      stripWidth = 360;
      stripHeight = 120;
      gap = 40;                          # between avatars
      side = {
        size = 68;
        opacity = 0.45;
        fill = colors.surface;
        initialSize = 26;
        shadow = { y = 8; blur = 20; color = { hex = colors.shadow; alpha = 0.40; }; };
      };
      switchMs = 250;
      pip = { size = 6; gap = 8; top = 34; };  # top: under the prompt line
    };
  };

  # The shell prompt `❯ ••••█` shared by the login and lock screens
  # (shell/login/Prompt.qml). Sizes in logical px, times in ms.
  prompt = {
    size = 18;                           # fonts.monospace
    height = 34;                         # the line's row
    glyph = "❯";                         # accentActive
    glyphGap = 12;                       # glyph -> first dot
    prefixGap = 10;                      # "leinad@coder" -> glyph (lock)
    dot = "•";
    dotSpacing = 4;
    cursor = {
      width = 10;
      height = 22;
      radius = 1;
      gap = 6;                           # after the last dot
      gapEmpty = 10;                     # after the glyph, nothing typed
    };
    blinkMs = 530;                       # on, then off
    solidAfterKeyMs = 500;               # solid while typing, blinks again after
    checkingHintDelayMs = 300;           # "Checking…" only if PAM is slower
    pulse = { ms = 900; min = 0.35; };   # cursor while checking
    shake = { ms = 360; keyframes = [ 0 (-10) 9 (-6) 3 0 ]; };
    wrongMs = 2000;                      # urgent cursor and hint, or until a key
    hint = { size = 12; height = 18; gap = 12; };
    width = { login = 280; lock = 380; };   # fixed: the line never re-centres
    gapAbove = { login = 26; lock = 64; };  # under the name / the date
  };

  # Both screens.
  surfaceFadeMs = 200;                   # content in/out on lock, unlock, login
  corner = {                             # keyboard layout (left), battery (right, lock)
    side = 32;
    bottom = 30;
    size = 12;                           # foregroundMuted
    gap = 8;                             # icon -> text
    keyboardIcon = 16;
    batteryIcon = 18;
    iconStroke = 1.6;
  };

  # Quickshell desktop shell (shell/, quickshell.nix writes these into
  # Theme.qml). Sizes are logical px.
  bar = {
    height = metrics.barHeight;          # also the exclusive zone
    fill = { hex = colors.background; alpha = 0.45; };
    # Downward-only shadow: a strip under the bar fading black 35% -> 0,
    # about CSS `0 8px 16px -8px rgba(0,0,0,.6)`. It reserves no space.
    shadow = {
      size = 12;
      color = { hex = colors.shadow; alpha = 0.35; };
    };
    paddingX = 14;
    gap = 18;                            # between right-side modules
    titleGap = 8;                        # workspaces -> window title
    workspace = {
      gap = 12;
      activeSize = 9;                    # dot
      size = 7;                          # square
      emptyOpacity = 0.75;
    };
    iconSize = 16;                       # status icons (volume, Wi-Fi, bell)
    iconGap = 6;                         # icon -> text
    battery = { width = 22; height = 11; radius = 3; border = 1.5; };
    badge = 6;                           # unread dot on the bell
    # On startup (and after a remap) the bar fades in, dropping into place.
    enter = { ms = 400; drop = 8; };
    # Highlight behind the module whose panel is open.
    pill = {
      height = 26;
      paddingX = 10;
      radius = metrics.radiusSmall;      # 7
    };
  };

  accent = {
    activePill = { hex = colors.accentActive; alpha = 0.22; };
  };

  popover = {
    fill = { hex = colors.surface; alpha = 0.80; };
    radius = {
      controlCentre = 16;
      notification = 14;
      osd = 24;
    };
    # Two layers: CSS `0 18px 44px rgba(0,0,0,.5), 0 2px 6px rgba(0,0,0,.3)`.
    shadow = [
      { y = 18; blur = 44; color = { hex = colors.shadow; alpha = 0.50; }; }
      { y = 2; blur = 6; color = { hex = colors.shadow; alpha = 0.30; }; }
    ];
    # Hyprland blurs only pixels more opaque than this. It must sit between
    # the darkest shadow (0.50) and the fill (0.80), or the shadow under a
    # popover gets blurred too and shows as a band below it.
    blurIgnoreAlpha = 0.6;
  };

  # Control centre: opens under the bar at the top right.
  controlCentre = {
    width = 380;
    top = 10;                            # gap below the bar
    right = 14;                          # gap to the screen edge
    padding = 16;
    gap = 14;                            # between sections
    tile = { height = 56; radius = 12; gap = 8; };
    slider = { track = 6; labelWidth = 100; valueWidth = 40; };
    row = { height = 36; radius = 9; };  # output devices, network list
    selected = { hex = colors.accentSoft; alpha = 0.70; };
    card = {                             # notification history entries
      radius = 10;
      fill = { hex = colors.background; alpha = 0.55; };
    };
    power = { width = 60; height = 44; radius = 10; };
    calendar = { cell = 30; today = 26; };  # row height, today's circle
  };

  # Notification popups: stacked top right under the bar, like the control
  # centre (radius: popover.radius.notification).
  notification = {
    width = 380;
    padding = 14;
    gap = 8;                             # between stacked popups
    iconSize = 32;
    urgentBorder = 1;                    # critical notifications' edge
  };

  # Volume OSD: a pill at the bottom centre (sizes in logical px).
  osd = {
    width = 260;
    height = 48;
    bottom = 56;                         # gap to the screen's bottom edge
    paddingX = 18;
    gap = 14;
    iconSize = 18;
    trackHeight = 5;
    labelWidth = 36;
    # Lighter than the popover shadow, as in the mockup:
    # CSS `0 10px 28px rgba(0,0,0,.45)`.
    shadow = [
      { y = 10; blur = 28; color = { hex = colors.shadow; alpha = 0.45; }; }
    ];
  };

  # Tsukimi wallpaper (wallpaper/): passed to the generator as one JSON file.
  # `keys` is the time-of-day table, interpolated linearly between hours:
  # sky top, sky at the horizon, the band along the horizon, star alpha,
  # moon height (fraction of the screen from the top) and moon alpha.
  # All blues; the only warm hint is the band at dawn and dusk.
  wallpaper = {
    deep = colors.deep;                  # ridges, deep water, shoreline
    moon = "#c9d4e0";                    # moon disc and stars
    moonShade = "#9fb3c8";               # mixed 40% into the disc
    halo = "#3d6a96";                    # glow around the moon
    glitter = colors.accentActive;       # tint of the moon's path on the water
    rake = colors.border;                # raked lines on the far water
    keys = [
      { hour = 0;   skyTop = "#05080d"; horizon = "#0f2136"; band = "#14304d"; stars = 1.00; moonHeight = 0.22; moonAlpha = 1.00; }
      { hour = 5;   skyTop = "#070c14"; horizon = "#14283f"; band = "#1b3b60"; stars = 0.70; moonHeight = 0.30; moonAlpha = 0.95; }
      { hour = 6.5; skyTop = "#0b1828"; horizon = "#2a4a6c"; band = "#6a5a6a"; stars = 0.10; moonHeight = 0.40; moonAlpha = 0.55; }
      { hour = 9;   skyTop = "#13304d"; horizon = "#35587a"; band = "#4d6d8e"; stars = 0.00; moonHeight = 0.46; moonAlpha = 0.25; }
      { hour = 13;  skyTop = "#16365a"; horizon = "#3c6184"; band = "#5679a0"; stars = 0.00; moonHeight = 0.46; moonAlpha = 0.18; }
      { hour = 17;  skyTop = "#11294a"; horizon = "#2e4c70"; band = "#4a5a78"; stars = 0.00; moonHeight = 0.42; moonAlpha = 0.30; }
      { hour = 19;  skyTop = "#0a1424"; horizon = "#1f3753"; band = "#5b4a5e"; stars = 0.15; moonHeight = 0.34; moonAlpha = 0.80; }
      { hour = 21;  skyTop = "#06090f"; horizon = "#11243a"; band = "#183552"; stars = 0.85; moonHeight = 0.26; moonAlpha = 1.00; }
      { hour = 24;  skyTop = "#05080d"; horizon = "#0f2136"; band = "#14304d"; stars = 1.00; moonHeight = 0.22; moonAlpha = 1.00; }
    ];
  };

  fonts = {
    interface = "Noto Sans";
    monospace = "JetBrainsMono Nerd Font";
    size = {
      small = 10;
      normal = 11;
      bar = 13;
    };
  };

  icons = {
    theme = "Papirus-Dark";
    distro = "";
  };
}
