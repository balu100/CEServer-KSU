#!/usr/bin/env python3
import build
import util


def main():
    version = util.resolve_project_version()
    print(f"Building MagiskCEServer {version}")
    build.do_build(version)


if __name__ == "__main__":
    main()
