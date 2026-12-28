#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 Jaxxen

set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
host=${1:?usage: ./install.sh <host>}
sudo nix --extra-experimental-features 'nix-command flakes' run --inputs-from . disko -- --mode destroy,format,mount ./disks.nix
sudo cryptsetup open --type plain --cipher aes-xts-plain64 --key-size 512 --key-file /dev/urandom /dev/disk/by-partlabel/disk-main-swap swap
sudo mkswap /dev/mapper/swap
sudo swapon /dev/mapper/swap
SOPS_AGE_KEY=AGE-PLUGIN-FIDO2-RK-1PE25CT \
nix --extra-experimental-features 'nix-command flakes' shell --inputs-from . age-plugin-fido2-rk nixpkgs#sops -c \
  sops -d --extract "[\"$host\"]" "secrets/$host.yaml" \
  | sudo install -Dm 0600 /dev/stdin "/mnt/persist/var/lib/sops-nix/$host.txt"
sudo nixos-install --root /mnt --flake ".#$host" --no-root-passwd
