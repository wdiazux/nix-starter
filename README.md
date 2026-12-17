# nix-starter

A small, ready-to-copy project that gives everyone on your team **the same command-line tools, at the same versions**, on Arch Linux, Debian, Ubuntu, Fedora and macOS. You `cd` into the folder and the tools are there; you `cd` out and they are gone.

The example shell has only two tools, [`just`](https://github.com/casey/just) (a command runner) and [`jq`](https://jqlang.org) (a JSON processor), so you can see how everything fits together before adding your own.

> [!TIP]
> Never used Nix before? Follow [Installation](#installation) from top to bottom. Every command is meant to be copied and pasted as-is, and each step ends with a check so you know it worked.

## Contents

- [How it works](#how-it-works)
- [What's in this repository](#whats-in-this-repository)
- [Installation](#installation)
  - [Fast path: the install script](#fast-path-the-install-script)
  - [Step 1: Install the prerequisites](#step-1-install-the-prerequisites)
  - [Step 2: Install Nix](#step-2-install-nix)
  - [Step 3: Install tack, direnv and nix-direnv](#step-3-install-tack-direnv-and-nix-direnv)
  - [Step 4: Hook direnv into your shell](#step-4-hook-direnv-into-your-shell)
  - [Step 5: Get the project and turn it on](#step-5-get-the-project-and-turn-it-on)
- [Using the shell](#using-the-shell)
- [Adding your own tools](#adding-your-own-tools)
- [Updating package versions with tack](#updating-package-versions-with-tack)
- [Troubleshooting](#troubleshooting)
- [Uninstalling](#uninstalling)
- [Learn more](#learn-more)

## How it works

Four tools work together. You only ever type `cd`:

| Tool | What it does | Analogy |
| --- | --- | --- |
| [**Nix**](https://nixos.org) | A package manager that installs software into its own folder, `/nix/store`, without touching your system packages. Many versions of a tool can live side by side. | A warehouse with every version of every tool on its own shelf |
| [**tack**](https://github.com/manic-systems/tack) | Records the *exact* revision of the Nix package collection (nixpkgs) this project uses, in `env/nix/.tack/`. Everyone who uses the same pin gets identical tools. | A lock file, like `package-lock.json`, for the whole package collection |
| [**direnv**](https://direnv.net) | Watches the folder you are in. When you enter a folder with an `.envrc` file, it loads that environment; when you leave, it unloads it. | A motion sensor that switches the workbench lights on and off |
| [**nix-direnv**](https://github.com/nix-community/nix-direnv) | A direnv add-on that caches the Nix shell, so entering the folder is instant after the first time. | Keeping the workbench set up between visits |

What happens when you `cd` into the project:

```mermaid
flowchart LR
    A["cd nix-starter"] --> B["direnv reads .envrc"]
    B --> C["nix-direnv: use nix env/nix/shell.nix"]
    C --> D["shell.nix asks for just + jq<br/>from the nixpkgs pinned by tack"]
    D --> E["Nix downloads them into /nix/store<br/>(first time only)"]
    E --> F["just and jq are on your PATH"]
    F -. "cd .." .-> G["direnv unloads them"]
```

Because the package versions come from the pin and not from your distribution, `jq --version` prints the same thing on a Fedora laptop, a Debian server and a MacBook.

## What's in this repository

```text
nix-starter/
├── .envrc                    # tells direnv to load the Nix shell
├── env/nix/
│   ├── shell.nix             # the list of tools in the shell (just, jq)
│   └── .tack/                # the nixpkgs pin, created by scripts/setup.sh (commit it)
├── examples/team.json        # sample data for the jq demos
├── justfile                  # demo commands: run `just` to list them
└── scripts/
    ├── install-tools.sh      # installs Nix, tack, direnv, nix-direnv (asks first)
    ├── setup.sh              # pins nixpkgs, builds the shell once, checks it
    └── uninstall-tools.sh    # removes the tools and, if you confirm, Nix
```

## Installation

Supported systems:

| System | Versions | Notes |
| --- | --- | --- |
| Arch Linux | rolling | Also works on Manjaro and EndeavourOS |
| Debian | 12 and newer | Also works on Ubuntu 22.04+ and Linux Mint |
| Fedora | 40 and newer | SELinux can stay enabled |
| macOS | 14 Sonoma and newer | Apple Silicon and Intel |

You need a user account that can run `sudo` (on macOS: an administrator account) and an internet connection. Nix needs about 2–5 GB of free disk space for a typical project.

### Fast path: the install script

If you are comfortable letting a script do it, clone the project and run:

```sh
git clone https://github.com/wdiazux/nix-starter.git
cd nix-starter
./scripts/install-tools.sh
```

The script detects your system, then performs Steps 1–4 below. It **asks before every change**, so you can answer `n` to any step and do it by hand. When it finishes, open a new terminal and continue at [Step 5](#step-5-get-the-project-and-turn-it-on).

The rest of this section is the same process done by hand, which is the better way to learn what each piece does.

### Step 1: Install the prerequisites

You need `curl` (to download the installer) and `git` (to download this project). Open a terminal and run the command for your system.

<details open>
<summary><b>Arch Linux</b></summary>

```sh
sudo pacman -S --needed curl git
```

</details>

<details open>
<summary><b>Debian / Ubuntu</b></summary>

```sh
sudo apt update
sudo apt install -y curl git
```

</details>

<details open>
<summary><b>Fedora</b></summary>

```sh
sudo dnf install -y curl git
```

</details>

<details open>
<summary><b>macOS</b></summary>

`curl` is built in. `git` comes with Apple's Command Line Tools:

1. Open **Terminal**: press <kbd>Cmd</kbd> + <kbd>Space</kbd>, type `terminal`, press <kbd>Enter</kbd>.
2. Run:

   ```sh
   xcode-select --install
   ```

3. Click **Install** in the window that appears and wait for it to finish. If it says the tools are already installed, you are done.

</details>

**Check:** both commands print a version.

```sh
curl --version
git --version
```

### Step 2: Install Nix

We use the [official Nix installer](https://github.com/NixOS/nix-installer). It does a *multi-user* install (recommended: better isolation and security), works with SELinux on Fedora, and keeps a receipt so it can [uninstall Nix cleanly](#uninstalling-nix) later.

**Linux (Arch, Debian, Fedora) and macOS on Apple Silicon (M1, M2, …):**

```sh
curl -sSfL https://channels.nixos.org/nix-latest/nix-installer | sh -s -- install --enable-flakes
```

What to expect:

1. The installer shows a **plan**: the list of everything it will change (create `/nix`, add a `nixbld` group and build users, install a background service, edit your shell's startup files).
2. Type `y` and press <kbd>Enter</kbd> to proceed.
3. It asks for your `sudo` password. On macOS it also creates a separate disk volume called **Nix Store**.
4. It finishes with `Nix was installed successfully!`.

`--enable-flakes` turns on the modern `nix` command features that Step 3 uses to install tools.

<details>
<summary><b>macOS on an Intel Mac</b></summary>

The official installer supports Apple Silicon only. On Intel Macs use the classic installer script:

```sh
curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install | sh -s -- --daemon
```

Answer `y` to its questions. Then enable the modern commands:

```sh
echo 'experimental-features = nix-command flakes' | sudo tee -a /etc/nix/nix.conf
sudo launchctl kickstart -k system/org.nixos.nix-daemon
```

</details>

<details>
<summary><b>Linux without systemd (for example inside some containers or WSL setups)</b></summary>

Use the classic installer in single-user mode, which needs no background service:

```sh
curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install | sh -s -- --no-daemon
mkdir -p ~/.config/nix
echo 'experimental-features = nix-command flakes' >> ~/.config/nix/nix.conf
```

</details>

> [!IMPORTANT]
> **Close the terminal and open a new one.** The installer added Nix to your shell's startup files, and only new terminals read them.

**Check:**

```sh
nix --version
```

It prints something like `nix (Nix) 2.36.0`. If it says `command not found`, see [Troubleshooting](#nix-command-not-found-after-installing).

Try Nix once, without installing anything permanently:

```sh
nix run nixpkgs#hello
```

It downloads `hello`, runs it and prints `Hello, world!`. Nothing was added to your system's PATH; that is how Nix works.

### Step 3: Install tack, direnv and nix-direnv

Install all three into your personal Nix profile (no `sudo`, works the same on every system):

```sh
nix profile add nixpkgs#tack nixpkgs#direnv nixpkgs#nix-direnv
```

> [!NOTE]
> On older Nix versions the command is `nix profile install`; newer versions accept both.
> On Arch, Debian and Fedora you can install `direnv` from your distribution instead (`pacman -S direnv`, `apt install direnv`, `dnf install direnv`), but you still need `nix-direnv` from Nix. On macOS, install direnv through Nix as shown: nix-direnv needs a newer Bash than the one macOS ships.

Now tell direnv to use nix-direnv. This adds one line to direnv's configuration file:

```sh
mkdir -p ~/.config/direnv
echo 'source $HOME/.nix-profile/share/nix-direnv/direnvrc' >> ~/.config/direnv/direnvrc
```

**Check:** all three print a version or a path.

```sh
tack --version
direnv version
ls ~/.nix-profile/share/nix-direnv/direnvrc
```

### Step 4: Hook direnv into your shell

direnv only works once your shell calls it before every prompt. Find out which shell you use:

```sh
echo $SHELL
```

Then add the matching line **at the end** of the file shown, using any text editor (for example `nano ~/.zshrc`):

| Shell (`echo $SHELL` ends in) | File | Line to add at the end |
| --- | --- | --- |
| `zsh` (default on macOS) | `~/.zshrc` | `eval "$(direnv hook zsh)"` |
| `bash` on Linux | `~/.bashrc` | `eval "$(direnv hook bash)"` |
| `bash` on macOS | `~/.bash_profile` | `eval "$(direnv hook bash)"` |
| `fish` | `~/.config/fish/config.fish` | `direnv hook fish \| source` |

Or append it with one command, for zsh:

```sh
echo 'eval "$(direnv hook zsh)"' >> ~/.zshrc
```

For bash on Linux:

```sh
echo 'eval "$(direnv hook bash)"' >> ~/.bashrc
```

Other shells are listed in the [direnv hook documentation](https://direnv.net/docs/hook.html).

> [!IMPORTANT]
> Open a new terminal again so the hook takes effect.

### Step 5: Get the project and turn it on

1. **Download the project** (skip if you already cloned it for the install script):

   ```sh
   git clone https://github.com/wdiazux/nix-starter.git
   cd nix-starter
   ```

2. **Run the setup script:**

   ```sh
   ./scripts/setup.sh
   ```

   The first time, it pins nixpkgs with tack (creating `env/nix/.tack/`), then builds the shell once. The first build downloads packages and can take a few minutes; later runs take seconds.

3. **Allow direnv to load the project.** You will see this message:

   ```text
   direnv: error /path/to/nix-starter/.envrc is blocked. Run `direnv allow` to approve its content
   ```

   That is direnv protecting you: it never runs an `.envrc` you have not approved. Read it first (`cat .envrc`, it is a few lines), then approve it:

   ```sh
   direnv allow
   ```

   You will see `direnv: loading …` followed by:

   ```text
   nix-starter shell: just 1.x.x, jq-1.x. Run 'just' to see the recipes.
   ```

   You approve each `.envrc` once; direnv asks again only if the file changes.

**Check:**

```sh
just tools
```

The paths start with `/nix/store/…`: the tools come from Nix, not from your system. Now leave the folder and look again:

```sh
cd ..
command -v jq || echo "jq is gone"
cd nix-starter
```

> [!NOTE]
> If you are the first person to set up a copy of this project, `setup.sh` created `env/nix/.tack/`. Commit it so everyone else gets the same pin:
>
> ```sh
> git add env/nix/.tack
> git commit -m "Pin nixpkgs with tack"
> ```

## Using the shell

Inside the project folder, run `just` to list the demo commands:

| Command | What it shows |
| --- | --- |
| `just tools` | Where `just` and `jq` come from and their versions |
| `just show` | `examples/team.json`, pretty-printed by jq |
| `just active` | Names of the active team members |
| `just roles` | Members grouped by role |
| `just knows go` | Who knows a given language |
| `just pin-look` | How far the nixpkgs pin is behind upstream |
| `just pin-update` | Move the pin to the newest nixpkgs |

**Without direnv**, enter the shell by hand and leave it with `exit`:

```sh
nix-shell env/nix/shell.nix
```

Or run a single command in it:

```sh
nix-shell env/nix/shell.nix --run 'just active'
```

## Adding your own tools

1. Find the package name at [search.nixos.org](https://search.nixos.org/packages?channel=unstable) (for example `ripgrep`, `nodejs_22`, `python3`).
2. Add it to the `packages` list in [`env/nix/shell.nix`](env/nix/shell.nix):

   ```nix
   packages = with pkgs; [
     just
     jq
     ripgrep
   ];
   ```

3. Save. direnv notices the change and reloads the shell the next time you press <kbd>Enter</kbd>. Without direnv, leave and re-enter `nix-shell`.

> [!TIP]
> The example uses `pkgs.mkShellNoCC`, which leaves out the C compiler to keep downloads small. If you add a language that compiles native code (Rust, C extensions for Python or Node), change it to `pkgs.mkShell`.

## Updating package versions with tack

The pin in `env/nix/.tack/` decides every tool version. Nothing changes until you move it on purpose. Run these from the project folder:

```sh
just pin-look     # what changed upstream since the pin (changes nothing)
just pin-update   # move the pin to the newest nixpkgs-unstable
just tools        # check the new versions
```

Changed your mind? Undo the last tack change:

```sh
cd env/nix && tack undo
```

Commit `env/nix/.tack/` after an update so the whole team moves together. The [tack documentation](https://docs.manic.systems/tack) covers freezing pins, adding more pins and pinning other sources.

## Troubleshooting

### `nix: command not found` after installing

Open a new terminal; the current one started before Nix was installed. If it still fails, load Nix by hand to confirm it is installed:

```sh
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
nix --version
```

If that works, your shell's startup file was not updated: on macOS check `/etc/zshrc`, on Linux check `/etc/profile.d/nix.sh` or `/etc/bashrc`.

### `.envrc is blocked`

Expected the first time and after every change to `.envrc`. Read the file, then run `direnv allow`.

### Nothing happens when I `cd` into the folder

The direnv hook is missing. Run `direnv status`; if it says the hook is not loaded, repeat [Step 4](#step-4-hook-direnv-into-your-shell) and open a new terminal.

### `nixpkgs is not pinned yet`

`env/nix/.tack/` does not exist. Run `./scripts/setup.sh`, then `direnv allow`.

### The first load is slow

The first time, Nix downloads every package the shell needs. nix-direnv caches the result, so later loads take under a second. To force a fresh load, run `direnv reload`.

### macOS: `error: the user '_nixbld1' in the group 'nixbld' does not exist`

This happens after upgrading to macOS 15 Sequoia with an older Nix install. Follow the fix in [NixOS/nix#10892](https://github.com/NixOS/nix/issues/10892).

### Freeing disk space

Packages you no longer use stay in `/nix/store` until you collect garbage:

```sh
nix-collect-garbage --delete-older-than 30d
```

## Uninstalling

### Remove the project tools

Remove tack, direnv and nix-direnv from your Nix profile:

```sh
nix profile remove tack direnv nix-direnv
```

Then delete the lines you added by hand:

- the `source …/nix-direnv/direnvrc` line in `~/.config/direnv/direnvrc`
- the `direnv hook` line in your shell file (`~/.zshrc`, `~/.bashrc`, `~/.bash_profile` or `~/.config/fish/config.fish`)

Removing the project itself is just deleting its folder.

### Uninstalling Nix

> [!WARNING]
> This deletes `/nix` and **everything** installed with Nix on this machine, for every project and every user.

`./scripts/uninstall-tools.sh` does both parts of this section for you, asking before each one. By hand:

**If you installed with the official installer** (the default in [Step 2](#step-2-install-nix)), one command undoes everything it did:

```sh
/nix/nix-installer uninstall
```

It shows the list of changes it will revert and asks for confirmation. On macOS it also removes the Nix Store volume. Open a new terminal afterwards.

<details>
<summary><b>If you used the classic installer on Linux (multi-user, <code>--daemon</code>)</b></summary>

Run these one block at a time:

```sh
# 1. Stop and remove the Nix background service
sudo systemctl stop nix-daemon.service
sudo systemctl disable nix-daemon.socket nix-daemon.service
sudo systemctl daemon-reload

# 2. Delete the files Nix created
sudo rm -rf /etc/nix /etc/profile.d/nix.sh /etc/tmpfiles.d/nix-daemon.conf /nix \
  ~/.local/share/nix ~/.local/state/nix ~/.cache/nix ~/.nix-defexpr ~/.nix-profile ~/.nix-channels \
  ~root/.nix-channels ~root/.nix-defexpr ~root/.nix-profile ~root/.cache/nix

# 3. Remove the build users and their group
for i in $(seq 1 32); do sudo userdel nixbld$i; done
sudo groupdel nixbld
```

Finally, remove any Nix lines from `/etc/bash.bashrc`, `/etc/bashrc`, `/etc/profile`, `/etc/zsh/zshrc` and `/etc/zshrc`.

</details>

<details>
<summary><b>If you used the classic installer on Linux (single-user, <code>--no-daemon</code>)</b></summary>

```sh
rm -rf /nix ~/.nix-channels ~/.nix-defexpr ~/.nix-profile ~/.local/share/nix ~/.local/state/nix ~/.cache/nix
```

Then remove the Nix line from `~/.profile` (and `~/.bashrc` or `~/.zshrc` if present).

</details>

<details>
<summary><b>If you used the classic installer on macOS (Intel Macs)</b></summary>

1. Restore the shell files the installer backed up:

   ```sh
   sudo mv /etc/zshrc.backup-before-nix /etc/zshrc
   sudo mv /etc/bashrc.backup-before-nix /etc/bashrc
   sudo mv /etc/bash.bashrc.backup-before-nix /etc/bash.bashrc
   ```

   If a backup is missing, edit that file instead and delete the block between `# Nix` and `# End Nix`.

2. Stop and remove the Nix services:

   ```sh
   sudo launchctl unload /Library/LaunchDaemons/org.nixos.nix-daemon.plist
   sudo rm /Library/LaunchDaemons/org.nixos.nix-daemon.plist
   sudo launchctl unload /Library/LaunchDaemons/org.nixos.darwin-store.plist
   sudo rm /Library/LaunchDaemons/org.nixos.darwin-store.plist
   ```

3. Remove the build group and users:

   ```sh
   sudo dscl . -delete /Groups/nixbld
   for u in $(sudo dscl . -list /Users | grep _nixbld); do sudo dscl . -delete /Users/$u; done
   ```

4. Run `sudo vifs`, move to the line containing `/nix apfs`, press `dd` to delete it, then type `:wq` and <kbd>Enter</kbd> to save.

5. Remove the `nix` line from `/etc/synthetic.conf` (delete the file if `nix` is its only line):

   ```sh
   cat /etc/synthetic.conf
   sudo rm /etc/synthetic.conf   # only if it contained just "nix"
   ```

6. Delete the remaining files and the Nix Store volume:

   ```sh
   sudo rm -rf /etc/nix /var/root/.nix-profile /var/root/.nix-defexpr /var/root/.nix-channels \
     ~/.nix-profile ~/.nix-defexpr ~/.nix-channels ~/.local/share/nix ~/.local/state/nix ~/.cache/nix
   sudo diskutil apfs deleteVolume /nix
   ```

An empty `/nix` folder remains until the next reboot; that is expected.

</details>

These steps follow the official [Uninstalling Nix](https://nix.dev/manual/nix/stable/installation/uninstall) guide.

## Learn more

- [Nix download page](https://nixos.org/download/) and [Nix manual](https://nix.dev/manual/nix/stable/)
- [nix.dev](https://nix.dev), beginner-friendly Nix tutorials
- [search.nixos.org](https://search.nixos.org/packages), find package names
- [tack documentation](https://docs.manic.systems/tack)
- [direnv](https://direnv.net) and [nix-direnv](https://github.com/nix-community/nix-direnv)
- [just manual](https://just.systems/man/en/) and [jq manual](https://jqlang.org/manual/)
