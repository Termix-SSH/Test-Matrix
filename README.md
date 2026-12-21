<div align="center">

<img src="https://termix.site/img/logo.svg" width="120" alt="Termix Logo" />

<h1>Termix Test-Matrix</h1>

<p>Test machines for Termix on Windows, macOS, ARM and FreeBSD</p>

<p>
  <img src="https://img.shields.io/github/stars/Termix-SSH/Test-Matrix?style=flat&label=Stars&color=3574f0&labelColor=1a1a1a" />
  <img src="https://img.shields.io/github/forks/Termix-SSH/Test-Matrix?style=flat&label=Forks&color=3574f0&labelColor=1a1a1a" />
  <a href="https://discord.gg/jVQGdvHDrf"><img alt="Discord" src="https://img.shields.io/discord/1347374268253470720?color=3574f0&labelColor=1a1a1a" /></a>
  <a href="https://donate.termix.site/"><img alt="Donate" src="https://img.shields.io/badge/Donate-Support%20Termix-3574f0?style=flat&labelColor=1a1a1a" /></a>
</p>

</div>

<br />

## Overview

This repo spins up short lived test machines on GitHub runners so [Termix](https://github.com/Termix-SSH/Termix) gets tested against more than just Linux. Each one is a fresh SSH host that only lives for one test run. Nothing here runs on push, the Termix test lab starts it when it needs a machine.

<br />

## Platforms

| Machine | Runs on | Shell |
| --- | --- | --- |
| windows-pwsh | Windows Server 2025 | PowerShell |
| windows-cmd | Windows Server 2025 | cmd |
| windows-arm | Windows 11 ARM | PowerShell |
| macos-arm | macOS on Apple Silicon | zsh |
| macos-intel | macOS on Intel | zsh |
| linux-arm | Ubuntu 24.04 ARM | bash |
| freebsd | FreeBSD 15.1 | sh |

<br />

## Support

Found a bug in Termix on one of these platforms? Report bugs or ideas in the [Termix repo](https://github.com/Termix-SSH/Termix/issues/new/choose).

Questions? Join the [Discord](https://discord.gg/jVQGdvHDrf) server.

<br />

## License

Apache License 2.0. See [LICENSE](LICENSE).
