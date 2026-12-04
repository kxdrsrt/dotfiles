{ ... }:

{
  imports = [
    # ./Jackett.nix
    ./OpenScreens.nix
    ./Natively.nix
    ./Raycast.nix
    ./Rectangle.nix
    ./VSCode.nix

    # System apps with dedicated folder and default.nix
    ./system
  ];
}
