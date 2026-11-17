{ inputs, pkgs, ... }:
let
  # Interpolate so the image is copied into the store and kept alive by the
  # generation; a bare path gets toString-ed by plasma-manager without a
  # store reference, and the image disappears on the next garbage collection.
  wallpaper = "${../../assets/wallpaper/dark/3440x1440.png}";
in
{
  imports = [
    inputs.disko.nixosModules.disko
    ./disk.nix
    ./lore.nix
    ../../shared/common.nix
    ../../shared/desktop.nix
  ];

  hardware.facter.reportPath = ./facter.json;

  swapDevices = [ ];

  boot.initrd.availableKernelModules = [ "usb_storage" ];

  services.fstrim.enable = true;

  services.udev.packages = [
    (pkgs.writeTextFile {
      name = "nuphy-udev-rules";
      destination = "/etc/udev/rules.d/60-nuphy.rules";
      text = ''
        KERNEL=="hidraw*", ATTRS{idVendor}=="19f5", TAG+="uaccess"
        SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTRS{idVendor}=="19f5", TAG+="uaccess"
      '';
    })
  ];

  home-manager.users.len.programs.plasma = {
    workspace.wallpaper = wallpaper;
    kscreenlocker.appearance.wallpaper = wallpaper;
  };

  environment.etc."plasmalogin.conf.d/50-wallpaper.conf".text = ''
    [Greeter][Wallpaper][org.kde.image][General]
    Image=file://${wallpaper}
  '';

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.graphics.enable = true;

  # World of Warcraft runs through Battle.net under GE-Proton in Steam
  programs.steam.extraCompatPackages = [ pkgs.proton-ge-bin ];
  programs.gamemode.enable = true;
  environment.systemPackages = [ pkgs.mangohud ];

  hardware.nvidia = {
    prime = {
      sync.enable = false;
      offload.enable = false;
      reverseSync.enable = false;
    };
    open = true;
    modesetting.enable = true;
    powerManagement.enable = true;
  };

  boot.loader = {
    timeout = 2 * 60;
    efi.canTouchEfiVariables = true;
    limine = {
      enable = true;
      maxGenerations = 4;
      extraConfig = ''
        default_entry: Windows
      '';
      extraEntries = ''
        /Windows
          protocol: efi
          path: uuid(f94dc70e-5fb0-4083-9c9c-e1a933a8bd94):/EFI/Microsoft/Boot/bootmgfw.efi
      '';
    };
  };

  networking.hostName = "workstation";

  system.stateVersion = "25.11";
}
