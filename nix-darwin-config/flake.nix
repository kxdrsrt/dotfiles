{
  description = "Nix-darwin configuration";

  # Inputs: external flakes used by this configuration.
  inputs = {
    # Unstable channel — matches nix-darwin master branch.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # nixpkgs 25.11 for Intel Macs — modern nixpkgs-unstable packages target
    # macOS 14+ and crash on Ventura (13) / OCLP installs, so Intel hosts pin a
    # released stable channel. NOTE: verify on the Intel host before deploying —
    # if 25.11 also requires macOS 14+, fall back to nixpkgs-25.05-darwin.
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixpkgs-25.11-darwin";

    # nix-darwin provides the darwinSystem helper used to build a macOS config.
    # nix-darwin's branch MUST match the nixpkgs branch it is built against:
    #   master           ↔ nixpkgs-unstable        (ARM hosts)
    #   nix-darwin-25.11 ↔ nixpkgs-25.11-darwin    (Intel hosts)
    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # Release-matched nix-darwin for Intel hosts pinned to the stable channel.
    nix-darwin-stable.url = "github:nix-darwin/nix-darwin/nix-darwin-25.11";
    nix-darwin-stable.inputs.nixpkgs.follows = "nixpkgs-stable";

    # Optional helper to integrate Homebrew packages via Nix
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Expose brew-src as a direct input so we can update it independently
    # with `nix flake update brew-src` when a new macOS version is released
    # and nix-homebrew's own pinned copy is too old to recognise it.
    brew-src = {
      url = "github:Homebrew/brew";
      flake = false;
    };
    nix-homebrew.inputs.brew-src.follows = "brew-src";
  };

  outputs =
    {
      self,
      nix-darwin,
      nix-darwin-stable,
      nixpkgs,
      nixpkgs-stable,
      nix-homebrew,
      ...
    }:
    let
      # ── Shared Modules ───────────────────────────────────────────────────────
      # Modules applied to every host. Host-specific overrides
      # (dock apps, extra casks, etc.) live in hosts/<hostname>.nix.
      sharedModules = [
        ./apps/default.nix # Default app set (e.g. browsers, communication, media)
        ./homebrew-mas-global.nix # Global Homebrew configuration for GUI apps and Mac App Store
        ./keyboard-shortcuts.nix # Custom keyboard shortcuts
        ./packages.nix # System-level packages (e.g. command-line tools, daemons)
        ./spotx.nix # SpotX — custom Spotify patch with enhanced features
        ./system-settings.nix # Custom system settings (e.g. trackpad, mouse, display)

        # nix-homebrew base module — per-host configuration is generated below
        nix-homebrew.darwinModules.nix-homebrew
      ];

      # ── Host Profiles ──────────────────────────────────────────────────────
      # The flake key must match the machine's LocalHostName (or be passed to
      # redeploy.sh as an argument).
      #   deviceType   – device model label (e.g. "Mac", "iMac", "MacBook Pro")
      #                  combined with username → hostLabel = "{user}'s {deviceType}"
      #   system       – "aarch64-darwin" (Apple Silicon) or "x86_64-darwin" (Intel)
      #   user         – macOS account name on that machine
      #   extraModules – optional additional Nix modules
      hosts = {
        "Ks-Mac" = {
          deviceType = "Mac";
          system = "aarch64-darwin";
          user = "k";
        };
        "iMac" = {
          deviceType = "iMac";
          system = "x86_64-darwin";
          user = "k";
        };
        "MacBookPro" = {
          deviceType = "MacBook Pro";
          system = "x86_64-darwin";
          user = "k";
        };
      };

      # ── mkHost Helper ─────────────────────────────────────────────────────────
      mkHost =
        hostname:
        {
          deviceType,
          system,
          user,
          extraModules ? [ ],
        }:
        let
          hostLabel = "${user}'s ${deviceType}";
          isARM = system == "aarch64-darwin"; # true on Apple Silicon (M-series), false on Intel
          brewPath = if isARM then "/opt/homebrew/bin/brew" else "/usr/local/bin/brew";
          # Determinate Nix (ARM) manages its own daemon → nix.enable = false
          # Vanilla Nix (Intel) needs nix-darwin to manage it → nix.enable = true
          nixEnabled = !isARM;
          # nixpkgs-unstable packages target macOS 14+; Intel hosts on Ventura need 25.11
          pkgsSource = if isARM then nixpkgs else nixpkgs-stable;
          # nix-darwin branch must match the nixpkgs branch (see inputs above)
          darwinSystem = if isARM then nix-darwin.lib.darwinSystem else nix-darwin-stable.lib.darwinSystem;
        in
        darwinSystem {
          inherit system;
          specialArgs = {
            inherit user hostname hostLabel;
          };
          modules =
            sharedModules
            ++ extraModules
            ++ [
              # Host-specific settings (dock apps, extra casks …)
              ./hosts/${hostname}.nix

              # Platform, Homebrew, Nix daemon, overlays — all derived from the host profile
              (
                { lib, ... }:
                {
                  # ARM → nixpkgs-unstable; Intel → nixpkgs-25.11 (released stable)
                  nixpkgs.pkgs = import pkgsSource {
                    inherit system;
                    config.allowUnfree = true;
                  };

                  nix-homebrew = {
                    enable = true;
                    enableRosetta = false;
                    inherit user;
                    autoMigrate = true;
                  };

                  environment.etc."sudoers.d/10-homebrew-nopasswd".text = ''
                    ${user} ALL=(ALL) NOPASSWD: ${brewPath}
                  '';

                  # Ensure ARM Homebrew (/opt/homebrew) takes precedence over any
                  # residual Intel Homebrew installation at /usr/local.
                  environment.systemPath = lib.optionals isARM [
                    "/opt/homebrew/bin"
                    "/opt/homebrew/sbin"
                  ];

                  nix.enable = nixEnabled;
                  nix.settings.experimental-features = lib.mkIf nixEnabled [
                    "nix-command"
                    "flakes"
                  ];

                  system.configurationRevision = self.rev or self.dirtyRev or null;
                  system.stateVersion = 6;
                }
              )
            ];
        };

      # ── Dev tooling: `nix fmt` and `nix flake check` ──────────────────────────
      devSystems = [
        "aarch64-darwin"
        "x86_64-darwin"
      ];
      forDevSystems = f: nixpkgs.lib.genAttrs devSystems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      darwinConfigurations = builtins.mapAttrs mkHost hosts;

      formatter = forDevSystems (pkgs: pkgs.nixfmt-tree);

      checks = forDevSystems (pkgs: {
        nixfmt =
          pkgs.runCommand "check-nixfmt"
            {
              nativeBuildInputs = [
                pkgs.nixfmt
                pkgs.findutils
              ];
            }
            ''
              find ${./.} -name '*.nix' -print0 | xargs -0 nixfmt --check
              touch $out
            '';
        statix = pkgs.runCommand "check-statix" { nativeBuildInputs = [ pkgs.statix ]; } ''
          statix check --config ${./statix.toml} ${./.}
          touch $out
        '';
        deadnix = pkgs.runCommand "check-deadnix" { nativeBuildInputs = [ pkgs.deadnix ]; } ''
          deadnix --fail ${./.}
          touch $out
        '';
      });
    };
}
