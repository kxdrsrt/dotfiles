{ lib, pkgs, ... }:

{
  nix-homebrew.taps."local/homebrew-openscreens" = pkgs.writeTextDir "Casks/openscreens.rb" ''
    cask "openscreens" do
      version "1.3.0"
      sha256 "4432fce4051a705ec1be1e63f894f67a5f4922b81098164fdce7100d4eb0fb2a"

      url "https://github.com/burakgon/OpenScreens/releases/download/v#{version}/OpenScreens-#{version}.dmg"
      name "OpenScreens"
      desc "Remote desktop client for Mac, iPhone, and iPad"
      homepage "https://github.com/burakgon/OpenScreens"

      livecheck do
        url :url
        strategy :github_latest
      end

      auto_updates true
      depends_on macos: :tahoe

      app "OpenScreens.app"
    end
  '';

  homebrew.taps = [
    (
      {
        name = "local/openscreens";
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isAarch64 { trusted = true; }
    )
  ];
}
