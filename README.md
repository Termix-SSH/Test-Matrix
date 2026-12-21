<div align="center">

<img src="https://termix.site/img/logo.svg" width="120" alt="Termix Logo" />

<h1>Termix Test-Matrix</h1>

<p>Short lived test machines on GitHub runners for the Termix Lab</p>

<p>
  <img src="https://img.shields.io/github/stars/Termix-SSH/Test-Matrix?style=flat&label=Stars&color=F39044&labelColor=1a1a1a" />
  <img src="https://img.shields.io/github/forks/Termix-SSH/Test-Matrix?style=flat&label=Forks&color=F39044&labelColor=1a1a1a" />
  <a href="https://discord.gg/jVQGdvHDrf"><img alt="Discord" src="https://img.shields.io/discord/1347374268253470720?color=F39044&labelColor=1a1a1a" /></a>
  <a href="https://donate.termix.site/"><img alt="Donate" src="https://img.shields.io/badge/Donate-Support%20Termix-F39044?style=flat&labelColor=1a1a1a" /></a>
</p>

</div>

<br />

## Overview

The [Termix Lab](https://github.com/Termix-SSH/Lab) runs on a Linux box (argus). This repo turns GitHub runners into short lived SSH hosts so it can also test Termix against Windows, macOS, ARM and FreeBSD. The Lab starts these workflows itself, nothing here runs on push.

<br />

## Targets

`targets.yml` sets up these hosts:

| Target | Runner | Shell |
| --- | --- | --- |
| windows-pwsh | windows-2025 | Windows PowerShell (OpenSSH DefaultShell) |
| windows-cmd | windows-2025 | cmd |
| windows-arm | windows-11-arm | Windows PowerShell |
| macos-arm | macos-latest | zsh |
| macos-intel | macos-26-intel | zsh |
| linux-arm | ubuntu-24.04-arm | bash |
| freebsd | FreeBSD 15.1 VM on ubuntu-24.04 | sh, sshd on port 2222 |

<br />

## How it works

Each job starts sshd and adds `labuser` with a random password and the Lab's public key (with passwordless sudo on Unix). It writes a known file tree (`~/fixture` or `C:\fixture`, where `marker.txt` says `lab-fixture <target>`), joins the tailnet as an ephemeral `tag:lab-target` node, registers with the Lab on `100.115.68.54:2001` and waits until the Lab says it's done, for 90 minutes at most.

Inputs: `run_id`, `token` (random per run, the Lab refuses calls without it), `targets` (a comma list or `all`) and `lab_key`.

Secrets: `TS_OAUTH_CLIENT_ID` and `TS_OAUTH_SECRET` in the `lab-targets` environment (main only). The OAuth client needs Auth Keys write and Devices Core write with tag `tag:lab-target`.

<br />

## Support

This repo is only used by the Termix Lab. Bugs or ideas for Termix go in the [Termix repo](https://github.com/Termix-SSH/Termix/issues/new/choose).

Questions? Join the [Discord](https://discord.gg/jVQGdvHDrf) server.

<br />

## License

Apache License 2.0. See [LICENSE](LICENSE).
