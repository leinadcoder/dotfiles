# Screenshot test for the login screen: boots the real system modules in a VM
# with no autologin, so greetd shows the Quickshell greeter (shell/greeter.qml
# inside the greeter's own Hyprland), and captures it with grim as the
# greeter user:
#
#   greeter-waiting  as it comes up
#   greeter-wrong    after a wrong password (the prompt's urgent state)
#
# Compared like desktop-visual.nix (common.nix); record = true only captures.
{ pkgs, systemModules, specialArgs, record }:

let
  common = import ./common.nix { inherit pkgs; };

  states = [ "greeter-waiting" "greeter-wrong" ];

  # The date and time at the top, and the blinking cursor while waiting.
  clock = "rectangle 760,20 1160,56";
  masks = {
    greeter-waiting = [ clock "rectangle 830,530 870,575" ];
    greeter-wrong = [ clock ];
  };
in
pkgs.testers.runNixOSTest {
  name = if record then "greeter-visual-screenshots" else "greeter-visual";

  node.specialArgs = specialArgs;
  node.pkgsReadOnly = false;

  nodes.coder = {
    imports = systemModules ++ [ common.vmModule ];
  };

  testScript = ''
    ${common.comparePython}

    record = ${if record then "True" else "False"}

    coder.start()
    coder.wait_for_unit("multi-user.target")

    uid = coder.succeed("id -u greeter").strip()
    runtime = f"/run/user/{uid}"

    with subtest("The greeter starts"):
        coder.wait_until_succeeds(f"ls {runtime}/hypr/*/.socket.sock", timeout=300)
        signature = coder.succeed(
            f"basename $(dirname $(ls {runtime}/hypr/*/.socket.sock | head -1))"
        ).strip()
        wayland = coder.wait_until_succeeds(
            f"ls {runtime} | grep -E '^wayland-[0-9]+$' | head -1", timeout=60
        ).strip()
        as_greeter = (
            f"runuser -u greeter -- env XDG_RUNTIME_DIR={runtime} "
            f"WAYLAND_DISPLAY={wayland} HYPRLAND_INSTANCE_SIGNATURE={signature} "
        )
        coder.wait_until_succeeds("pgrep -u greeter -f 'quickshell.*greeter\\.qml'", timeout=120)

    coder.succeed("mkdir -p /tmp/shots && chmod 777 /tmp/shots")

    with subtest("The wallpaper is up"):
        wait_for_wallpaper(coder, as_greeter)

    def shot(name):
        coder.succeed(as_greeter + f"grim /tmp/shots/{name}.png")

    with subtest("Capture states"):
        shot("greeter-waiting")

        # A wrong password: greetd logs the PAM failure when it answers; the
        # prompt then shakes (360 ms) and stays urgent for 2 s.
        # Poll every 0.1 s (wait_until_succeeds waits 1 s between tries).
        coder.send_chars("wrong-password\n")
        deadline = time.time() + 30
        while coder.execute("journalctl -u greetd --no-pager -q -g 'pam_authenticate: AUTH_ERR'")[0] != 0:
            if time.time() > deadline:
                raise Exception("greetd never rejected the wrong password")
            time.sleep(0.1)
        time.sleep(0.6)
        shot("greeter-wrong")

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
