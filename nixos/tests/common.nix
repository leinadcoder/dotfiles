# Shared by the screenshot tests (desktop-visual.nix, greeter-visual.nix,
# tsukimi.nix): the VM's display and pinned clock, and the ImageMagick
# comparison against tests/baselines/.
{ pkgs }:

rec {
  magick = "${pkgs.imagemagick}/bin/magick";
  baselines = ./baselines;

  # Rendering in the VM is deterministic (0 pixels differ between runs). The
  # theme is dark, so subtle changes move pixels by only ~2/255: keep the
  # per-pixel tolerance at ~1.3/255, enough for a rounding step on another CPU.
  fuzz = "0.5%";
  maxDiffPixels = 2000;   # ~0.1% of 1920x1080

  # One 1920x1080 output and a fixed date (2026-01-15 10:00 UTC, 05:00 in
  # America/Cancun), so the calendar and the wallpaper are the same every run.
  vmModule = { pkgs, ... }: {
    virtualisation = {
      memorySize = 4096;
      cores = 4;
      qemu.options = [
        "-vga none"
        "-device virtio-gpu-pci,xres=1920,yres=1080"
        "-rtc base=2026-01-15T10:00:00,clock=vm"
      ];
    };
    services.timesyncd.enable = false;

    # The Tsukimi wallpaper follows the clock: draw it once for the fixed
    # time and keep the timer from redrawing (renaming) it mid-test.
    systemd.services.tsukimi.scriptArgs = "2026-01-15 05:00";
    systemd.timers.tsukimi.enable = false;

    environment.systemPackages = [ pkgs.grim ];
  };

  # Python for a test script.
  #
  # wait_for_wallpaper(machine, as_cmd): the login and lock screens show the
  # plain deep colour until the 3840x2160 wallpaper has decoded, which is
  # slow in a busy VM. Polls the horizon glow at (960, 700) with grim (run
  # through `as_cmd`, the session's env) until it is bluer than the deep
  # colour and its dims (blue <= 16; the wallpaper gives 33-43), then waits
  # for the content to fade in and the avatar to load.
  #
  # compare_shots(shots_dir, out, states, masks)
  # blacks out each state's masks (ImageMagick -draw rectangles) in the shot
  # and its baseline, counts differing pixels (`compare -metric AE` with
  # fuzz) and raises if any state is over maxDiffPixels or has no baseline.
  # Masked copies and diff images are written to `out`.
  comparePython = ''
    import os
    import subprocess
    import time

    def wait_for_wallpaper(machine, as_cmd):
        probe = "/tmp/wallpaper-probe.ppm"

        def up(_):
            machine.succeed(as_cmd + f"grim -g '960,700 1x1' -t ppm {probe}")
            blue = int(machine.succeed(f"tail -c 1 {probe} | od -An -tu1").strip())
            return blue > 24

        retry(up, timeout=60)
        time.sleep(2)

    def compare_shots(shots_dir, out, states, masks):
        baselines = "${baselines}"
        failures = []
        for name in states:
            shot_png = f"{shots_dir}/{name}.png"
            base_png = f"{baselines}/{name}.png"
            if not os.path.exists(base_png):
                failures.append(f"{name}: no baseline (run tests/update-baselines.sh)")
                continue

            masked = []
            for src, tag in ((shot_png, "shot"), (base_png, "baseline")):
                dst = f"{out}/{name}-{tag}-masked.png"
                draw = []
                for m in masks.get(name, []):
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
            raise Exception("Screens look different from the baselines:\n" + "\n".join(failures))
  '';
}
