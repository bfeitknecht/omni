# packages.sandbox (linux): run a coding agent on devil as bf, without bf's power.
# bubblewrap (user namespace, no root) keeps the file system and network, and takes away:
#   - root (no_new_privs: sudo cannot start)
#   - secrets: the age key, ssh/gpg keys, sops-nix files (model keys come back as copies), gpg and ssh agents
#   - ways out: systemd --user, D-Bus, Rex, tailscaled (no tun on devil; Tailscale SSH trusts the node)
#   - persistence: shell, direnv, git, systemd, Rex configs are read-only
# /tmp is private. Soft boundary against prompt injection; the hard one is the Kata VM.
{ lib, ... }:
let
  package =
    {
      writeShellApplication,
      bubblewrap,
      coreutils,
    }:
    writeShellApplication {
      name = "sandbox";
      runtimeInputs = [
        bubblewrap
        coreutils
      ];
      text = ''
        # already inside (a nested agent call): run it as it is
        if [ -n "''${AGENT_SANDBOX:-}" ]; then
          exec "$@"
        fi

        run="/run/user/$(id -u)"
        args=(
          --dev-bind / /
          --tmpfs /tmp
          --setenv AGENT_SANDBOX 1
          --unsetenv SSH_AUTH_SOCK
          --unsetenv DBUS_SESSION_BUS_ADDRESS
        )
        hide() {
          local p
          for p in "$@"; do
            # a symlink (Home Manager): hide its target
            p="$(readlink -f "$p" || echo "$p")"
            if [ -d "$p" ]; then
              args+=(--tmpfs "$p")
            elif [ -e "$p" ]; then
              args+=(--ro-bind /dev/null "$p")
            fi
          done
        }
        # read-only; a symlink points into /nix/store and is read-only already
        readonly_() {
          local p
          for p in "$@"; do
            if [ -e "$p" ] && [ ! -L "$p" ]; then
              args+=(--ro-bind "$p" "$p")
            fi
          done
        }

        hide \
          "$HOME/.ssh" "$HOME/.gnupg" "$HOME/.config/sops" "$HOME/.config/sops-nix" "$HOME/.local/state/rex" \
          /run/secrets.d /run/secrets-for-users.d /run/tailscale \
          "$run/secrets.d" "$run/gnupg" "$run/bus" "$run/systemd" "$run/rex"
        # the opencode model keys come back as copies: sops-nix deletes the old
        # files at every switch, and opencode's service lives longer than that
        for key in "$HOME"/.config/sops-nix/secrets/opencode/*; do
          if [ -r "$key" ]; then
            exec {fd}<"$key"
            args+=(--perms 0400 --ro-bind-data "$fd" "$key")
          fi
        done
        readonly_ \
          "$HOME/.zshenv" "$HOME/.config/zsh" "$HOME/.config/nushell" \
          "$HOME/.config/direnv" "$HOME/.local/share/direnv" \
          "$HOME/.config/git" "$HOME/.config/systemd" "$HOME/.config/rex"

        exec bwrap "''${args[@]}" -- "$@"
      '';
    };
in
{
  perSystem =
    { pkgs, ... }:
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        sandbox = pkgs.callPackage package { };
      };
    };
}
