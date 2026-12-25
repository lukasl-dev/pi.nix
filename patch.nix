{ pkgs }:

# Temporary downstream workarounds, applied in the extracted upstream source
# before generating lockfiles. Remove each block once upstream makes it redundant.
pkgs.writeShellApplication {
  name = "pi-patch";
  runtimeInputs = [ pkgs.nodejs ];
  text = # bash
    ''
      # Miniflare pins ws to 8.21.0, so audit fix cannot resolve
      # GHSA-37g9-w4hg-h9qr. Limit the workarounds to the releases we package
      # so they cannot override a newer upstream fix.
      version=$(node -p 'require("./packages/coding-agent/package.json").version')
      if [[ "$version" == 1.8.0 || "$version" == 1.10.0 ]]; then
        npm pkg set overrides.ws=8.23.0
        # The exact runtime pin blocks npm from applying GHSA-3924-r96c-gp9w's fix.
        npm pkg set dependencies.minimatch=11.0.10 --workspace=packages/coding-agent
      fi
      if [[ "$version" == 1.10.0 ]]; then
        # marked-cjk-friendly and the TUI must resolve the same Marked types.
        npm pkg set overrides.marked=18.3.0
        npm pkg set dependencies.marked=18.3.0 --workspace=packages/tui
      fi
      if [[ "$version" == 1.11.0 ]]; then
        # Exact pins block the fix for GHSA-rfgr-cjwv-66j6. Patch the
        # manifests so the generated locks also match the offline builds.
        npm pkg set dependencies.semver=7.8.6 --workspace=packages/coding-agent --workspace=apps/roam
      fi
    '';
}
