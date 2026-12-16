{
  lib,
  stdenvNoCC,
  fetchPnpmDeps,
  pnpmConfigHook,
  pnpm_11,
}:

stdenvNoCC.mkDerivation {
  pname = "opencode-plugin-claude-hooks";
  version = "1.0.0";

  src = ./.;

  pnpmDeps = fetchPnpmDeps {
    pname = "opencode-plugin-claude-hooks";
    version = "1.0.0";
    src = ./.;
    fetcherVersion = 4;
    hash = "sha256-mo+7ifYKsd/7dViw9ogCJYDOAOH4eQouHh7vThFF6K8=";
  };

  nativeBuildInputs = [
    pnpmConfigHook
    pnpm_11
  ];

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp index.js package.json pnpm-lock.yaml $out/
    cp -rL node_modules $out/
  '';

  meta = {
    description = "OpenCode plugin dispatching Claude Code hooks from .claude/settings.json";
  };
}
