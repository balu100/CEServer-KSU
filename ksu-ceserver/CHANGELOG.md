# Changelog

## 7.7.2-ksu (2026-12-25) — experimental

- ARM64 KernelSU packaging for official CEServer 7.7 binaries.
- Conditional KernelSU hot installation; no autostart, system mounts, Zygisk or SELinux modifications.
- Manual start/stop, root-owned state, PID and listener verification, scoped firewall rules, monitor and uninstall cleanup.
- Static and mocked lifecycle tests passed; not tested on an Android device. The native server remains unauthenticated and was not fully reverse-engineered.
