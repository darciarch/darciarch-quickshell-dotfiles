# NixOS module with everything this Quickshell config needs.
#
# Import it in /etc/nixos/configuration.nix and run `sudo nixos-rebuild switch`:
#
#   imports = [ /home/<you>/.config/quickshell/installation/nix/module.nix ];
#
# With a flake, copy this file into your flake and import it from there.
{ pkgs, ... }:

let
  # URW Gothic from the URW base 35 fonts (nixpkgs packages only the older
  # Type 1 versions, which are called "URW Gothic L")
  urwGothic = pkgs.runCommand "urw-gothic-20200910" { } (
    ''
      mkdir -p $out/share/fonts/opentype
    ''
    + pkgs.lib.concatMapStrings
      (font: ''
        cp ${pkgs.fetchurl {
          url = "https://raw.githubusercontent.com/ArtifexSoftware/urw-base35-fonts/20200910/fonts/${font.name}.otf";
          inherit (font) hash;
        }} $out/share/fonts/opentype/${font.name}.otf
      '')
      [
        { name = "URWGothic-Book"; hash = "sha256-BDGDFs7imVCAURDJyJSe6hie9VdRMogfTU1+A+UpmQM="; }
        { name = "URWGothic-BookOblique"; hash = "sha256-7E6UdzSVD9NEkY5WC8itDF2LF9CrSFOYiCTxO5935T8="; }
        { name = "URWGothic-Demi"; hash = "sha256-WwCUEM9SMdyx5FsVXBr+3Pxj2CBC/YxBTQ3XcFyfu64="; }
        { name = "URWGothic-DemiOblique"; hash = "sha256-1Xq6ptQHGM+/c1rVAIDQsJXnGU5FGZLgJ4anwBE9s1w="; }
      ]
  );
in
{
  programs.hyprland.enable = true;

  # Audio and the equalizer
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  # The network, Bluetooth and battery panels. NetworkManager cannot run together
  # with networking.wireless (wpa_supplicant); turn that off if you use it.
  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = true;
  services.upower.enable = true;

  environment.systemPackages = with pkgs; [
    quickshell
    hyprpaper
    hyprlock
    (python3.withPackages (ps: [ ps.numpy ps.pillow ])) # wallpaper colours, spectrum
    pipewire # pw-cli, pw-record
    curl
    jq
    iproute2
    libnotify
    git
    yaru-theme # the Yaru-dark icons
  ];

  fonts.packages = with pkgs; [
    urwGothic
    ubuntu-sans
    nerd-fonts.jetbrains-mono
  ];
}
