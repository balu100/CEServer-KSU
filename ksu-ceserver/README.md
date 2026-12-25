# CEServer 7.7 for KernelSU (experimental)

ARM64-only module wrapper for temporary-root / late-load KernelSU. This is a downstream variant of [CLOEI/magisk-ceserver](https://github.com/CLOEI/magisk-ceserver); legacy upstream files are preserved in Git history, not in the active source tree. The native payload is from the [Cheat Engine project](https://www.cheatengine.org/). This is not an official Cheat Engine or KernelSU release.

**Important:** The upstream native server is unauthenticated. The wrapper's firewall is a mitigation, not a guarantee. Never expose it to untrusted clients. Use USB ADB, with wireless ADB disabled and other networks disconnected during initial testing. No actual Android hardware or SELinux compatibility test, packet-level firewall verification, full reverse engineering, or end-to-end Cheat Engine test has been performed. See [USAGE.txt](USAGE.txt) for limitations, install and rollback instructions.

## Build

Download the official [CEServer 7.7 archive](https://www.cheatengine.org/download/ceserver77.zip) and run from this directory:

```sh
python3 build.py ceserver77.zip
```

The builder verifies the downloaded archive and each ARM64 payload against the recorded hashes. The module ZIP contains only the module scripts, usage notes, hashes and original ARM64 binaries. ZIP metadata may differ between builds.

## Verification

The supplied module was checked for ZIP integrity, exact upstream payload hashes, shell syntax, and mocked installer/lifecycle/failure tests. See [CHANGELOG.md](CHANGELOG.md).
