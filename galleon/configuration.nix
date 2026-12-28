/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  config,
  pkgs,
  ...
}:
{
  imports = [ ../common.nix ];
  networking.hostName = "galleon";
  boot.initrd.kernelModules = [
    "nvidia"
    "nvidia_drm"
    "nvidia_modeset"
    "nvidia_uvm"
  ];
  hardware = {
    nvidia = {
      open = true;
      modesetting.enable = true;
      powerManagement.enable = true;
      package = config.boot.kernelPackages.nvidiaPackages.latest;
    };
    graphics.extraPackages = [ pkgs.nvidia-vaapi-driver ];
  };
  # powerManagement.cpuFreqGovernor = "performance";
  services = {
    udev.extraRules = ''
      KERNEL=="nvidia_uvm", GROUP="jaxxen", MODE="0660"
      SUBSYSTEM=="drm", DRIVERS=="nvidia", TAG+="master-of-seat"
    '';
    xserver.videoDrivers = [ "nvidia" ];
  };
  home-manager.users.jaxxen.monitors = [
    {
      output = "DP-1";
      mode = "2560x1440@165";
      alternate = {
        mode = "2560x1440@60";
        hdr = true;
      };
    }
  ];
}
