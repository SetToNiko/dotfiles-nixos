# home-manager settings that only apply to the laptop.
# Per-host dotfile fragments live in configs/hosts/laptop (linked to ~/.config/host).
{ pkgs, ... }:

let
  # Internal panel: 60 Hz on battery, 240 Hz on AC. Reacts to power events and
  # only touches the display when the rate actually has to change.
  panelRefresh = pkgs.writeShellApplication {
    name = "panel-refresh";
    runtimeInputs = with pkgs; [
      coreutils
      gawk
      systemd # udevadm
      xrandr
    ];
    text = ''
      last=""

      apply() {
        local rate=60 output
        if [ "$(cat /sys/class/power_supply/ADP0/online)" = 1 ]; then
          rate=240
        fi
        [ "$rate" != "$last" ] || return 0

        # The output's name differs between offload and sync
        output=$(xrandr --query | awk '/^eDP[^ ]* connected/ { print $1; exit }')
        [ -n "$output" ] || return 0
        xrandr --output "$output" --mode 2560x1600 --rate "$rate" && last=$rate
      }

      # udevadm's startup banner triggers the first apply, once it is listening
      udevadm monitor --udev --subsystem-match=power_supply |
        while read -r _; do
          apply || true
        done
    '';
  };
in
{
  systemd.user.services.panel-refresh = {
    Unit = {
      Description = "Match the laptop panel's refresh rate to the power source";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${panelRefresh}/bin/panel-refresh";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
