# Screenshot test for the desktop: boots the real system modules in a VM
# (1920x1080 virtio-gpu output), logs straight into the user's Hyprland
# session, drives the Quickshell shell over IPC and captures each state with
# grim inside the session:
#
#   idle            bar only
#   control-centre  `qs ipc call controlCentre open`
#   osd             `qs ipc call osd hold`
#   lock            `loginctl lock-session` (hypridle -> shell/lock.qml)
#
# record = false compares each shot against baselines/<state>.png
# (common.nix: ImageMagick `compare -metric AE`, masking what changes between
# runs); the build fails if more than maxDiffPixels differ. record = true
# only captures; see update-baselines.sh. Shots, masked copies and diff
# images land in $out.
{ pkgs, systemModules, specialArgs, username, record }:

let
  common = import ./common.nix { inherit pkgs; };

  states = [ "idle" "control-centre" "osd" "lock" ];

  # Things that change between runs: the bar's clock; on the lock screen the
  # big clock, the blinking prompt cursor and the battery corner.
  barClock = "rectangle 1680,0 1919,37";
  masks = {
    idle = [ barClock ];
    control-centre = [ barClock ];
    osd = [ barClock ];
    lock = [
      "rectangle 660,270 1260,395"
      "rectangle 915,480 965,530"
      "rectangle 1680,1030 1919,1079"
    ];
  };
in
pkgs.testers.runNixOSTest {
  name = if record then "desktop-visual-screenshots" else "desktop-visual";

  node.specialArgs = specialArgs;
  # The system modules set nixpkgs.overlays, so nodes build their own pkgs.
  node.pkgsReadOnly = false;

  nodes.coder = { config, ... }: {
    imports = systemModules ++ [ common.vmModule ];

    # Autologin straight into the user's session instead of the greeter,
    # once Home Manager has written the user's config.
    services.greetd.settings.initial_session = {
      user = username;
      command = "${config.programs.hyprland.package}/bin/Hyprland";
    };
    systemd.services.greetd = {
      wants = [ "home-manager-${username}.service" ];
      after = [ "home-manager-${username}.service" ];
    };
  };

  testScript = ''
    ${common.comparePython}

    states = ${builtins.toJSON states}
    record = ${if record then "True" else "False"}

    coder.start()
    coder.wait_for_unit("multi-user.target")

    uid = coder.succeed("id -u ${username}").strip()
    runtime = f"/run/user/{uid}"

    with subtest("Hyprland and the shell start"):
        coder.wait_until_succeeds(f"ls {runtime}/hypr/*/.socket.sock", timeout=300)
        # hyprctl needs the instance signature (the socket's directory name).
        signature = coder.succeed(
            f"basename $(dirname $(ls {runtime}/hypr/*/.socket.sock | head -1))"
        ).strip()
        wayland = coder.wait_until_succeeds(
            f"ls {runtime} | grep -E '^wayland-[0-9]+$' | head -1", timeout=60
        ).strip()
        as_user = (
            f"runuser -u ${username} -- env XDG_RUNTIME_DIR={runtime} "
            f"WAYLAND_DISPLAY={wayland} HYPRLAND_INSTANCE_SIGNATURE={signature} "
        )
        qs_bin = as_user + "/etc/profiles/per-user/${username}/bin/qs "
        qs = qs_bin + "ipc call "
        coder.wait_until_succeeds(
            qs_bin + "ipc show | grep -q controlCentre",
            timeout=120,
        )
        # Let UPower, PipeWire and NetworkManager settle into the bar.
        time.sleep(10)

    coder.succeed("mkdir -p /tmp/shots && chmod 777 /tmp/shots")

    def shot(name):
        coder.succeed(as_user + f"grim /tmp/shots/{name}.png")

    def popover_layers():
        return int(coder.succeed(
            as_user + "hyprctl layers | grep -c quickshell-popover || true"
        ).strip() or 0)

    # Wait for a popover layer to map, then for Hyprland's 400 ms fade-in.
    def wait_for_popover():
        retry(lambda _: popover_layers() > 0, timeout=10)
        time.sleep(1)

    with subtest("Capture states"):
        coder.succeed(qs + "notifications clear")
        time.sleep(1)
        shot("idle")

        coder.succeed(qs + "controlCentre open")
        wait_for_popover()
        shot("control-centre")
        coder.succeed(qs + "controlCentre close")
        coder.succeed(qs + "notifications clear")
        time.sleep(1)

        # `hold` keeps the OSD up (it normally hides after 1.2 s).
        coder.succeed(qs + "osd hold")
        wait_for_popover()
        shot("osd")
        coder.succeed(qs + "osd hide")
        time.sleep(1)

        # Lock as hypridle would (logind Lock -> lock_cmd -> lock-screen),
        # wait until the compositor has confirmed the lock (before that the
        # desktop is still on screen, and its wallpaper would satisfy the
        # wallpaper probe), then for the wallpaper and the 200 ms fade-in.
        session = coder.succeed(
            "loginctl list-sessions --no-legend | awk '$3 == \"${username}\" && $4 == \"seat0\" { print $1; exit }'"
        ).strip()
        coder.succeed(as_user + f"loginctl lock-session {session}")
        lock_pid = coder.wait_until_succeeds(
            "pgrep -n -f 'quickshell.*lock\\.qml'", timeout=30
        ).strip()
        coder.wait_until_succeeds(
            qs_bin + f"ipc --pid {lock_pid} call lock locked | grep -qx true",
            timeout=30,
        )
        wait_for_wallpaper(coder, as_user)
        shot("lock")

    coder.copy_from_vm("/tmp/shots", "")

    if not record:
        compare_shots(
            os.environ["out"] + "/shots",
            os.environ["out"],
            ${builtins.toJSON states},
            ${builtins.toJSON masks},
        )
  '';
}
