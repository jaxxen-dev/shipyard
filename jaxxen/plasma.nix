/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  config,
  lib,
  font,
  terminal,
  ...
}:
{
  # ~/.config starts empty every boot, so plasma-manager's login scripts have to run again
  home.activation.plasmaManagerRerun = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run rm -f ${config.xdg.dataHome}/plasma-manager/last_run_*
  '';
  # Plasma draws Breeze's cursor; without this, apps would pick up home.pointerCursor's Bibata
  xdg.configFile."plasma-workspace/env/cursor.sh".text = ''
    export XCURSOR_THEME=breeze_cursors XCURSOR_SIZE=24
  '';
  programs.plasma = {
    enable = true;
    workspace = {
      wallpaperPlainColor = "0,0,0";
      splashScreen.theme = "None";
    };
    kscreenlocker.appearance.wallpaperPlainColor = "0,0,0";
    # Plasma's default panel, without the tray's Clipboard: listing it as known keeps the tray from
    # adding it back, as it does with every entry that's on by default and not known yet
    panels = [
      {
        floating = true;
        widgets = [
          "org.kde.plasma.kickoff"
          "org.kde.plasma.pager"
          "org.kde.plasma.icontasks"
          "org.kde.plasma.marginsseparator"
          {
            name = "org.kde.plasma.systemtray";
            extraConfig = ''
              (tray) => {
                const clipboard = "org.kde.plasma.clipboard";
                const list = (value) => [].concat(value).join(",").split(",").filter((item) => item !== "");
                tray.currentConfigGroup = ["General"];
                tray.writeConfig("extraItems", list(tray.readConfig("extraItems", [])).filter((item) => item !== clipboard));
                tray.writeConfig("knownItems", [...new Set([...list(tray.readConfig("knownItems", [])), clipboard])]);
              }
            '';
          }
          "org.kde.plasma.digitalclock"
          "org.kde.plasma.showdesktop"
        ];
      }
    ];
    fonts = {
      general = {
        inherit (font.serif) family;
        pointSize = 10;
      };
      fixedWidth = {
        inherit (font.mono) family;
        pointSize = font.mono.size;
      };
    };
    hotkeys.commands = {
      terminal = {
        name = "Terminal";
        key = "Meta+Return";
        inherit (terminal) command;
      };
      bluetooth = {
        name = "Toggle Bluetooth";
        key = "Meta+Alt+B";
        command = "bt";
      };
    };
    configFile = {
      kdeglobals = {
        KDE.AutomaticLookAndFeel = true;
        "KDE Action Restrictions".ghns = false;
      };
      baloofilerc."Basic Settings"."Indexing-Enabled" = false;
      kwalletrc.Wallet = {
        Enabled = false;
        "First Use" = false;
      };
      knighttimerc.Location = {
        Automatic = false;
        Latitude = config.services.darkman.settings.lat;
        Longitude = config.services.darkman.settings.lng;
      };
    };
  };
}
