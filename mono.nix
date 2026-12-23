{config, pkgs, inputs, lib, ...}: 

{
  # Enable flakes and auto store optimisation.
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
  };
  # Allow unfree.
  nixpkgs.config.allowUnfree = true;

# Bootloader.
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 10; # Consider changing, however unnecessary.
    };
    efi.canTouchEfiVariables = true;
    timeout = 0; # Hold [SPACE] when booting to boot the generation menu.
  };
  
  # Kernel.	   
  boot = {
    kernelPackages = pkgs.linuxPackages_zen;
    kernelModules = [ "kvm-amd" ]; # Replace 'amd' w/ 'intel' if you've got Intel CPU.
  };
  
  # Hardware.
  hardware = {
    cpu.amd.updateMicrocode = true; # Replace 'amd' w/ 'intel' if you've got Intel CPU.
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
      rocmPackages.clr
      ];
    };
  };
  
  # Networking.
  networking = {
    networkmanager.enable = true;
    hostName = "nixos"; # Hostname.
  };
  
  # Audio.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };
  
  # Virtualisation.
  virtualisation.libvirtd.enable = true;
  
  # Bluetooth.
  hardware = {
    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings = {
        General = {
          Experimental = true;
        };
      };
    };
    xpadneo.enable = true;
  };
  
  # Timezone.
  time.timeZone = "Europe/Warsaw";
  
  # Locale.
  i18n = {
    defaultLocale = "en_IE.UTF-8";
    supportedLocales = [
      "en_IE.UTF-8/UTF-8"
    ];
  };
  
  # Keyboard layout.
  console.keyMap = "pl2";
  services.xserver.xkb.layout = "pl";
  
  # User.
  users.users."admin" = {
    isNormalUser = true;
    description = "Admin";
    shell = pkgs.zsh;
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
  
  # Zsh
  programs.zsh = {
    enable = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
    enableCompletion = true;
    histSize = 10000;
  };
  
  # Greeter.
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --remember --user-menu --cmd startplasma-wayland";
        user = "greeter";
      };
    };
  };

  # KDE Plasma 6 DE.
  # SSDM
  services = {
    displayManager.sddm.enable = false;


    # DE.
    desktopManager.plasma6 = {
      enable = true;
      enableQt5Integration = true;
    };

    # Plasma system functions.
    printing.enable = false;
    power-profiles-daemon.enable = true;
    upower.enable = true;
    gvfs.enable = true;
    tumbler.enable = true;
  };

  # Screen sharing.
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
  };

  # Exclude slop.
  environment.plasma6.excludePackages = with pkgs.kdePackages; [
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
    plasma-browser-integration # Wtyczka/integracja z przeglądarkami
    qrca
  ];

  # Programs enable.
  programs = {
    firefox.enable = true;
    steam.enable = true;
    virt-manager.enable = true;
    gamemode.enable = true;
  };

  # AI.
  # Ollama.
  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;
    loadModels = [ "huihui_ai/qwen3-abliterated:8b" ];

    host = "0.0.0.0";
    port = 1111;
    openFirewall = true;

    rocmOverrideGfx = "11.0.2";

    environmentVariables = {
      OLLAMA_KEEP_ALIVE = "5m";
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_VULKAN = "0";
      HIP_VISIBLE_DEVICES = "0";
    };
  };

  systemd.services.ollama = {
    after = [ "network-online.target" "systemd-udev-settle.service" ];
    wants = [ "network-online.target" "systemd-udev-settle.service" ];
  };

  # Open Web UI
  services.open-webui = {
    enable = true;
    host = "0.0.0.0"; # albo "127.0.0.1" jeśli chcesz tylko na tym kompie
    port = 8080;      # port dla przeglądarki (np. 8080 albo 3000)
    openFirewall = true; # potrzebne tylko jak zostawisz host = "0.0.0.0"

    environment = {
      OLLAMA_BASE_URL = "http://127.0.0.1:1111";
      OLLAMA_API_BASE_URL = "http://127.0.0.1:1111";
      ANONYMIZED_TELEMETRY = "False";
    };
  };

  # Packages.
  environment.systemPackages = with pkgs; [
    bottles
    btop
    fastfetch
    git
    go
    micro
    obs-studio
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
  ];
  
  # Flatpak. 
  services.flatpak = {
    enable = true;
    uninstallUnmanaged = true;
    packages = [
      "com.epicgames.launcher"
      "org.vinegarhq.Sober"
      "org.jdownloader.JDownloader"
    ];
  };

  # System state version.
  system.stateVersion = "26.05";
}
