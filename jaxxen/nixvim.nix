/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  config,
  lib,
  pkgs,
  ...
}:
{
  colorschemes.catppuccin = {
    enable = true;
    settings = {
      flavour = "mocha";
      transparent_background = true;
    };
  };
  diagnostic.settings.virtual_text = true;
  opts = {
    mouse = "a";
    comments = "sO:*\\ -,mO:*\\ \\ ,exO:*/,s1:/*,mb:*,ex:*/,://,b:#,:%,:XCOMM,n:>,fb:-";
    cursorline = true;
    expandtab = true;
    formatoptions = "jcroql";
    number = true;
    relativenumber = true;
    shiftwidth = 2;
    signcolumn = "yes";
    smartindent = true;
    softtabstop = 2;
    tabstop = 2;
  };
  keymaps = [
    {
      mode = [ "n" "x" ];
      key = "<C-LeftMouse>";
      action = "<LeftMouse>gx";
      options = {
        remap = true; # gx is itself a mapping in nvim 0.10+
        desc = "Open link under mouse";
      };
    }
    # Insert: <C-o> runs a single normal-mode command, then you stay in insert mode
    {
      mode = "i";
      key = "<C-LeftMouse>";
      action = "<LeftMouse><C-o>gx";
      options = {
        remap = true;
        desc = "Open link under mouse";
      };
    }
    # Terminal buffers: leave terminal mode first
    {
      mode = "t";
      key = "<C-LeftMouse>";
      action = "<C-\\><C-n><LeftMouse>gx";
      options = {
        remap = true;
        desc = "Open link under mouse";
      };
    }
    {
      action = ":%y+<CR>";
      mode = "n";
      key = "<A-c>";
      options = {
        desc = "Copy entire buffer to system clipboard";
        silent = true;
      };
    }
  ];
  # CloudFormation templates get their own language: the YAML parser, with queries for AWS' syntax
  extraConfigLuaPre = ''
    vim.treesitter.language.add("cloudformation", {
      path = "${config.plugins.treesitter.package.builtGrammars.yaml}/parser",
      symbol_name = "yaml",
    })
    vim.treesitter.language.register("cloudformation", "yaml.cloudformation")

    local function cloudformation(_, buf)
      for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, -1, false)) do
        if line:match("^AWSTemplateFormatVersion:") or line:match("^%s+Type:%s+[\"']?AWS::%w+::") then
          return "yaml.cloudformation"
        end
      end
    end
    vim.filetype.add({
      extension = { template = cloudformation },
      pattern = { [".*%.ya?ml"] = cloudformation },
    })
  '';
  extraFiles = {
    "queries/cloudformation/injections.scm".text = "; inherits: yaml\n";
    "queries/cloudformation/highlights.scm".text = ''
      ; inherits: yaml

      ((tag) @function.builtin
        (#lua-match? @function.builtin "^!%a"))

      (block_mapping_pair
        key: (flow_node (plain_scalar (string_scalar) @function.builtin))
        (#lua-match? @function.builtin "^Fn::%a"))

      (block_mapping_pair
        key: (flow_node (plain_scalar (string_scalar) @function.builtin))
        (#eq? @function.builtin "Ref"))

      ((string_scalar) @type
        (#lua-match? @type "^%w+::%w+::%w"))

      ((string_scalar) @constant.builtin
        (#any-of? @constant.builtin
          "AWS::AccountId" "AWS::NoValue" "AWS::NotificationARNs" "AWS::Partition" "AWS::Region"
          "AWS::StackId" "AWS::StackName" "AWS::URLSuffix"))

      (document (block_node (block_mapping (block_mapping_pair
        key: (flow_node (plain_scalar (string_scalar) @keyword))
        (#any-of? @keyword
          "AWSTemplateFormatVersion" "Conditions" "Description" "Globals" "Mappings" "Metadata"
          "Outputs" "Parameters" "Resources" "Rules" "Transform")))))
    '';
  };
  plugins = {
    cmp = {
      enable = true;
      settings = {
        sources = [
          { name = "path"; }
          { name = "buffer"; }
        ];
        mapping = {
          "<Tab>" = ''
            cmp.mapping(function(fallback)
              if cmp.visible() then
                cmp.confirm({ select = true })
              else
                fallback()
              end
            end, {"i", "s"})
          '';
          "<S-Tab>" = "cmp.mapping.select_prev_item()";
          "<CR>" = "cmp.mapping.confirm({ select = false })";
        };
      };
    };
    indent-blankline.enable = true;
    lint = {
      enable = true;
      lintersByFt.cloudformation = [ "cfn_lint" ];
      linters.cfn_lint.cmd = lib.getExe pkgs.python3Packages.cfn-lint;
      autoCmd.event = [
        "BufWinEnter"
        "BufWritePost"
      ];
    };
    lualine.enable = true;
    treesitter = {
      enable = true;
      nixGrammars = true;
      grammarPackages = with config.plugins.treesitter.package.builtGrammars; [
        bash
        c
        css
        diff
        git_config
        git_rebase
        gitattributes
        gitcommit
        gitignore
        go
        gomod
        gosum
        hcl
        html
        ini
        javascript
        jq
        json
        kdl
        lua
        markdown
        markdown_inline
        mermaid
        nix
        python
        query
        regex
        rust
        terraform
        tsx
        typescript
        vim
        vimdoc
        xml
        yaml
        zsh
      ];
      settings = {
        highlight.enable = true;
        incremental_selection.enable = true;
        indent.enable = false;
      };
    };
  };
}
