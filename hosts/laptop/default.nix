# System settings that only apply to the laptop.
{ lib, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  # Laptop panel is wired to the Intel iGPU. Intel renders the desktop and
  # NVIDIA powers off until an app asks for it: `nvidia-offload <app>`.
  hardware.nvidia = {
    powerManagement.enable = true;
    powerManagement.finegrained = true; # powers NVIDIA off when idle
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # Boot menu entry that renders everything on NVIDIA, for gaming, external
  # monitors, or as a fallback if offload misbehaves
  specialisation.nvidia-sync.configuration.hardware.nvidia = {
    powerManagement.finegrained = lib.mkForce false;
    prime.offload.enable = lib.mkForce false;
    prime.offload.enableOffloadCmd = lib.mkForce false;
    prime.sync.enable = lib.mkForce true;
  };

  # Load the panel's driver in the initrd, so the boot animation has a screen
  # to draw on from the start
  boot.initrd.kernelModules = [ "i915" ];

  # HiDPI panel: 1.5x X DPI
  services.xserver.dpi = 144;

  # HiDPI panel: scale Java (android-studio, etc.) UIs up
  environment.sessionVariables._JAVA_OPTIONS = "-Dsun.java2d.uiScale=2";
}
