# Draws the Tsukimi wallpaper (wallpaper/) every 15 minutes and once at boot,
# before the login screen starts. A system service, not a user one: the login
# screen runs as `greeter` before anyone logs in, so the picture lives in
# /var/cache/tsukimi, readable by everyone.
#
# A fixed system user instead of DynamicUser: with DynamicUser, systemd puts
# CacheDirectory under /var/cache/private (mode 0700), which no reader could
# get into.
{ pkgs, ... }:

let
  tsukimi = import ../wallpaper { inherit pkgs; };
in
{
  users.users.tsukimi = {
    isSystemUser = true;
    group = "tsukimi";
    description = "Tsukimi wallpaper generator";
  };
  users.groups.tsukimi = { };

  environment.systemPackages = [ tsukimi.package ];

  systemd.services.tsukimi = {
    description = "Draw the Tsukimi wallpaper for the current time";

    # At boot, so the picture is there before the login screen.
    before = [ "greetd.service" ];
    wantedBy = [ "greetd.service" ];

    # The generator writes current.png.tmp and renames it over current.png.
    # scriptArgs (empty: now) lets the screenshot test pin a date and time.
    script = ''
      exec ${tsukimi.package}/bin/tsukimi ${tsukimi.path} \
        ${toString tsukimi.width} ${toString tsukimi.height} "$@"
    '';

    serviceConfig = {
      Type = "oneshot";
      User = "tsukimi";
      Group = "tsukimi";
      CacheDirectory = "tsukimi";
      CacheDirectoryMode = "0755";
      UMask = "0022";

      # Background work: never in the way of the desktop.
      Nice = 19;
      IOSchedulingClass = "idle";
      MemoryMax = "1G";

      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      PrivateNetwork = true;
      NoNewPrivileges = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictAddressFamilies = "none";
      LockPersonality = true;
    };
  };

  systemd.timers.tsukimi = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*:0/15";
      Persistent = true;
    };
  };
}
