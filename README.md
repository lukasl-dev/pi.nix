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

It provides:

- packages for `nix run` / `nix build`
- a default npm-built package and an optional Bun-built variant
- NixOS and Home Manager modules
- an overlay exposing `pkgs.pi-coding-agent` and `pkgs.pi-coding-agent-bun`
- `lib.mkCodingAgent` for building a configured wrapper

> [!IMPORTANT]
> This is not the official Nix flake for pi (~~there isn't one~~). ~~See [earendil-works/pi#2310](https://github.com/earendil-works/pi/issues/2310) for context.~~
>
> [There's one now!](https://github.com/earendil-works/pi/pull/9137)

## Platforms

The flake supports Linux and macOS on the following architectures:

| System | Nixpkgs source | Support |
| --- | --- | --- |
| `aarch64-darwin` | `nixos-unstable` | Current |
| `aarch64-linux` | `nixos-unstable` | Current |
| `x86_64-linux` | `nixos-unstable` | Current |
| `x86_64-darwin` | `nixpkgs-26.05-darwin` | Legacy, through the end of 2026 |

Nixpkgs 26.11 dropped Intel macOS support, while Apple Silicon macOS remains
supported normally. Intel Macs use Nixpkgs's final supported Darwin branch,
which receives security fixes through the end of 2026. 

Consumers may make the primary `nixpkgs` input follow their own current
Nixpkgs. The dedicated Intel-Darwin input should remain pinned:

```nix
inputs.pi.inputs.nixpkgs.follows = "nixpkgs";
```

## Quick start

```bash
nix run github:lukasl-dev/pi.nix --accept-flake-config
```

Or build it locally:

```bash
nix build .#coding-agent --accept-flake-config
```

To build the Bun-based variant instead:

```bash
nix build .#coding-agent-bun --accept-flake-config
```

## Usage

```nix
{
  inputs.pi.url = "github:lukasl-dev/pi.nix";
}
```

### Binary cache

Build results are pushed to [pi.cachix.org](https://pi.cachix.org), and the Bun toolchain is fetched through the nix-community cache used by `bun2nix`. The flake declares both substituters and public keys via `nixConfig`, so consumers can use `--accept-flake-config` or configure them explicitly:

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

`mcp` accepts an open-ended JSON attribute set matching
[Pi's `mcp.json` format](https://pi.dev/docs/latest/mcp), without field translation
or a fixed schema:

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

Like `settings`, it recursively merges into the agent directory's `mcp.json` on
each invocation (default `~/.pi/agent`, overridden by
`environment.PI_CODING_AGENT_DIR`). Declared values win; undeclared servers,
fields and top-level settings remain. Removing a declaration does not delete its
persisted value; `{ }` leaves the file untouched.

Use environment references (as above) or command references for credentials:
literal secrets enter the world-readable Nix store. Stdio executables need a
`PATH` entry or absolute Nix package path; jailed setups must expose their
dependencies.

### Jail

On Linux, pi can run in a [jail.nix](https://sr.ht/~alexdavid/jail.nix/)
bubblewrap sandbox:

```nix
programs.pi.coding-agent.jail.enable = true;
```

By default, the jail has network access and a writable current directory. On
NixOS-WSL, WSL's generated `/mnt/wsl/resolv.conf` is also exposed so DNS works
inside the jail. Pi's `PI_CODING_AGENT_DIR` (defaulting to `~/.pi/agent`) is
always mounted read-write, even when custom permissions are used. The rest of
the real home directory and host tools outside the package closure remain
inaccessible.

Use `jail.extraPermissions` to expose additional tools or files without
replacing the defaults:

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

`add-pkg-deps` is the preferred way to provide compilers, language runtimes,
build tools, and other commands. Each package's `bin` directory is added to
`PATH`, and the package's runtime closure is made available inside the jail.

To replace the defaults, set `jail.permissions` instead. For example,
`jail.permissions = c: [ c.mount-cwd ];` keeps the working directory writable
without granting network access. If you set both options, pi appends
`jail.extraPermissions` to your custom list.

See [Terminal resizing with the jail enabled](#terminal-resizing-with-the-jail-enabled)
if Pi does not redraw after you resize a window or pane.

### Selecting the Bun package

The NixOS/Home Manager modules still default to the npm-built package. To opt into the Bun-built variant, set `package` explicitly:

```nix
{ inputs, pkgs, ... }:
{
  programs.pi.coding-agent.package = inputs.pi.packages.${pkgs.system}.coding-agent-bun;
}
```

## Options

Common options under `programs.pi.coding-agent` / `pi.coding-agent` are listed below. See the [full option reference](https://lukasl-dev.github.io/pi.nix/) for details:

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

Generate the complete option reference in Markdown or HTML with:

```sh
nix build .#docs-md
nix build .#docs-html
```

The outputs are available at `result/index.md` and `result/index.html`,
respectively.

## Troubleshooting

### Terminal resizing with the jail enabled

On Linux, Pi may keep drawing at the old size after you resize its terminal
window or tmux pane ([#23](https://github.com/lukasl-dev/pi.nix/issues/23)).
Bubblewrap starts Pi in a separate terminal session with `--new-session`, so
Pi does not receive the terminal's resize signal (`SIGWINCH`).

Resize the window or pane before starting Pi, or restart Pi after resizing.
This keeps Bubblewrap’s `--new-session` safeguard in place.

**Security trade-off:** `no-new-session` disables this
[terminal isolation safeguard](https://github.com/containers/bubblewrap#limitations).
On hosts that allow terminal input injection, jailed processes may then be able
to inject input into the host terminal. Leave the default in place if you rely
on that protection.

To opt out and restore resize notifications, add this to your NixOS or Home
Manager configuration with the jail enabled:

```nix
programs.pi.coding-agent.jail.extraPermissions = c: [
  c.no-new-session
];
```

If you already set `jail.extraPermissions`, add `c.no-new-session` to that list.

## Maintenance

Package and model updates run in separate daily workflows. The package workflow
runs `nix run .#sync`, scans dependencies, and builds both packages. The model
workflow runs `nix run .#regenerate-models` and builds both packages without
security scans or npm auditing. Model refreshes use the packaged Pi version and
committed locks, and may change only `ai/`. Package updates keep the existing
catalogue; incompatible catalogue/source changes fail the builds before publication.
`nix run .#update` remains a local convenience that runs both
generators in sequence. Model-only changes also skip the ordinary CI security
job; mixed changes do not.

The workflows share a concurrency group, so they cannot run simultaneously.
GitHub normally retains only one pending run in a group: a newer pending run
can replace an older one, even across these workflows. This is not a durable
queue. Each run checks out the current default branch; if it advances during
validation, publication fails and the update must be rerun. Version changes
retain the existing upstream-version tag convention.

Temporary upstream workarounds live in `patch.nix`. The updater applies them
before regenerating the npm and Bun lockfiles; both package builds apply the
same workarounds and use the committed lockfiles without network access. Remove
each workaround when upstream fixes it.

Both builders compile with the full workspace dependencies, then pack the public
workspace packages and install only the coding agent's runtime dependency tree.
The runtime lock lives in `coding-agent/install-lock/` and is generated by
upstream's install-lock generator from our updated npm workspace lock. npm
assembles this offline runtime tree for both variants; the Bun variant still
compiles and runs with Bun. Development tools and example-extension dependencies
are not installed, but package documentation, examples and assets are retained.

The updater repairs both locks with `npm audit fix` and `bun audit fix` before
generating their dependency caches. npm allows unresolved advisories; Bun allows
only the documented workspace exceptions in `osv-scanner-workspace.toml`. Bun
fixes that rewrite package manifests require an explicit source patch, since
builds do not use the audit-modified copies. Separate blocking
scans check the runtime and both workspace locks; build/example-only exceptions
never apply to runtime.
