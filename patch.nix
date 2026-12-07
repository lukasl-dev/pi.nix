{ pkgs }:

# Temporary downstream workarounds, applied in the extracted upstream source
# before generating lockfiles. Remove each block once upstream makes it redundant.
pkgs.writeShellApplication {
  name = "pi-patch";
  runtimeInputs = [ pkgs.nodejs ];
  text = # bash
    ''
      # Miniflare pins ws to 8.21.0, so audit fix cannot resolve
      # GHSA-37g9-w4hg-h9qr in the Pi 1.8.0 workspace. Scope the override to
      # this release so it cannot hide a newer upstream dependency update.
      version=$(node -p 'require("./packages/coding-agent/package.json").version')
      if [[ "$version" == 1.8.0 ]]; then
        npm pkg set overrides.ws=8.23.0
        # The exact runtime pin blocks npm from applying GHSA-3924-r96c-gp9w's fix.
        npm pkg set dependencies.minimatch=11.0.10 --workspace=packages/coding-agent
      fi
    '';
}
