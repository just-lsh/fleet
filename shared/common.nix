{
  inputs,
  outputs,
  lib,
  pkgs,
  ...
}:
let
  wine = pkgs.wineWow64Packages.stableFull;
in
{
  imports = [
    ./sops.nix
    ./ssh.nix
    ./cliproxyapi.nix
    ./containers.nix
    inputs.home-manager.nixosModules.home-manager
  ];

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "len" ];
    };

    optimise = {
      automatic = true;
      dates = "weekly";
    };
  };

  boot.binfmt = {
    emulatedSystems = [
      "aarch64-linux"
      "armv7l-linux"
      "riscv64-linux"
    ];
    preferStaticEmulators = true;

    # Run Windows executables through wine. Registered by hand rather than
    # through emulatedSystems, which would use a minimal wine and make Nix
    # treat Windows as a build platform.
    registrations.windows = {
      magicOrExtension = "MZ";
      interpreter = lib.getExe' wine "wine";
    };
  };

  programs.nh = {
    enable = true;
    flake = "/home/len/fleet";
    clean = {
      enable = true;
      dates = "weekly";
      extraArgs = "--keep 5 --keep-since 30d";
    };
  };

  nixpkgs = {
    overlays = [
      outputs.overlays.additions
      outputs.overlays.modifications
    ];
    config.allowUnfree = true;
  };

  programs.nix-ld = {
    enable = true;
    # T3 Code downloads a Chrome headless shell for its preview browser that
    # links against these. https://github.com/pingdotgg/t3code/issues/16871
    libraries = with pkgs; [
      alsa-lib
      at-spi2-core
      dbus
      expat
      glib
      libgbm
      libx11
      libxcb
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxkbcommon
      libxrandr
      nspr
      nss
      systemd
    ];
  };

  time.timeZone = "Europe/Berlin";

  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "de_DE.UTF-8";
    LC_IDENTIFICATION = "de_DE.UTF-8";
    LC_MEASUREMENT = "de_DE.UTF-8";
    LC_MONETARY = "de_DE.UTF-8";
    LC_NAME = "de_DE.UTF-8";
    LC_NUMERIC = "de_DE.UTF-8";
    LC_PAPER = "de_DE.UTF-8";
    LC_TELEPHONE = "de_DE.UTF-8";
    LC_TIME = "de_DE.UTF-8";
  };

  networking = {
    networkmanager.enable = true;
    firewall.enable = true;
  };

  # facter turns on dhcpcd for every interface it detected, which then fights
  # NetworkManager over the same interfaces and crashes when it's restarted.
  hardware.facter.detected.dhcp.enable = false;

  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  users.users.len = {
    isNormalUser = true;
    description = "len";
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs; };
    backupFileExtension = "backup";
    overwriteBackup = true;
    users.len = ../home/config.nix;
  };

  environment.localBinInPath = true;

  environment.variables.EDITOR = lib.getExe pkgs.helix;

  users.defaultUserShell = pkgs.zsh;

  programs.zsh.enable = true;

  environment.pathsToLink = [ "/share/zsh" ];

  programs.git.enable = true;

  environment.systemPackages = with pkgs; [
    git
    jujutsu
    zsh
    just
    nixd
    nil
    nixfmt
    sops
    nodejs
    pnpm
    python3
    uv
    gcc
    gnumake
    cmake
    pkg-config
    binutils
    gdb
    autoconf
    automake
    libtool
    gnupatch
    file
    curl
    wget
    unzip
    wine
    winetricks
    qemu-user
  ];
}
