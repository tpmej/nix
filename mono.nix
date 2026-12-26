{config, pkgs, inputs, lib, ...}: {
  boot = {
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
      };
      efi.canTouchEfiVariables = true;
      timeout = 0; # Hold [SPACE] when booting to boot the generation menu.
    };
    kernelPackages = pkgs.linuxPackages_zen; # Kernel.
    kernelParams = [ "amdgpu.dcdebugmask=0x10" ];
    kernelModules = [ "kvm-amd" ]; # Replace 'amd' w/ 'intel' if you've got Intel CPU.
  };

  console.keyMap = "pl2";

  environment = {
    systemPackages = with pkgs; [
      bottles
      btop
      fastfetch
      git
      go
      micro
      php
      protontricks
      spotify
      sqlite
      tldr
      tree
      topgrade
      vesktop
      vlc
      vscode
      wget

      kdePackages.filelight
      kdePackages.kalk
      kdePackages.kclock
      kdePackages.krdc
      kdePackages.ksystemlog
      kdePackages.ktorrent
      kdePackages.ktouch
      kdePackages.partitionmanager

      # Scripts:
      # Update script:
      (writeShellScriptBin "update" ''
        #!/usr/bin/env bash
        set -euo pipefail

        sudo -v
        (
          while true; do
            sudo -n true
            sleep 50
          done
        ) 2>/dev/null &
        KEEPALIVE_PID=$!
        trap 'kill "$KEEPALIVE_PID" 2>/dev/null || true' EXIT

        clear
        cd /etc/nixos

        sudo git add -A
        sudo git commit --allow-empty -m "b4update $(date '+%Y-%m-%d %H:%M')"

        topgrade

        @echo off
        sudo git add -A
        sudo git commit --allow-empty -q -m "update $(date '+%Y-%m-%d %H:%M')"
      '')

      # Sweep script:
      (writeShellScriptBin "sweep" ''
        #!/usr/bin/env bash
        set -euo pipefail

        sudo -v
              (
          while true; do
            sudo -n true
            sleep 50
          done
        ) 2>/dev/null &
        KEEPALIVE_PID=$!
        trap 'kill "$KEEPALIVE_PID" 2>/dev/null || true' EXIT

        sudo nix-env --profile /nix/var/nix/profiles/system --delete-generations +3
        sudo nix-collect-garbage
        flatpak uninstall --unused -y
        sudo journalctl --vacuum-time=7d
      '')

      # Commit script:
      (writeShellScriptBin "commit" ''
        #!/usr/bin/env bash
        set -euo pipefail

        sudo -v
        (
          while true; do
            sudo -n true
            sleep 50
          done
        ) 2>/dev/null &
        KEEPALIVE_PID=$!
        trap 'kill "$KEEPALIVE_PID" 2>/dev/null || true' EXIT

        cd /etc/nixos
        sudo git add -A
        sudo git commit --allow-empty -q -m "push $(date '+%Y-%m-%d %H:%M')"
        sudo git push origin main
      '')
      (pkgs.writeShellScriptBin "ai-on" ''
        set -e
        sudo systemctl start ollama open-webui
        echo "Ollama: 11434, WebUI: 1111"
      '')
      (pkgs.writeShellScriptBin "ai-off" ''
        sudo systemctl stop open-webui ollama
      '')
      (pkgs.writeShellScriptBin "ai-status" ''
        systemctl status --no-pager ollama open-webui
      '')
    ];
    # Exclude slop.
    plasma6.excludePackages = with pkgs.kdePackages; [
      akonadi
      akonadi-calendar
      akonadi-contacts
      akonadi-import-wizard
      akonadi-mime
      akonadi-search
      baloo-widgets
      discover
      elisa
      gwenview
      khelpcenter
      kmail
      kontact
      kwalletmanager
      merkuro
      okular
      plasma-browser-integration
      qrca
    ];
  };

  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [ rocmPackages.clr ];
    };
    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings.General.Experimental = true;
    };
    cpu.amd.updateMicrocode = true; # Replace 'amd' w/ 'intel' if you've got Intel CPU.
    xpadneo.enable = true;
  };

  i18n = {
    defaultLocale = "en_IE.UTF-8";
    supportedLocales = [ "en_IE.UTF-8/UTF-8" ];
  };

  networking = {
    networkmanager.enable = true;
    hostName = "nixos";
  };

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [ "nix-command" "flakes" ];
  };
  nixpkgs.config.allowUnfree = true;

  programs = {
    zsh = {
      enable = true;
      autosuggestions.enable = true;
      syntaxHighlighting.enable = true;
      enableCompletion = true;
      histSize = 10000;
    };
    gamescope = {
      enable = true;
      capSysNice = true;
    };
    obs-studio = {
      enable = true;
      enableVirtualCamera = true;
    };
    firefox.enable = true;
    gamemode.enable = true;
    steam.enable = true;
    virt-manager.enable = true;
  };

  security.rtkit.enable = true;

  services = {
    ollama = {
      enable = true;
      openFirewall = true;
      package = pkgs.ollama-rocm;
      port = 11434;
      host = "0.0.0.0";
      rocmOverrideGfx = "11.0.2";
      loadModels = [ "huihui_ai/qwen3-abliterated:8b" ];
      environmentVariables = {
        OLLAMA_KEEP_ALIVE = "5m";
        OLLAMA_FLASH_ATTENTION = "1";
        OLLAMA_VULKAN = "0";
        HIP_VISIBLE_DEVICES = "0";
      };
    };
    open-webui = {
      enable = true;
      openFirewall = true;
      port = 1111;
      host = "0.0.0.0";
      environment = {
        OLLAMA_BASE_URL = "http://127.0.0.1:11434";
        OLLAMA_API_BASE_URL = "http://127.0.0.1:11434";
        ANONYMIZED_TELEMETRY = "False";
      };
    };
    flatpak = {
      enable = true;
      uninstallUnmanaged = true;
      packages = [
        "com.epicgames.launcher"
        "org.vinegarhq.Sober"
        "org.jdownloader.JDownloader"
      ];
    };
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };
    greetd = {
      enable = true;
      settings.default_session = {
        user = "greeter";
        command = "${pkgs.tuigreet}/bin/tuigreet --remember --user-menu --cmd startplasma-wayland";
      };
    };
    # DE.
    desktopManager.plasma6 = {
      enable = true;
      enableQt5Integration = true;
    };
    displayManager.sddm.enable = false;
    pulseaudio.enable = false;
    xserver.xkb.layout = "pl";
    # Plasma system functions.
    printing.enable = false;
    power-profiles-daemon.enable = true;
    upower.enable = true;
    gvfs.enable = true;
    tumbler.enable = true;
  };

  system.stateVersion = "26.05";

  systemd.services = {
    ollama = {
      wantedBy = lib.mkForce [ ];
      after = [ "network-online.target" "systemd-udev-settle.service" ];
      wants = [ "network-online.target" "systemd-udev-settle.service" ];
    };
    open-webui = {
      wantedBy = lib.mkForce [ ];
    };
  };

  time.timeZone = "Europe/Warsaw";

  users.users."admin" = {
    isNormalUser = true;
    shell = pkgs.zsh;
    description = "Admin";
    extraGroups = [
      "networkmanager"
      "wheel"
      "audio"
      "video"
      "input"
      "storage"
      "kvm"
      "libvirtd"
    ];
  };

  virtualisation.libvirtd.enable = true;

  # Screen sharing.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
  };
}
