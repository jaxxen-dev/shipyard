/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  config,
  lib,
  options,
  pkgs,
  font,
  terminal,
  ...
}:
let
  home = config.home.homeDirectory;
  lock = "${pkgs.waylock}/bin/waylock -fork-on-lock -init-color 0x000000 -input-color 0x162431 -fail-color 0x170001";
in {
  home.packages = with pkgs; [
    brightnessctl
    waylock
  ];
  programs = {
    hyprshot = {
      enable = true;
      saveLocation = "${config.xdg.userDirs.pictures}/screenshots";
    };
    rofi = {
      enable = true;
      settings = {
        modes = [ "drun" ];
        terminal = terminal.command;
        font = "${font.mono.family} ${toString font.mono.size}";
        drun-display-format = "{name}";
        display-drun = "drun: ";
      };
      theme = let
        inherit (config.lib.formats.rasi) mkLiteral;
      in {
        configuration.show-icons = true;
        "*" = {
          background-color = mkLiteral "transparent";
          text-color = mkLiteral "#ffffffd1";
        };
        "window" = {
          border-radius = mkLiteral "10px";
          padding = mkLiteral "10px";
          border = mkLiteral "2px";
          border-color = mkLiteral "#ffffffd1";
          background-color = mkLiteral "#000000b3";
        };
        "element".padding = mkLiteral "2px";
        "element-text selected".text-color = mkLiteral "#000000";
        "element-icon selected".text-color = mkLiteral "#000000";
        "element selected normal" = {
          background-color = mkLiteral "#ffffffd1";
          text-color = mkLiteral "#000000";
        };
      };
    };
  };
  services = {
    awww = {
      enable = true;
      extraArgs = [ "--no-cache" ];
    };
    darkman = {
      enable = true;
      settings = {
        lat = 43.07468984247235;  #─┬──Wisconsin Capitol
        lng = -89.3841682686535;  #─┘
        usegeoclue = false;
      };
      darkModeScripts.gtk = ''${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/color-scheme "'prefer-dark'"'';
      lightModeScripts.gtk = ''${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface/color-scheme "'prefer-light'"'';
    };
    dunst = {
      enable = true;
      # without its D-Bus activator, KDE's holds notifications until plasmashell or dunst is up
      package = pkgs.symlinkJoin {
        name = "dunst-${pkgs.dunst.version}";
        paths = [ pkgs.dunst ];
        postBuild = "rm $out/share/dbus-1/services/org.knopwob.dunst.service";
      };
      settings = {
        global = {
          font = "${font.mono.family} ${toString font.mono.size}";
          width = "(128, 1024)";
          height = 128;
          origin = "top-right";
          offset = "10x10";
          padding = 15;
          horizontal_padding = 15;
          text_icon_padding = 10;
          frame_width = 3;
          frame_color = "ffffffd1";
          corner_radius = 10;
          background = "#000000b3";
          foreground = "#ffffff";
          transparency = 0;
          icon_position = "left";
          max_icon_size = 32;
          sort = true;
          layer = "overlay";
          show_indicators = false;
          stack_duplicates = true;
          sticky_history = true;
          ignore_dbusclose = true;
        };
        urgency_low.timeout = 0;
        urgency_normal.timeout = 0;
        urgency_critical.timeout = 0;
      };
    };
    hypridle = {
      enable = true;
      settings.general = {
        inhibit_sleep = 3;
        lock_cmd = "${pkgs.procps}/bin/pidof waylock || ${lock}";
        before_sleep_cmd = "${pkgs.systemd}/bin/loginctl lock-session";
      };
    };
    hyprpolkitagent.enable = true;
    hyprsunset = {
      enable = true;
      settings.profile = [
        {
          time = "06:00";
          identity = true;
        }
        {
          time = "22:30";
          temperature = 5500;
          gamma = 0.95;
        }
        {
          time = "00:00";
          temperature = 4000;
          gamma = 0.75;
        }
      ];
    };
  };
  systemd.user.services = {
    awww.Service = {
      Type = "notify";
      ExecStartPost = "${pkgs.awww}/bin/awww clear 000000";
    };
    darkman.Install.WantedBy = [ "hyprland-session.target" ];
    dunst = {
      Unit.ConditionEnvironment = "XDG_CURRENT_DESKTOP=Hyprland";
      Service.Restart = "on-failure";
      Install.WantedBy = [ config.wayland.systemd.target ];
    };
  };
  xdg.dataFile."dbus-1/services/org.knopwob.dunst.service".enable = false;
  xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = let
    wrapper = pkgs.writers.writeDash "yazi-filechooser" ''
      set -e
      multiple="$1"
      directory="$2"
      save="$3"
      path="$4"
      out="$5"
      if [ "$save" = "1" ]; then
        set -- --chooser-file="$out" "$path"
      elif [ "$directory" = "1" ]; then
        set -- --chooser-file="$out" --cwd-file="$out".1 "$path"
      elif [ "$multiple" = "1" ]; then
        set -- --chooser-file="$out" "$path"
      else
        set -- --chooser-file="$out" "$path"
      fi
      dir=$(mktemp -d)
      fifo="$dir/fifo"
      mkfifo "$fifo"
      ${pkgs.wezterm}/bin/wezterm start --always-new-process -- sh -c 'yazi "$@"; echo x > "$0"' "$fifo" "$@" &
      read _ < "$fifo"
      rm -r "$dir"
      if [ "$directory" = "1" ]; then
        if [ ! -s "$out" ] && [ -s "$out".1 ]; then
          cat "$out".1 > "$out"
          rm "$out".1
        else
          rm -f "$out".1
        fi
      fi
    '';
  in ''
    [filechooser]
    cmd = ${wrapper}
    default_dir = ${home}
    open_mode = suggested
    save_mode = suggested
    env = TERMCMD=${terminal.command}
    env = PATH=$PATH:${config.home.profileDirectory}/bin
  '';
  wayland = {
    systemd.target = "hyprland-session.target";
    windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      configType = "lua";
      systemd.variables = options.wayland.windowManager.hyprland.systemd.variables.default ++ [
        "XCURSOR_THEME"
        "XCURSOR_SIZE"
      ];
      settings = let
        mod = "SUPER";
        mkLua = lib.generators.mkLuaInline;
        exec = cmd: mkLua "hl.dsp.exec_cmd(${builtins.toJSON cmd})";
        kb = keys: dsp: { _args = [ keys dsp ]; };
        kbf = keys: dsp: flags: { _args = [ keys dsp flags ]; };
        wsBinds = lib.concatMap (n:
          let k = toString (if n == 10 then 0 else n); in [
            (kb "${mod} + ${k}" (mkLua "hl.dsp.focus({ workspace = ${toString n} })"))
            (kb "${mod} + SHIFT + ${k}" (mkLua "hl.dsp.window.move({ workspace = ${toString n} })"))
          ]) (lib.range 1 10);
      in {
        permission = [
          { _args = [ "${pkgs.grim}/bin/grim" "screencopy" "allow" ]; }
          # { _args = [ "${pkgs.sunshine.override { cudaSupport = true; }}/bin/sunshine" "screencopy" "allow" ]; }
        ];
        config = {
          ecosystem = {
            no_update_news = true;
            no_donation_nag = true;
            enforce_permissions = true;
          };
          render = {
            cm_enabled = true;
            direct_scanout = true;
          };
          general = {
            gaps_in = 4;
            gaps_out = 8;
            border_size = 2;
            col.active_border = {
              colors = [ "rgba(ffffffdd)" "rgba(ffffffcc)" ];
              angle = 45;
            };
            col.inactive_border = "rgba(595959aa)";
            resize_on_border = false;
            allow_tearing = false;
            layout = "dwindle";
          };
          decoration = {
            rounding = 10;
            rounding_power = 2;
            active_opacity = 1.0;
            inactive_opacity = 1.0;
            shadow = {
              enabled = true;
              range = 4;
              render_power = 3;
              color = "rgba(1a1a1aee)";
            };
            blur = {
              enabled = true;
              size = 3;
              passes = 1;
              vibrancy = 0.1696;
            };
          };
          animations.enabled = true;
          dwindle.preserve_split = true;
          master.new_status = "master";
          misc = {
            enable_anr_dialog = false;
            force_default_wallpaper = 0;
            disable_hyprland_logo = true;
            background_color = "rgb(000000)";
          };
          input = {
            kb_layout = "us";
            kb_variant = "";
            kb_model = "";
            kb_options = "";
            kb_rules = "";
            follow_mouse = 1;
            sensitivity = 0;
            touchpad.natural_scroll = false;
          };
          cursor = {
            inactive_timeout = 3;
            hide_on_key_press = true;
            no_hardware_cursors = false;
          };
        };
        curve = [
          { _args = [ "linear" { type = "bezier"; points = [ [ 0 0 ] [ 1 1 ] ]; } ]; }
          { _args = [ "easeOut" { type = "bezier"; points = [ [ 0.16 1 ] [ 0.3 1 ] ]; } ]; }
          { _args = [ "easeInOut" { type = "bezier"; points = [ [ 0.42 0 ] [ 0.58 1 ] ]; } ]; }
          { _args = [ "smoothOut" { type = "bezier"; points = [ [ 0.36 0 ] [ 0.66 (-0.56) ] ]; } ]; }
          { _args = [ "overshot" { type = "bezier"; points = [ [ 0.05 0.9 ] [ 0.1 1.05 ] ]; } ]; }
        ];
        animation = [
          { leaf = "fade"; enabled = true; speed = 4; bezier = "easeOut"; }
          { leaf = "fadeIn"; enabled = true; speed = 4; bezier = "easeOut"; }
          { leaf = "fadeOut"; enabled = true; speed = 3; bezier = "easeInOut"; }
          { leaf = "fadeDim"; enabled = true; speed = 4; bezier = "easeInOut"; }
          { leaf = "fadeShadow"; enabled = false; }
          { leaf = "windows"; enabled = true; speed = 4; bezier = "easeOut"; style = "slide"; }
          { leaf = "windowsIn"; enabled = true; speed = 4; bezier = "easeOut"; style = "popin 90%"; }
          { leaf = "windowsOut"; enabled = true; speed = 3; bezier = "easeInOut"; style = "popin 90%"; }
          { leaf = "windowsMove"; enabled = true; speed = 4; bezier = "easeOut"; }
          { leaf = "workspaces"; enabled = true; speed = 5; bezier = "easeOut"; style = "fade"; }
          { leaf = "border"; enabled = true; speed = 8; bezier = "easeOut"; }
          { leaf = "borderangle"; enabled = false; }
        ];
        gesture = {
          fingers = 3;
          direction = "horizontal";
          action = "workspace";
        };
        workspace_rule = [
          { workspace = "w[tv1]"; gaps_out = 0; gaps_in = 0; }
          { workspace = "f[1]"; gaps_out = 0; gaps_in = 0; }
        ];
        window_rule = [
          { name = "no-gaps-wtv1"; match = { float = false; workspace = "w[tv1]"; }; border_size = 0; rounding = 0; }
          { name = "no-gaps-f1"; match = { float = false; workspace = "f[1]"; }; border_size = 0; rounding = 0; }
          { name = "suppress-maximize"; match = { class = ".*"; }; suppress_event = "maximize"; }
          { name = "no-focus-empty-xwayland"; match = { class = "^$"; title = "^$"; xwayland = true; float = true; fullscreen = false; }; no_focus = true; }
          { name = "scratchpad"; match = { title = "^(scratchpad)$"; }; float = true; size = [ "70%" "70%" ]; center = true; }
        ];
        bind = [
          (kb "${mod} + return" (exec terminal.command))
          (kb "${mod} + E" (exec "${terminal.command} zsh -c yazi"))
          (kb "${mod} + V" (exec "${terminal.command} zsh -c nvim"))
          (kb "${mod} + B" (exec "${terminal.command} zsh -c btm"))
          (kb "${mod} + ALT + B" (exec "bt"))
          (kb "${mod} + G" (exec "steam"))
          (kb "${mod} + S" (exec "librewolf"))
          (kb "${mod} + C" (exec "google-chrome"))
          (kb "${mod} + M" (exec "signal-desktop"))
          (kb "${mod} + R" (exec "killall rofi || rofi -show drun"))
          (kb "${mod} + A" (exec "killall wiremix || ${terminal.command} wiremix"))
          (kb "${mod} + equal" (exec ''cfg=${home}/.config/qalculate/qalc.cfg; caut=calculate_as_you_type; grep -q $caut $cfg 2>/dev/null || echo "$caut=1" >> $cfg; sed -i "s/.*$caut.*/$caut=1/" $cfg; ${terminal.command} qalc''))
          (kb "${mod} + D" (exec "dunstctl close"))
          (kb "${mod} + SHIFT + D" (exec "dunstctl close-all"))
          (kb "${mod} + minus" (exec "wl-copy -- —")) # em-dash
          (kb "${mod} + ALT + minus" (exec "wl-copy -- –")) # en-dash
          (kb "${mod} + I" (exec "wl-copy -- ∞"))
          (kb "${mod} + Q" (mkLua "hl.dsp.window.close()"))
          (kb "${mod} + F" (mkLua ''hl.dsp.window.float({ action = "toggle" })''))
          (kb "${mod} + Z" (mkLua ''hl.dsp.layout("togglesplit")''))
          (kb "${mod} + X" (mkLua "hl.dsp.window.swap({ prev = true })"))
          (kb "${mod} + backslash" (exec lock))
          (kb "${mod} + CTRL + escape" (mkLua "hl.dsp.exit()"))
          (kb "print" (exec "hyprshot -m output -m active"))
          (kb "ALT + print" (exec "hyprshot -m window -m active"))
          (kb "CTRL + print" (exec "hyprshot -m region"))
          (kb "${mod} + H" (mkLua ''hl.dsp.focus({ direction = "left" })''))
          (kb "${mod} + J" (mkLua ''hl.dsp.focus({ direction = "down" })''))
          (kb "${mod} + K" (mkLua ''hl.dsp.focus({ direction = "up" })''))
          (kb "${mod} + L" (mkLua ''hl.dsp.focus({ direction = "right" })''))
          (kb "${mod} + left" (mkLua ''hl.dsp.focus({ direction = "left" })''))
          (kb "${mod} + up" (mkLua ''hl.dsp.focus({ direction = "up" })''))
          (kb "${mod} + down" (mkLua ''hl.dsp.focus({ direction = "down" })''))
          (kb "${mod} + right" (mkLua ''hl.dsp.focus({ direction = "right" })''))
          (kb "${mod} + grave" (mkLua ''hl.dsp.workspace.toggle_special("scratchpad")''))
          (kb "${mod} + mouse_down" (mkLua ''hl.dsp.focus({ workspace = "e+1" })''))
          (kb "${mod} + mouse_up" (mkLua ''hl.dsp.focus({ workspace = "e-1" })''))
          (kbf "${mod} + mouse:272" (mkLua "hl.dsp.window.drag()") { mouse = true; })
          (kbf "${mod} + mouse:273" (mkLua "hl.dsp.window.resize()") { mouse = true; })
          (kbf "XF86AudioRaiseVolume" (exec "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+") { locked = true; repeating = true; })
          (kbf "XF86AudioLowerVolume" (exec "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-") { locked = true; repeating = true; })
          (kbf "XF86AudioMute" (exec "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") { locked = true; repeating = true; })
          (kbf "XF86AudioMicMute" (exec "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle") { locked = true; repeating = true; })
          (kbf "XF86MonBrightnessUp" (exec "brightnessctl -e4 -n2 set 5%+") { locked = true; repeating = true; })
          (kbf "XF86MonBrightnessDown" (exec "brightnessctl -e4 -n2 set 5%-") { locked = true; repeating = true; })
          (kbf "XF86AudioNext" (exec "playerctl next") { locked = true; })
          (kbf "XF86AudioPause" (exec "playerctl play-pause") { locked = true; })
          (kbf "XF86AudioPlay" (exec "playerctl play-pause") { locked = true; })
          (kbf "XF86AudioPrev" (exec "playerctl previous") { locked = true; })
        ] ++ wsBinds;
      };
    };
  };
}
