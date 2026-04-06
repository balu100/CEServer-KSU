import os
import re
from datetime import datetime, timezone


def _sanitize(version: str) -> str:
    if not re.fullmatch(r"[0-9A-Za-z._-]+", version):
        raise ValueError(f"Unsupported version string: {version}")
    return version


def resolve_project_version() -> str:
    candidates = [
        os.getenv("PROJECT_VERSION"),
        os.getenv("RELEASE_VERSION"),
        os.getenv("GITHUB_REF_NAME") if os.getenv("GITHUB_REF_TYPE") == "tag" else None,
    ]

    for candidate in candidates:
        if candidate:
            return _sanitize(candidate)

    return datetime.now(timezone.utc).strftime("0.1.%Y%m%d")
