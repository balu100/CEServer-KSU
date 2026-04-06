# MagiskCEServer

`MagiskCEServer` packages Cheat Engine's `ceserver` as a Magisk, KernelSU, and APatch module so it starts automatically on Android boot.


## Supported architectures

`arm64`, `arm`, `x86`, `x86_64`

## Included payload

This repo currently packages the checked-in Cheat Engine 7.6 `ceserver` binaries and matching support libraries from the local `ceserver/` directory.

At runtime the module stages the selected payload under `/data/cheatengine`, which matches the usual CEServer layout on Android.

## Connecting from Cheat Engine

The module starts `ceserver` automatically on device boot, but `adb` port forwarding still has to be created from the host computer.

Use:

```bash
adb forward tcp:52736 tcp:52736
```

Then connect Cheat Engine to `127.0.0.1:52736`.

## Building

```bash
uv sync
uv run python main.py
```

Artifacts are written to `build/`.

## Credits

This project was rewritten from the structure and packaging approach used by [ViRb3/magisk-frida](https://github.com/ViRb3/magisk-frida).
