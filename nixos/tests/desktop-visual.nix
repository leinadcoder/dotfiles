# Screenshot test for the desktop: boots the real system modules in a VM
# (1920x1080 virtio-gpu output), logs straight into the user's Hyprland
# session, drives the Quickshell shell over IPC and captures each state with
# grim inside the session:
#
#   idle            bar only
#   control-centre  `qs ipc call controlCentre open`
#   osd             `qs ipc call osd hold`
#
# record = false compares each shot against baselines/<state>.png with
# ImageMagick (`compare -metric AE`), masking the clock; the build fails if
# more than `maxDiffPixels` differ. record = true only captures; see
# update-baselines.sh. Shots, masked copies and diff images land in $out.
{ pkgs, systemModules, specialArgs, username, record }:

let
  baselines = ./baselines;
  hasBaselines = builtins.pathExists baselines;
  magick = "${pkgs.imagemagick}/bin/magick";

  states = [ "idle" "control-centre" "osd" ];

  # The clock (right end of the bar) changes between runs.
  masks = [ "rectangle 1680,0 1919,37" ];
  # Rendering in the VM is deterministic (0 pixels differ between runs). The
  # theme is dark, so subtle changes move pixels by only ~2/255: keep the
  # per-pixel tolerance at ~1.3/255, enough for a rounding step on another CPU.
  fuzz = "0.5%";
  maxDiffPixels = 2000;   # ~0.1% of 1920x1080
in
pkgs.testers.runNixOSTest {
  name = if record then "desktop-visual-screenshots" else "desktop-visual";

  node.specialArgs = specialArgs;
  # The system modules set nixpkgs.overlays, so nodes build their own pkgs.
  node.pkgsReadOnly = false;

  nodes.coder = { config, pkgs, ... }: {
    imports = systemModules;

    virtualisation = {
      memorySize = 4096;
      cores = 4;
      qemu.options = [
        "-vga none"
        "-device virtio-gpu-pci,xres=1920,yres=1080"
        # Fixed date, so the control centre's calendar shows the same month
        # and "today" on every run (the clock itself is masked).
        "-rtc base=2026-01-15T10:00:00,clock=vm"
      ];
    };
    services.timesyncd.enable = false;

    # The Tsukimi wallpaper follows the clock: draw it once for a fixed time
    # (the VM's 10:00 UTC is 05:00 in America/Cancun) and keep the timer from
    # redrawing it mid-test.
    systemd.services.tsukimi.scriptArgs = "2026-01-15 05:00";
    systemd.timers.tsukimi.enable = false;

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

    environment.systemPackages = [ pkgs.grim ];
  };

  testScript = ''
    import os
    import subprocess
    import time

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
        qs = as_user + "/etc/profiles/per-user/${username}/bin/qs ipc call "
        coder.wait_until_succeeds(
            as_user + "/etc/profiles/per-user/${username}/bin/qs ipc show | grep -q controlCentre",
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

    coder.copy_from_vm("/tmp/shots", "")

    if not record:
        out = os.environ["out"]
        baselines = "${if hasBaselines then "${baselines}" else ""}"
        failures = []

        for name in states:
            shot_png = f"{out}/shots/{name}.png"
            base_png = f"{baselines}/{name}.png"
            if not baselines or not os.path.exists(base_png):
                failures.append(f"{name}: no baseline (run tests/update-baselines.sh)")
                continue

            masked = []
            for src, tag in ((shot_png, "shot"), (base_png, "baseline")):
                dst = f"{out}/{name}-{tag}-masked.png"
                draw = []
                for m in ${builtins.toJSON masks}:
                    draw += ["-draw", m]
                subprocess.run(["${magick}", src, "-fill", "black", *draw, dst], check=True)
                masked.append(dst)

            result = subprocess.run(
                ["${magick}", "compare", "-metric", "AE", "-fuzz", "${fuzz}",
                 masked[0], masked[1], f"{out}/{name}-diff.png"],
                capture_output=True, text=True,
            )
            if result.returncode > 1:
                failures.append(f"{name}: compare failed: {result.stderr.strip()}")
                continue
            pixels = float(result.stderr.split()[0])
            print(f"{name}: {pixels:.0f} pixels differ (limit ${toString maxDiffPixels})")
            if pixels > ${toString maxDiffPixels}:
                failures.append(f"{name}: {pixels:.0f} pixels differ (see {name}-diff.png)")

        if failures:
            raise Exception("Desktop looks different from the baselines:\n" + "\n".join(failures))
  '';
}
