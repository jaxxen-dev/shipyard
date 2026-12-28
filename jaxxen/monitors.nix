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
  cfg = config.monitors;
  switchable = lib.filter (monitor: monitor.alternate != null) cfg;
  setting = {
    mode = lib.mkOption { type = lib.types.str; };
    hdr = lib.mkEnableOption "HDR";
  };
  rule = output: s: {
    inherit output;
    inherit (s) mode;
    position = "auto";
    scale = 1;
    cm = if s.hdr then "hdr" else "srgb";
    bitdepth = if s.hdr then 10 else 8;
  };
  kscreen = output: s: "output.${output}.mode.${s.mode}" + lib.optionalString s.hdr " output.${output}.hdr.enable";
  kscreenSwitch = output: s: "output.${output}.mode.${s.mode} output.${output}.hdr.${if s.hdr then "enable" else "disable"}";
  label = s: "${s.mode}, HDR ${if s.hdr then "on" else "off"}";
  apply = monitor: s: "apply ${lib.escapeShellArgs [
    monitor.output
    "hl.monitor(${lib.generators.toLua { multiline = false; } (rule monitor.output s)})"
    (kscreenSwitch monitor.output s)
    (label s)
  ]}";
  display-mode = pkgs.writeShellApplication {
    name = "display-mode";
    runtimeInputs = with pkgs; [
      gawk
      hyprland
      jq
      kdePackages.libkscreen
      libnotify
    ];
    text = ''
      current() {
        case "''${XDG_CURRENT_DESKTOP:-}" in
          *Hyprland*) hyprctl monitors -j | jq -r --arg o "$1" '.[] | select(.name == $o) | "\(.width)x\(.height)@\(.refreshRate)"' ;;
          *KDE*) kscreen-doctor -j | jq -r --arg o "$1" '.outputs[] | select(.name == $o) | . as $out | .modes[] | select(.id == $out.currentModeId) | "\(.size.width)x\(.size.height)@\(.refreshRate)"' ;;
        esac
      }
      matches() {
        [ "''${1%@*}" = "''${2%@*}" ] && awk -v a="''${1#*@}" -v b="''${2#*@}" 'BEGIN { exit !((a - b) ^ 2 < 1) }'
      }
      apply() {
        case "''${XDG_CURRENT_DESKTOP:-}" in
          *Hyprland*) hyprctl eval "$2" >/dev/null ;;
          *KDE*) read -ra args <<<"$3"; kscreen-doctor "''${args[@]}" ;;
        esac
        notify-send -a Display "$1: $4" || true
        switched=1
      }
      switched=0
      ${lib.concatMapStrings (monitor: ''
        now=$(current ${monitor.output})
        if [ -n "$now" ]; then
          if matches "$now" ${monitor.alternate.mode}; then
            ${apply monitor monitor}
          else
            ${apply monitor monitor.alternate}
          fi
        fi
      '') switchable}
      [ "$switched" = 1 ] || notify-send -a Display "No switchable display is connected" || true
    '';
  };
in {
  options.monitors = lib.mkOption {
    description = "Each connector's mode and HDR, for both Hyprland and Plasma, with an optional alternate that display-mode switches to.";
    default = [ ];
    type = lib.types.listOf (lib.types.submodule {
      options = setting // {
        output = lib.mkOption { type = lib.types.str; };
        alternate = lib.mkOption {
          type = lib.types.nullOr (lib.types.submodule { options = setting; });
          default = null;
        };
      };
    });
  };
  config = {
    home.packages = lib.optional (switchable != [ ]) display-mode;
    wayland.windowManager.hyprland.settings = {
      monitor = map (monitor: rule monitor.output monitor) cfg ++ [
        {
          output = "";
          mode = "preferred";
          position = "auto";
          scale = 1;
        }
      ];
      bind = lib.optional (switchable != [ ]) {
        _args = [
          "SUPER + P"
          (lib.generators.mkLuaInline ''hl.dsp.exec_cmd("display-mode")'')
        ];
      };
    };
    programs.plasma = {
      startup.startupScript.monitors = lib.mkIf (cfg != [ ]) {
        text = lib.concatMapStringsSep "\n" (monitor:
          "${pkgs.kdePackages.libkscreen}/bin/kscreen-doctor ${
            if monitor.alternate != null then kscreenSwitch monitor.output monitor else kscreen monitor.output monitor
          } || true") cfg;
      };
      hotkeys.commands.display-mode = lib.mkIf (switchable != [ ]) {
        name = "Switch display mode";
        key = "Meta+P";
        command = "display-mode";
      };
    };
  };
}
