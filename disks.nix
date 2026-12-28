/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  disko.devices = {
    disk.main = {
      type = "disk";
      device = "/dev/nvme0n1";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "4G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [
                "umask=0077"
                "nosuid"
                "nodev"
                "noexec"
              ];
            };
          };
          swap = {
            size = "32G";
            content = {
              type = "swap";
              randomEncryption = {
                keySize = 512;
                sectorSize = 4096;
              };
              discardPolicy = "both";
            };
          };
          luks = {
            size = "100%";
            content = {
              type = "luks";
              name = "cryptroot";
              settings = {
                allowDiscards = true;
                bypassWorkqueues = true;
              };
              extraFormatArgs = [
                "--cipher"
                "aes-xts-plain64"
                "--key-size"
                "512"
                "--sector-size"
                "4096"
                "--hash"
                "sha256"
                "--pbkdf"
                "argon2id"
                "--iter-time"
                "5000"
              ];
              content = {
                type = "btrfs";
                extraArgs = [
                  "-L"
                  "nixos"
                  "-f"
                ];
                subvolumes = let
                  mountOptions = [
                    "noatime"
                    "compress=zstd:1"
                    "nosuid"
                    "nodev"
                  ];
                in {
                  "@" = {
                    mountpoint = "/";
                    inherit mountOptions;
                  };
                  "@nix" = {
                    mountpoint = "/nix";
                    inherit mountOptions;
                  };
                  "@log" = {
                    mountpoint = "/var/log";
                    mountOptions = mountOptions ++ [ "noexec" ];
                  };
                  "@persist" = {
                    mountpoint = "/persist";
                    inherit mountOptions;
                  };
                };
              };
            };
          };
        };
      };
    };
  };
}
