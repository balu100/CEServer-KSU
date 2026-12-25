# CEServer-KSU

**Cheat Engine 7.7 server for rooted Android, packaged for KernelSU and temporary-root workflows.**

[![Release](https://img.shields.io/badge/release-v7.7.2--ksu-blue)](https://github.com/balu100/CEServer-KSU/releases/tag/v7.7.2-ksu)
[![Architecture](https://img.shields.io/badge/architecture-ARM64-blue)](ksu-ceserver/)
[![Status](https://img.shields.io/badge/status-experimental-orange)](https://github.com/balu100/CEServer-KSU/releases/tag/v7.7.2-ksu)

CEServer-KSU wraps the official Cheat Engine 7.7 ARM64 server in a systemless KernelSU module. It is designed to be started only when needed, including on temporary-root / late-load setups, without boot-time injection or changes to SELinux.

## Download

**[Download the latest experimental release](https://github.com/balu100/CEServer-KSU/releases/tag/v7.7.2-ksu)** — choose `CEServer-KernelSU-7.7.2-arm64.zip` from the assets, not the automatically generated source archive.

## Features

| Feature | Behavior |
| --- | --- |
| Root manager | KernelSU; forks may work if they implement the required interfaces |
| Architecture | ARM64 (`arm64-v8a`) |
| Server | Official Cheat Engine 7.7 binaries, unchanged |
| Startup | Manual start/stop via the module Action button |
| Hot installation | Requested when the manager advertises support |
| Network guard | Scoped IPv4 firewall rules and monitoring; blocks discovery and ordinary app access |
| System modifications | No system mounts, boot scripts, SELinux changes or kernel patches |
| Dependencies | No Zygisk, LSPosed, NoMount or Sui |

## Installation and use

1. Stop any previous CEServer installation.
2. Install the release ZIP in the KernelSU manager. If hot installation isn't supported, activation depends on the manager.
3. Disable wireless debugging and disconnect other networks for initial testing.
4. Tap the module's **Action** button to start the guarded server. Wait for the ready message.
5. Connect a trusted PC via USB ADB:

   ```sh
   adb forward tcp:45000 tcp:52736
   ```

6. In Cheat Engine 7.7 on the PC, select the network process connection and connect to `127.0.0.1:45000`. The Android server still listens on port `52736`.

Tap **Action** again to stop the server. Remove the forwarding rule with:

```sh
adb forward --remove tcp:45000
```

Stop the server before updating or uninstalling the module.

### Windows: ADB bind error 10013

Windows can reserve TCP port ranges (for example, when Hyper-V, WSL2 or HNS is in use). If `adb forward` reports `cannot bind listener` or Winsock error `10013`, check the reserved ranges:

```powershell
netsh interface ipv4 show excludedportrange protocol=tcp
```

Choose an unused, non-reserved **PC-side** port, or let ADB select one automatically:

```sh
adb forward tcp:0 tcp:52736
adb forward --list
```

Connect Cheat Engine to `127.0.0.1` using the assigned local port. Keep the device-side port at `52736`. Remove the forwarding rule using the same assigned local port when finished. No changes to Windows port reservations or the installed module are necessary.

## Security and compatibility

> [!WARNING]
> The official CEServer protocol is unauthenticated and the native server runs as root. The firewall guard reduces exposure but cannot guarantee isolation if Android resets the rules or another privileged process interferes. Only use it with trusted clients and systems you are authorized to inspect. Do not expose it to untrusted networks.

The installer, ZIP integrity, binary provenance, and simulated startup, shutdown and firewall failure handling were checked. A successful connection using USB ADB forwarding on a POCO X8 Pro Max with temporary root was reported by the project owner. This is a real-device connection report, not a comprehensive compatibility test; packet-level protection, extension loading, SELinux compatibility across devices and all Cheat Engine operations remain unverified. The native binaries have not undergone full malware reverse engineering. This is an experimental pre-release, not a production security guarantee.

If startup fails, leave SELinux enforcing and consult the [usage and troubleshooting notes](ksu-ceserver/USAGE.txt).

## Build from source

The wrapper source lives in [`ksu-ceserver/`](ksu-ceserver/). Download [the official CEServer 7.7 archive](https://www.cheatengine.org/download/ceserver77.zip), then run:

```sh
python3 build.py /path/to/ceserver77.zip
```

The root build command delegates to the current KernelSU packager. It verifies the archive and each payload against recorded SHA-256 hashes. Native binaries are obtained from the official archive at build time rather than duplicated in Git. ZIP metadata may differ between builds; the released ZIP's contents can be reproduced byte-for-byte. [Release checksum](ksu-ceserver/RELEASE-SHA256.txt) · [Payload hashes](ksu-ceserver/SHA256SUMS) · [Changelog](ksu-ceserver/CHANGELOG.md)

## Credits and project history

- [Cheat Engine](https://www.cheatengine.org/) — original CEServer and native libraries.
- [CLOEI/magisk-ceserver](https://github.com/CLOEI/magisk-ceserver) — original Android packaging project.
- [ViRb3/magisk-frida](https://github.com/ViRb3/magisk-frida) — packaging approach credited by the upstream project.
- [KernelSU](https://github.com/tiann/KernelSU) — root and module framework.

This is an independently maintained downstream wrapper, not an official release of Cheat Engine or KernelSU. The legacy upstream 7.6 packaging is preserved in [Git history](https://github.com/balu100/CEServer-KSU/tree/96659be1d1e557cf5909d1b0ffc4b0dd1d32c4e8), not in the active source tree. The **7.7.2-ksu** module is the only active build target.
