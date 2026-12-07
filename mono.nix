{config, pkgs, inputs, lib, ...}: 

{
  # Enable flakes.
  nix.settings.experimental-features = [ "nix-command" "flakes" ];  
  # Allow unfree.
  nixpkgs.config.allowUnfree = true;

# Bootloader.
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 50; # This limit is very high. Consider lowering, however unnecessary.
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
  
  # KDE Plasma 6 DE.
  services = {
    displayManager = {
      sddm = {
        enable = true;
        wayland.enable = true; # Ekran logowania na Waylandzie
        theme = "breeze"; # Ciemny/jasny motyw ekranu logowania
        # autoLogin.enable = true; # Odkomentuj, jak nie chcesz wpisywać hasła przy starcie
        # autoLogin.user = "admin";
      };
      # defaultSession = "plasma"; # Wymusza sesję Wayland (domyślne w Plasma 6)
    };

    desktopManager.plasma6 = {
      enable = true;
      enableQt5Integration = true; # Lepszy wygląd starszych apek Qt5 w Plasma 6
    };

    # Przydatne usługi systemowe wokół Plasmy:
    printing.enable = false; # Drukarki (CUPS)
    power-profiles-daemon.enable = true; # Suwak wydajności baterii w pasku Plasmy (Oszczędzanie / Zbalansowany / Wydajność)
    upower.enable = true; # Odczyt stanu baterii i zasilania
    fwupd.enable = true; # Aktualizacje firmware/BIOS prosto z KDE Discover (opcjonalne)
    gvfs.enable = true; # Montowanie pendrive'ów, telefonów (MTP) i udziałów sieciowych w Dolphinie
    tumbler.enable = true; # Miniaturki plików w menedżerze plików
  };

  # Programs enable.
  programs = {
    firefox.enable = true;
    steam.enable = true;
    gamescope.enable = true;
  };

  # Packages.
  environment.systemPackages = with pkgs; [
    baobab
    blanket
    btop
    collision
    dconf-editor
    dialect
    discord
    fastfetch
    fragments
    git
    gnome-boxes
    gnome-calculator
    gnome-calendar
    gnome-clocks
    gnome-connections
    gnome-console
    gnome-disk-utility
    gnome-logs
    gnome-text-editor
    go
    keypunch
    micro
    nautilus
    obs-studio
    php
    protontricks
    resources
    snapshot
    spotify
    sqlite
    tldr
    tree
    vlc
    vscode
    wget
    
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
    ];
  
  # Flatpak. 
  services.flatpak = {
    enable = true;
    uninstallUnmanaged = true;
    packages = [
      "org.vinegarhq.Sober"
      "org.jdownloader.JDownloader"
    ];
  };

  # System state version.
  system.stateVersion = "26.05";
}
