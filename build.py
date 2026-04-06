#!/usr/bin/env python3
import json
import logging
import os
from pathlib import Path
import re
import shutil
import zipfile


PATH_BASE = Path(__file__).parent.resolve()
PATH_BASE_MODULE = PATH_BASE / "base"
PATH_BUILD = PATH_BASE / "build"
PATH_BUILD_TMP = PATH_BUILD / "tmp"
PATH_CESERVER = PATH_BASE / "ceserver"

MODULE_ID = "magisk-ceserver"
MODULE_NAME = "MagiskCEServer"
MODULE_DESCRIPTION = "Run Cheat Engine ceserver on boot"
DEFAULT_REPOSITORY = os.getenv("GITHUB_REPOSITORY", "cendy/magisk-ceserver")

ARCH_PAYLOADS = {
    "arm": {
        "binary": "ceserver_arm32",
        "extension": "libceserver-extension_arm.so",
        "mono": "libMonoDataCollector-arm.so",
    },
    "arm64": {
        "binary": "ceserver_arm64",
        "extension": "libceserver-extension_arm64.so",
        "mono": "libMonoDataCollector-aarch64.so",
    },
    "x86": {
        "binary": "ceserver_x86",
        "extension": "libceserver-extension_x86.so",
        "mono": "libMonoDataCollector-x86.so",
    },
    "x86_64": {
        "binary": "ceserver_x86_64",
        "extension": "libceserver-extension_x86_64.so",
        "mono": "libMonoDataCollector-x86_64.so",
    },
}

logger = logging.getLogger(__name__)
logging.basicConfig(level=logging.INFO, format="%(message)s")


def sanitize_version(version: str) -> str:
    if not re.fullmatch(r"[0-9A-Za-z._-]+", version):
        raise ValueError(f"Unsupported version string: {version}")
    return version


def generate_version_code(project_tag: str) -> int:
    numbers = re.findall(r"\d+", project_tag)
    if not numbers:
        return 1
    version_code = "".join(f"{int(part):03d}" for part in numbers[:6])
    return int(version_code.lstrip("0") or "1")


def create_module_prop(path: Path, project_tag: str):
    module_prop = [
        f"id={MODULE_ID}",
        f"name={MODULE_NAME}",
        f"version={project_tag}",
        f"versionCode={generate_version_code(project_tag)}",
        "author=cendy",
        f"updateJson=https://github.com/{DEFAULT_REPOSITORY}/releases/latest/download/updater.json",
        f"description={MODULE_DESCRIPTION}",
    ]
    path.joinpath("module.prop").write_text("\n".join(module_prop), newline="\n")


def reset_build_dir():
    PATH_BUILD.mkdir(parents=True, exist_ok=True)
    if PATH_BUILD_TMP.exists():
        shutil.rmtree(PATH_BUILD_TMP)


def create_module(project_tag: str):
    logger.info("Creating module layout")
    reset_build_dir()
    shutil.copytree(PATH_BASE_MODULE, PATH_BUILD_TMP)
    create_module_prop(PATH_BUILD_TMP, project_tag)


def copy_payload(arch: str, payload: dict[str, str]):
    logger.info("Packaging payload for %s", arch)

    arch_dir = PATH_BUILD_TMP / "files" / arch
    arch_dir.mkdir(parents=True, exist_ok=True)

    for source_name, target_name in (
        (payload["binary"], "ceserver"),
        (payload["extension"], "libceserver-extension.so"),
        (payload["mono"], "libMonoDataCollector.so"),
    ):
        source = PATH_CESERVER / source_name
        if not source.exists():
            raise FileNotFoundError(f"Missing ceserver asset: {source}")
        shutil.copy2(source, arch_dir / target_name)


def create_updater_json(project_tag: str):
    logger.info("Creating updater.json")
    updater = {
        "version": project_tag,
        "versionCode": generate_version_code(project_tag),
        "zipUrl": f"https://github.com/{DEFAULT_REPOSITORY}/releases/download/{project_tag}/{MODULE_NAME}-{project_tag}.zip",
        "changelog": f"https://raw.githubusercontent.com/{DEFAULT_REPOSITORY}/HEAD/CHANGELOG.md",
    }
    (PATH_BUILD / "updater.json").write_text(json.dumps(updater, indent=4), newline="\n")


def package_module(project_tag: str):
    logger.info("Creating release zip")
    module_zip = PATH_BUILD / f"{MODULE_NAME}-{project_tag}.zip"

    with zipfile.ZipFile(module_zip, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for root, _, files in os.walk(PATH_BUILD_TMP):
            for file_name in files:
                if file_name in {"placeholder", ".gitkeep"}:
                    continue
                source = Path(root) / file_name
                target = source.relative_to(PATH_BUILD_TMP)
                zf.write(source, arcname=target)

    shutil.rmtree(PATH_BUILD_TMP)


def do_build(project_tag: str):
    project_tag = sanitize_version(project_tag)
    create_module(project_tag)

    for arch, payload in ARCH_PAYLOADS.items():
        copy_payload(arch, payload)

    package_module(project_tag)
    create_updater_json(project_tag)
    logger.info("Build finished")
