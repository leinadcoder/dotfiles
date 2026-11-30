# Night light through hyprsunset, shared by the keybinds (keybindings.nix)
# and the control centre tile (quickshell.nix).
#
# "Off" first resets the temperature to hyprsunset's default and then applies
# the identity matrix: `identity` alone leaves the stored temperature at the
# warm value, so `hyprctl hyprsunset temperature` would still report it and
# the tile couldn't tell night light is off.
{ pkgs }:

let
  hyprctl = "${pkgs.hyprland}/bin/hyprctl";
  warm = 3500;      # night light on
  neutral = 6000;   # hyprsunset's default; reported while off
in
{
  inherit warm neutral;

  on = pkgs.writeShellScript "night-light-on" ''
    ${hyprctl} hyprsunset temperature ${toString warm}
  '';

  off = pkgs.writeShellScript "night-light-off" ''
    ${hyprctl} hyprsunset temperature ${toString neutral} >/dev/null
    ${hyprctl} hyprsunset identity
  '';
}
