# Test-Matrix

GitHub hosted test targets and matrices for the Termix test lab.

The Termix Lab on argus starts these workflows. Nothing here runs on push.

## Targets

`targets.yml` turns GitHub runners into short lived SSH hosts the Lab can test against:

| Target | Runner | Shell |
| --- | --- | --- |
| windows-pwsh | windows-2025 | Windows PowerShell (OpenSSH DefaultShell) |
| windows-cmd | windows-2025 | cmd |
| windows-arm | windows-11-arm | Windows PowerShell |
| macos-arm | macos-latest | zsh |
| macos-intel | macos-26-intel | zsh |
| linux-arm | ubuntu-24.04-arm | bash |
| freebsd | FreeBSD 15.1 VM on ubuntu-24.04 | sh, sshd on port 2222 |

Each job starts sshd, adds `labuser` with a random password and the Lab's public key (passwordless sudo on Unix), writes a known file tree (`~/fixture` or `C:\fixture`, `marker.txt` says `lab-fixture <target>`), joins the tailnet as an ephemeral `tag:lab-target` node, registers with the Lab on `100.115.68.54:2001` and waits until the Lab says done, at most 90 minutes.

Inputs: `run_id`, `token` (random per run, the Lab refuses calls without it), `targets` (comma list or `all`) and `lab_key`.

Secrets: `TS_OAUTH_CLIENT_ID` and `TS_OAUTH_SECRET` in the `lab-targets` environment (main only). The OAuth client needs Auth Keys write and Devices Core write with tag `tag:lab-target`.

## License

Apache 2.0, see [LICENSE](LICENSE).
