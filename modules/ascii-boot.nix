# Boot animation and login screen, both drawn from the desktop's ASCII wallpaper.
# Plymouth pops the characters back in, in stuttering bursts, while the machine
# boots (ascii-power's shutdown dissolve played backwards). LightDM's mini greeter then shows
# the finished image with a small password box on top.
# The images are made from the current desktop by `ascii-boot`
# (configs/lock/ascii-boot.sh), which ascii-power runs during the dissolve, and
# kept in /var/lib/ascii-boot. A plain `reboot` reuses the last set.
# Neither host has an encrypted disk; this theme draws no passphrase prompt.
# The greeter's font is set in the greeter config below. Theme Studio no
# longer manages the login screen (its refactor removed the NixOS module); the
# font file stays in /var/lib/ascii-boot/font, a folder of the system fontconfig.
# (Plymouth plays images and draws no text.)

{ pkgs, lib, ... }:

let
  dir = "/var/lib/ascii-boot";

  theme = pkgs.runCommand "plymouth-theme-ascii" { } ''
    d=$out/share/plymouth/themes/ascii
    mkdir -p $d
    cp ${./ascii-boot.script} $d/ascii.script
    cat > $d/ascii.plymouth <<EOF
    [Plymouth Theme]
    Name=ascii
    Description=The ASCII wallpaper popping back in
    ModuleName=script

    [script]
    ImageDir=${dir}
    ScriptFile=$d/ascii.script
    EOF
  '';

  # Greeter background until ascii-boot has run once
  black = pkgs.runCommand "black.png" {
    nativeBuildInputs = [ (pkgs.python3.withPackages (ps: [ ps.pillow ])) ];
  } ''python3 -c "from PIL import Image; Image.new('RGB', (1, 1)).save('$out', 'PNG')"'';
in
{
  boot.plymouth = {
    enable = true;
    theme = "ascii";
    themePackages = [ theme ];
  };

  # Written by niko's session (ascii-boot), read by plymouthd and lightdm.
  # font/ holds the greeter's font file.
  systemd.tmpfiles.rules = [
    "d ${dir} 0755 niko users -"
    "C ${dir}/greeter.png - - - - ${black}"
    "d ${dir}/font 0755 niko users -"
  ];

  # The greeter runs as lightdm and never sees the user's fonts: the font
  # file is in a folder of the system fontconfig.
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <dir>${dir}/font</dir>
    </fontconfig>
  '';

  services.displayManager.defaultSession = "none+i3";
  services.xserver.displayManager.lightdm = {
    background = "${dir}/greeter.png";
    greeters.mini = {
      enable = true;
      user = "niko";
    };
  };

  # Minimal greeter: the finished image (centred and unscaled, like the
  # desktop) and a password box, black like the gaps between the characters.
  # Super+s / Super+r shut down / reboot from it. It has no session picker and
  # always starts the default session. The whole file replaces the mini
  # greeter module's own file (as Theme Studio's module did), with the font
  # that font-switch last wrote there.
  environment.etc."lightdm/lightdm-mini-greeter.conf".text = lib.mkForce (
    builtins.replaceStrings [ "@FONT@" "@SIZE@" ] [ "JetBrainsMono Nerd Font Mono" "14pt" ] ''
      [greeter]
      user = niko
      show-password-label = false
      invalid-password-text = wrong password
      show-input-cursor = true
      password-alignment = center
      password-input-width = 24
      show-image-on-all-monitors = true

      [greeter-hotkeys]
      mod-key = meta
      shutdown-key = s
      restart-key = r
      hibernate-key = h
      suspend-key = u

      [greeter-theme]
      font = "@FONT@"
      font-size = @SIZE@
      font-weight = normal
      font-style = normal
      text-color = "#cccccc"
      error-color = "#ff6b7f"
      background-image = "${dir}/greeter.png"
      background-color = "#000000"
      window-color = "#000000"
      border-color = "#000000"
      border-width = 0px
      layout-space = 20
      password-color = "#cccccc"
      password-background-color = "#000000"
      password-border-color = "#555555"
      password-border-width = 1px
      password-border-radius = 0
    ''
  );
}
