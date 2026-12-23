{ config, pkgs, lib, ... }:
{
  # AI.
  # Ollama.
  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;
    loadModels = [ "huihui_ai/qwen3-abliterated:8b" ];

    host = "0.0.0.0";
    port = 11434;
    openFirewall = true;

    rocmOverrideGfx = "11.0.2";

    environmentVariables = {
      OLLAMA_KEEP_ALIVE = "5m";
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_VULKAN = "0";
      HIP_VISIBLE_DEVICES = "0";
    };
  };

  # Open Web UI
  services.open-webui = {
    enable = true;
    host = "0.0.0.0";
    port = 1111;
    openFirewall = true;

    environment = {
      OLLAMA_BASE_URL = "http://127.0.0.1:11434";
      OLLAMA_API_BASE_URL = "http://127.0.0.1:11434";
      ANONYMIZED_TELEMETRY = "False";
    };
  };

  # Nie startuj samo na bootcie
  systemd.services.ollama = {
    wantedBy = lib.mkForce [ ];
    after = [ "network-online.target" "systemd-udev-settle.service" ];
    wants = [ "network-online.target" "systemd-udev-settle.service" ];
  };

  systemd.services.open-webui = {
    wantedBy = lib.mkForce [ ];
  };

  # Komendy do włączania / wyłączania / sprawdzania statusu
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "ai-on" ''
      set -e
      sudo systemctl start ollama open-webui
      echo "AI włączone (Ollama: 11434, WebUI: 1111)"
    '')
    (pkgs.writeShellScriptBin "ai-off" ''
      sudo systemctl stop open-webui ollama
      echo "AI wyłączone"
    '')
    (pkgs.writeShellScriptBin "ai-status" ''
      systemctl status --no-pager ollama open-webui
    '')
  ];
}
