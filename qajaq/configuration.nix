/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  imports = [ ../common.nix ];
  networking.hostName = "qajaq";
  services.thermald.enable = true;
  environment.persistence."/persist".directories = [ "/etc/NetworkManager/system-connections" ];
  home-manager.users.jaxxen.monitors = [
    {
      output = "eDP-1";
      mode = "1920x1080@60";
    }
    {
      output = "HDMI-A-1";
      mode = "2560x1440@165";
      alternate = {
        mode = "2560x1440@60";
        hdr = true;
      };
    }
  ];
}
