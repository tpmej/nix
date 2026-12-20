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

  # Packages.
  environment.systemPackages = with pkgs; [
    btop
    fastfetch
    git
    go
    gum
    micro
    nix-output-monitor
    nvd
    obs-studio
    php
    protontricks
    spotify
    sqlite
    tldr
    tree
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
      flatpak update -y
      cd /etc/nixos
      sudo nix flake update
      sudo nixos-rebuild switch --flake .#nixos
      sudo git add -A
      sudo git diff --cached --quiet || sudo git commit -m "update"
    '')

    (writeShellScriptBin "update2" ''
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

      step() {
        gum style --border rounded --padding "0 2" --border-foreground 212 "$1"
      }

      step "1/4 Flatpak update"
      gum spin --spinner dot --title "Aktualizuję flatpaki..." -- flatpak update -y

      cd /etc/nixos

      step "2/4 Flake update"
      gum spin --spinner line --title "Aktualizuję flake.lock..." -- sudo nix flake update

      step "3/4 NixOS rebuild"
      # --log-format internal-json + nom daje ładne drzewko (jak wywali się na jsonie, użyj zwykłego rebuilda)
      sudo nixos-rebuild switch --flake .#nixos --log-format internal-json 2>&1 | nom --json

      echo ""
      gum style --foreground 245 "Diff generacji:"
      nvd diff /nix/var/nix/profiles/system-*-link | tail -n 30 || true

      step "4/4 Git commit"
      sudo git add -A
      if sudo git diff --cached --quiet; then
        gum style --foreground 240 "Brak zmian w /etc/nixos do commitowania."
      else
        MSG="update $(date '+%Y-%m-%d %H:%M')"
        sudo git commit -m "$MSG"
        gum style --foreground 82 "Zacommitowano: $MSG"
      fi
    '')

    # Sweep script:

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
