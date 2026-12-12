{
  perSystem =
    { config, pkgs, ... }:
    {
      packages = {
        opencode-plugin-claude-hooks = pkgs.callPackage ./package.nix { };
        default = config.packages.opencode-plugin-claude-hooks;
      };
    };

  flake.homeManagerModules =
    let
      homeManagerModule =
        { pkgs, ... }:
        {
          home.file.".config/opencode/plugins/claude-hooks".source = pkgs.callPackage ./package.nix { };
        };
    in
    {
      default = homeManagerModule;
      opencode-plugin-claude-hooks = homeManagerModule;
    };
}
