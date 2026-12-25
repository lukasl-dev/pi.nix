# pi.nix

<p align="center">
  <a href="https://lukasl-dev.github.io/pi.nix/">
    <img src="https://img.shields.io/badge/docs-options-5277C3?style=for-the-badge&logo=nixos&logoColor=white" alt="Options">
  </a>
  <a href="https://app.cachix.org/cache/pi">
    <img src="https://img.shields.io/badge/cache-Cachix-5277C3?style=for-the-badge&logo=nixos&logoColor=white" alt="Cachix cache">
  </a>
</p>

A Nix flake for [pi](https://github.com/earendil-works/pi), the terminal coding agent.

- packages for `nix run` and `nix build` (npm by default, Bun if you prefer)
- NixOS and Home Manager modules
- an overlay exposing `pkgs.pi-coding-agent` and `pkgs.pi-coding-agent-bun`
- `lib.mkCodingAgent` for building a configured wrapper

> [!IMPORTANT]
> This is not the official Nix flake for pi (~~there isn't one~~). ~~See [earendil-works/pi#2310](https://github.com/earendil-works/pi/issues/2310) for context.~~
>
> [There's one now!](https://github.com/earendil-works/pi/pull/9137)

## Platforms

| System | Nixpkgs source | Support |
| --- | --- | --- |
| `aarch64-darwin` | `nixos-unstable` | Current |
| `aarch64-linux` | `nixos-unstable` | Current |
| `x86_64-linux` | `nixos-unstable` | Current |
| `x86_64-darwin` | `nixpkgs-26.05-darwin` | Legacy, through the end of 2026 |

Nixpkgs 26.11 dropped support for Intel Macs. The last branch to support them
receives security fixes through the end of 2026.

Keep `nixpkgs-x86_64-darwin` pinned. The main input can follow your own Nixpkgs:

```nix
inputs.pi.inputs.nixpkgs.follows = "nixpkgs";
```

## Quick start

```bash
nix run github:lukasl-dev/pi.nix --accept-flake-config
```

Or build the default npm package locally:

```bash
nix build .#coding-agent --accept-flake-config
```

For the Bun variant:

```bash
nix build .#coding-agent-bun --accept-flake-config
```

## Usage

Add pi.nix to your flake inputs:

```nix
{
  inputs.pi.url = "github:lukasl-dev/pi.nix";
}
```

### Binary cache

Builds go to [pi.cachix.org](https://pi.cachix.org). The Bun toolchain comes
from the nix-community cache used by `bun2nix`.

The flake lists both caches and their public keys in `nixConfig`. Use
`--accept-flake-config` or configure them yourself:

```nix
nix.settings = {
  extra-substituters = [
    "https://pi.cachix.org"
    "https://nix-community.cachix.org"
  ];
  extra-trusted-public-keys = [
    "pi.cachix.org-1:lGeoGJaZ5ZDabuRzkcD5EBTNnDM4HJ1vqeOxlWk1Flk="
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
  ];
};
```

### NixOS

```nix
{ inputs, config, ... }:
{
  imports = [ inputs.pi.nixosModules.default ];

  programs.pi.coding-agent = {
    enable = true;
    # rules = ''Be concise.'';
    # skills = [ ./skills/my-skill ];
    # extensions = [ ./extensions/my-extension.ts ];
    # themes = [ ./themes/catppuccin-mocha.json ];
    # promptTemplates = [ ./prompts ];
    # models = ./models.json;
    # settings = {
    #   model = "gpt-5";
    # };
    # mcp.mcpServers.docs.url = "https://example.com/mcp";
    # jail.enable = true;
    # extraArgs = [ "--provider" "openai" "--model" "gpt-5" ];
    # environment.PI_CODING_AGENT_DIR.value = "/path/to/pi-agent";
    # environment.OPENAI_API_KEY.file = config.sops.secrets.openai-api-key.path;
  };
}
```

### Home Manager

```nix
{ inputs, config, ... }:
{
  imports = [ inputs.pi.homeModules.default ];

  programs.pi.coding-agent = {
    enable = true;
    # rules = ''Be concise.'';
    # skills = [ ./skills/my-skill ];
    # models = ./models.json;
    # settings.model = "gpt-5";
    # environment.PI_CODING_AGENT_DIR.value = "${config.home.homeDirectory}/.pi/agent";
    # environment.OPENAI_API_KEY.file = config.sops.secrets.openai-api-key.path;
  };
}
```

### Overlay

```nix
{ inputs, pkgs, ... }:
{
  nixpkgs.overlays = [ inputs.pi.overlays.default ];
  environment.systemPackages = [
    pkgs.pi-coding-agent
    # or pkgs.pi-coding-agent-bun
  ];
}
```

### Custom package

```nix
{ inputs, pkgs, ... }:
let
  pi = inputs.pi.lib.mkCodingAgent {
    inherit pkgs;
    modules = [{
      pi.coding-agent = {
        rules = ''Be concise.'';
        skills = [ ./skills/my-skill ];
        extraArgs = [ "--provider" "openai" "--model" "gpt-5" ];
      };
    }];
  };
in
pi.package
```

### MCP servers

Write [Pi's `mcp.json`](https://pi.dev/docs/latest/mcp) as a Nix attribute set.
The module neither renames fields nor imposes a schema:

```nix
programs.pi.coding-agent.mcp = {
  mcpServers = {
    filesystem = {
      command = "npx";
      args = [ "-y" "@modelcontextprotocol/server-filesystem" "." ];
    };
    docs = {
      url = "https://example.com/mcp";
      headers.Authorization = "Bearer \${DOCS_TOKEN}";
      exposure = "direct";
    };
  };
};
```

On each run, the wrapper recursively merges `mcp` into the agent directory's
`mcp.json`, just as it does for `settings`. The directory defaults to
`~/.pi/agent`. Override it with `environment.PI_CODING_AGENT_DIR`.

Declared values win. Other servers, fields and top-level settings stay put.
Removing a declaration won't delete the saved value. An empty `{ }` leaves
the file untouched.

Literal secrets end up in the world-readable Nix store. Use environment
references like `DOCS_TOKEN` above or command references instead.

For stdio servers, put the executable on `PATH` or use an absolute Nix package
path. If you use the jail, expose the server's dependencies there too.

### Jail

On Linux, pi can run in a [jail.nix](https://sr.ht/~alexdavid/jail.nix/)
bubblewrap sandbox:

```nix
programs.pi.coding-agent.jail.enable = true;
```

By default, the jail has network access and a writable working directory.
On NixOS-WSL it also exposes WSL's generated `/mnt/wsl/resolv.conf` for DNS.

The jail always mounts `PI_CODING_AGENT_DIR` (normally `~/.pi/agent`)
read-write, even with custom permissions. Other home files and host tools
outside the package closure are not exposed by default.

Use `jail.extraPermissions` to expose more tools or files:

```nix
programs.pi.coding-agent.jail.extraPermissions = combinators: with combinators; [
  # Add custom tools and their runtime closures to the jailed PATH.
  (add-pkg-deps [
    pkgs.jq
    pkgs.gnumake
    pkgs.python3
  ])

  # Expose additional host files explicitly.
  (try-readonly (noescape "~/.gitconfig"))
];
```

For compilers, runtimes and other tools, prefer `add-pkg-deps`. It adds each
package's `bin` directory to `PATH` and exposes its runtime closure in the jail.

To replace the defaults, set `jail.permissions` instead. For example,
`jail.permissions = c: [ c.mount-cwd ];` keeps the working directory writable
without granting network access. If you set both options, pi appends
`jail.extraPermissions` to your custom list.

See [Terminal resizing with the jail enabled](#terminal-resizing-with-the-jail-enabled)
if Pi does not redraw after you resize a window or pane.

### Selecting the Bun package

NixOS and Home Manager use the npm build by default. To use Bun instead:

```nix
{ inputs, pkgs, ... }:
{
  programs.pi.coding-agent.package = inputs.pi.packages.${pkgs.system}.coding-agent-bun;
}
```

## Options

Common options under `programs.pi.coding-agent` or `pi.coding-agent`
([full option reference](https://lukasl-dev.github.io/pi.nix/)):

- `enable`
- `package`
- `rules`
- `skills`
- `extensions`
- `themes`
- `promptTemplates`
- `models`
- `jail.enable`
- `jail.permissions`
- `jail.extraPermissions`
- `extraArgs`
- `environment`
- `settings`
- `mcp`

Build the reference locally:

```sh
nix build .#docs-md
nix build .#docs-html
```

The Markdown build writes `result/index.md`; the HTML build writes
`result/index.html`.

## Troubleshooting

### Terminal resizing with the jail enabled

On Linux, Pi may keep drawing at the old size after you resize its terminal
window or tmux pane ([#23](https://github.com/lukasl-dev/pi.nix/issues/23)).
By default, Bubblewrap starts Pi in a separate session (`--new-session`).
Pi then misses the terminal's resize signal (`SIGWINCH`).

To keep terminal isolation, resize the window or pane before starting Pi,
or restart Pi after resizing.

**Security trade-off:** `no-new-session` disables this
[terminal isolation safeguard](https://github.com/containers/bubblewrap#limitations).
If the host allows it, jailed processes could inject input into your terminal.
Keep the default if you rely on that protection.

To opt out and restore resize notifications, add this to your NixOS or Home
Manager configuration with the jail enabled:

```nix
programs.pi.coding-agent.jail.extraPermissions = c: [
  c.no-new-session
];
```

If you already set `jail.extraPermissions`, add `c.no-new-session` to that list.

## Maintenance

### Daily updates

Two workflows run daily. Both build the npm and Bun packages before publishing:

- **Packages:** `nix run .#sync` updates the package. The workflow refreshes
  the model catalogue only when the upstream version changes, then scans
  dependencies before building. An incompatible catalogue fails the build.
- **Models:** `nix run .#regenerate-models` uses the packaged Pi version and
  committed locks. Only `ai/` may change. This workflow skips security scans
  and npm auditing. Regular CI also skips its security job for model-only
  changes, but not for mixed changes.

Locally, `nix run .#update` runs both generators in sequence.

The workflows share a concurrency group. Only one run can execute at a time,
and GitHub normally keeps just one pending run. A newer run can displace a
pending run from either workflow.

Each run checks out the current default branch. If the branch advances during
validation, publication fails. Rerun the update. Version bumps use the upstream
version as the Git tag.

### Patches and lockfiles

The updater applies the workarounds in `patch.nix` before regenerating the npm
and Bun lockfiles. Both builds apply the same patches and use the committed
locks offline. Remove each workaround once upstream fixes it.

Before generating dependency caches, the updater runs `npm audit fix` and
`bun audit fix`. npm tolerates unresolved advisories. Bun allows only the
workspace exceptions in `osv-scanner-workspace.toml`. If a Bun fix changes a
package manifest, patch the source explicitly. Builds don't use the copies
modified by the audit.

Separate scans of the runtime lock and both workspace locks block publication
on failure. Exceptions for build tools or examples never apply to the runtime.

### Runtime dependencies

Both builders compile with the full workspace dependencies, then pack the
public workspace packages. Upstream's install-lock generator derives the
runtime lock in `coding-agent/install-lock/` from our updated npm workspace lock.

For both builds, npm installs only the coding agent's runtime dependencies
offline. The Bun variant still compiles and runs with Bun. Both packages keep
the docs, examples and assets, but omit development tools and dependencies
needed only by example extensions.
