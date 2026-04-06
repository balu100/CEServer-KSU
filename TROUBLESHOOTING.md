# Troubleshooting

- Check `logs/service.log`, `logs/utils.log`, and `logs/action.log` inside the installed module directory.
- Confirm `/data/cheatengine` contains `ceserver`, `libceserver-extension.so`, and `libMonoDataCollector.so` after boot.
- Confirm the device architecture matches one of the packaged payloads: `arm64`, `arm`, `x86`, `x86_64`.
- If Cheat Engine cannot connect, verify the device can reach TCP port `52736`.
