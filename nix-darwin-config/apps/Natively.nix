{ lib, pkgs, ... }:

{
  # Upstream's documented tap (Natively-AI-assistant/homebrew-tap) does not exist, so the
  # cask from the app repo (packaging/homebrew/Casks, stale at 2.8.8) is kept in a local tap.
  # The app updates itself (auto_updates), so the pinned version only matters for fresh installs.
  nix-homebrew.taps."local/homebrew-natively" = pkgs.writeTextDir "Casks/natively.rb" ''
    cask "natively" do
      arch arm: "-arm64"

      version "3.1.0"
      sha256 arm:   "1c5cf01b76a955c23b2edb05a3fac4872ca75bc2603a0c7a4e8689ee2e2124eb",
             intel: "3f6881881e18a6fd0ee7c01b2bc0408b0ed21c8935516d70723282c5cc5f6d57"

      url "https://github.com/Natively-AI-assistant/natively-cluely-ai-assistant/releases/download/v#{version}/Natively-#{version}#{arch}.dmg"
      name "Natively"
      desc "AI meeting assistant, interview copilot, and note taker"
      homepage "https://natively.software/"

      livecheck do
        url :url
        strategy :github_latest
      end

      auto_updates true
      depends_on macos: :monterey

      app "Natively.app"

      zap trash: [
        "~/Library/Application Support/natively",
        "~/Library/Caches/natively",
        "~/Library/Caches/natively-updater",
        "~/Library/Logs/natively",
        "~/Library/Preferences/com.electron.meeting-notes.plist",
        "~/Library/Saved Application State/com.electron.meeting-notes.savedState",
      ]
    end
  '';

  homebrew.taps = [
    (
      {
        name = "local/natively";
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isAarch64 { trusted = true; }
    )
  ];
}
