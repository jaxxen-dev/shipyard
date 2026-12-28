/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  config,
  lib,
  pkgs,
  ...
}:
let
  home = config.home.homeDirectory;
  zsh = import ./zsh.nix {
    inherit pkgs;
  };
  utils = import ./utils.nix {
    inherit pkgs;
  };
  terminal = {
    name = "wezterm";
    command = "${pkgs.wezterm}/bin/wezterm -e";
  };
  font = {
    mono = {
      family = "Maple Mono NF";
      size = 12;
      package = pkgs.maple-mono.NF-unhinted; # if resolution >= 1440p, use NF-unhinted, else use NF
    };
    serif = {
      family = "Literata";
      size = 14;
      package = pkgs.literata;
    };
  };
in {
  imports = [
    ./hyprland.nix
    ./monitors.nix
    ./plasma.nix
  ];
  _module.args = { inherit font terminal; };
  home = {
    stateVersion = "26.05";
    file = {
      ".profile".text = ". ${config.home.profileDirectory}/etc/profile.d/hm-session-vars.sh";
      ".config/git/allowed_signers".text = ''${config.programs.git.settings.user.email} namespaces="git" ${lib.fileContents ./id_ed25519_sk.pub}'';
    };
    sessionVariables = {
      NIXOS_OZONE_WL = "1";
      PIPEWIRE_LATENCY = "96/48000";
      SOPS_AGE_KEY = "AGE-PLUGIN-FIDO2-RK-1PE25CT"; # not a leak: a constant that selects age-plugin-fido2-rk, not a secret
      WINE_FULLSCREEN_FSR = "1";
    };
    pointerCursor = {
      enable = true;
      name = "Bibata-Modern-Ice";
      size = 12;
      gtk.enable = true;
      x11.enable = true;
      package = pkgs.bibata-cursors;
    };
    packages = with pkgs; [
      font.mono.package
      font.serif.package
      (writeShellApplication {
        name = "bt";
        runtimeInputs = [
          bluez
          libnotify
          util-linux
        ];
        text = ''
          if bluetoothctl show | grep -q "Powered: yes"; then
            bluetoothctl power off >/dev/null
            rfkill block bluetooth
            notify-send -a Bluetooth "Bluetooth is off"
            exit
          fi
          rfkill unblock bluetooth
          for _ in 1 2 3 4 5 6; do
            if bluetoothctl power on >/dev/null 2>&1; then
              notify-send -a Bluetooth "Bluetooth is on"
              exit
            fi
            sleep 0.5
          done
          notify-send -a Bluetooth -u critical "Bluetooth didn't turn on"
          exit 1
        '';
      })
      epic-games-launcher
      google-chrome
      libreoffice
      mullvad-browser
      playerctl
      quickemu
      reticle
      reticle-editor
      signal-desktop
      trash-cli
      wiremix
      wl-clipboard-rs
    ] ++ zsh.packages ++ utils;
  };
  news.display = "silent";
  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      monospace = [ font.mono.family ];
      sansSerif = [ font.serif.family ];
      serif = [ font.serif.family ];
    };
  };
  programs = {
    bat.enable = true;
    bottom.enable = true;
    delta = {
      enable = true;
      enableGitIntegration = true;
    };
    eza = {
      enable = true;
      enableZshIntegration = true;
    };
    fd.enable = true;
    gh.enable = true;
    git = {
      enable = true;
      settings = {
        init.defaultBranch = "main";
        core.editor = "nvim";
        pull.rebase = true;
        push.autoSetupRemote = true;
        user = {
          name = "Jaxxen";
          email = "git@jaxxen.dev";
        };
        gpg.format = "ssh";
        gpg.ssh.allowedSignersFile = "${home}/.config/git/allowed_signers";
        tag.gpgsign = true;
      };
      ignores = [
        "secrets/**/*.yaml.dec"
        "*.swp"
        "result"
        ".direnv"
        "**/.DS_Store"
      ];
      signing = {
        key = "${home}/.ssh/id_ed25519_sk";
        signByDefault = true;
      };
    };
    imv = {
      enable = true;
      settings.binds = {
        r = "rotate by 90";
        R = "rotate by -90";
        z = "reset";
      };
    };
    jq.enable = true;
    librewolf = {
      enable = true;
      profiles.${config.home.username} = {
        settings = {
          "privacy.resistFingerprinting" = false;
          "privacy.fingerprintingProtection" = true;
          "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme";
          "browser.toolbars.bookmarks.visibility" = "never";
          "widget.use-xdg-desktop-portal.file-picker" = 1;
          "widget.use-xdg-desktop-portal.settings" = 1;
        };
      };
    };
    mpv = {
      enable = true;
      config = {
        prefetch-playlist = "yes";
        loop-playlist = "inf";
      };
    };
    nixvim = {
      enable = true;
      defaultEditor = true;
      imports = [ ./nixvim.nix ];
    };
    prismlauncher = {
      enable = true;
      settings = {
        ApplicationTheme = "system";
        AutoCloseConsole = false;
        AutomaticJavaDownload = false;
        AutomaticJavaSwitch = true;
        BackgroundCat = "rory-flat";
        CatFit = "fit";
        CatOpacity = 100;
        CloseAfterLaunch = true;
        ConfigVersion = 1.3;
        ConsoleMaxLines = 1000;
        ConsoleOverflowStop = true;
        EnableFeralGamemode = true;
        FallbackMRBlockedMods = 2;
        IconTheme = "pe_light";
        IgnoreJavaCompatibility = false;
        IgnoreJavaWizard = true;
        JavaPath = "${pkgs.openjdk}/bin/java";
        Language = "en_US";
        LaunchMaximized = false;
        LowMemWarning = true;
        MaxMemAlloc = 8192;
        MinMemAlloc = 4096;
        MinecraftWinHeight = 1440;
        MinecraftWinWidth = 2560;
        QuitAfterGameStop = true;
        ShowConsole = false;
        ShowConsoleOnError = true;
        UseNativeGLFW = false;
        UseNativeOpenAL = false;
        UseZink = true;
        UserAskedAboutAutomaticJavaDownload = true;
      };
    };
    ripgrep.enable = true;
    skim = {
      enable = true;
      enableZshIntegration = true;
    };
    ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings."*".IdentityFile = "${home}/.ssh/id_ed25519_sk";
    };
    wezterm = {
      enable = true;
      enableZshIntegration = true;
      settings = {
        color_scheme = "tokyonight_night";
        colors.background = "#000000";
        font = lib.generators.mkLuaInline ''wezterm.font("${font.mono.family}")'';
        font_size = font.mono.size;
        freetype_load_flags = "NO_HINTING"; # only keep this line if using unhinted font; else comment out
        hide_tab_bar_if_only_one_tab = true;
        window_padding = {
          left = 0;
          right = 0;
          top = 0;
          bottom = 0;
        };
      };
      extraConfig = ''
        local wezterm = require 'wezterm'
        local act = wezterm.action
        local config = wezterm.config_builder()
        config.mouse_bindings = {
          -- Plain click: only finish a selection, never open links
          {
            event = { Up = { streak = 1, button = 'Left' } },
            mods = 'NONE',
            action = act.CompleteSelection 'ClipboardAndPrimarySelection',
          },
          -- Ctrl+click: open the link under the cursor
          {
            event = { Up = { streak = 1, button = 'Left' } },
            mods = 'CTRL',
            action = act.OpenLinkAtMouseCursor,
          },
          -- Swallow Ctrl+mouse-down so it doesn't leak to the running program
          {
            event = { Down = { streak = 1, button = 'Left' } },
            mods = 'CTRL',
            action = act.Nop,
          },
        }
        return config
      '';
    };
    yazi = {
      enable = true;
      enableZshIntegration = true;
      shellWrapperName = "y";
      settings = {
        preview.cache_dir = "${config.xdg.cacheHome}/yazi";
        mgr = {
          sort_by = "btime";
          sort_reverse = true;
          sort_dir_first = true;
        };
      };
      keymap.mgr.prepend_keymap = [
        {
          run = "cd ${config.xdg.userDirs.projects}";
          desc = "Go to ~/projects";
          on = [
            "g"
            "p"
          ];
        }
        {
          run = "cd ${config.xdg.userDirs.pictures}";
          desc = "Go to ~/pictures";
          on = [
            "g"
            "P"
          ];
        }
        {
          run = "cd ${config.xdg.userDirs.documents}";
          desc = "Go to ~/documents";
          on = [
            "g"
            "d"
          ];
        }
        {
          run = "cd ${config.xdg.userDirs.download}";
          desc = "Go to ~/downloads";
          on = [
            "g"
            "D"
          ];
        }
        {
          run = "cd /run/media/${config.home.username}";
          desc = "Go to media mounts";
          on = [
            "g"
            "m"
          ];
        }
        {
          run = "shell --block -- umount %h";
          desc = "Unmount highlighted directory";
          on = [
            "u"
            "m"
          ];
        }
        {
          run = ''shell -- ya emit cd "${config.xdg.userDirs.projects}/shipyard/$(hostname)"'';
          desc = "Go to this system's config";
          on = [
            "g"
            "s"
          ];
        }
        {
          run = "shell --block -- nh os switch ; echo '\nPress enter to exit\n' && read";
          desc = "Update this system";
          on = [
            "u"
            "s"
          ];
        }
        {
          run = "cd ${config.xdg.userDirs.projects}/shipyard/${config.home.username}";
          desc = "Go to this user's home config";
          on = [
            "g"
            "u"
          ];
        }
      ];
    };
    zoxide = {
      enable = true;
      enableZshIntegration = true;
    };
    zsh = {
      enable = true;
      initContent = lib.mkMerge [
        (lib.mkOrder 500 zsh.instantPrompt)
        (lib.mkOrder 550 zsh.pluginsAndConfig)
      ];
    };
  };
  services = {
    ollama = {
      enable = false;
      acceleration = "cuda";
      environmentVariables.OLLAMA_KEEP_ALIVE = "3m";
    };
    udiskie.enable = true;
  };
  xdg = {
    mimeApps = {
      enable = true;
      defaultApplications = lib.concatMapAttrs (app: types: lib.genAttrs types (_: [ "${app}.desktop" ])) {
        librewolf = [
          "text/html"
          "application/xhtml+xml"
          "x-scheme-handler/http"
          "x-scheme-handler/https"
          "x-scheme-handler/about"
          "x-scheme-handler/unknown"
        ];
        imv = map (type: "image/${type}") [ "jpeg" "png" "gif" "webp" "bmp" "tiff" "svg+xml" ];
        mpv = map (type: "audio/${type}") [ "mpeg" "ogg" "flac" ]
          ++ map (type: "video/${type}") [ "mp4" "x-matroska" "webm" ];
        yazi = [
          "inode/directory"
          "application/x-directory"
        ];
        neovim = [
          "text/plain"
          "application/json"
          "application/xml"
        ];
        libreoffice-writer = [
          "application/pdf"
          "application/msword"
          "application/rtf"
          "application/vnd.oasis.opendocument.text"
          "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        ];
        libreoffice-calc = [
          "text/csv"
          "application/vnd.ms-excel"
          "application/vnd.oasis.opendocument.spreadsheet"
          "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        ];
        libreoffice-impress = [
          "application/vnd.ms-powerpoint"
          "application/vnd.oasis.opendocument.presentation"
          "application/vnd.openxmlformats-officedocument.presentationml.presentation"
        ];
      };
    };
    userDirs = {
      enable = true;
      desktop = "${home}/desktop";
      documents = "${home}/documents";
      download = "${home}/downloads";
      music = "${home}/music";
      pictures = "${home}/pictures";
      projects = "${home}/projects";
      publicShare = "${home}/public";
      templates = "${home}/templates";
      videos = "${home}/videos";
    };
  };
}
