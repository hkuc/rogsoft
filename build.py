#!/usr/bin/env python3
"""Build and verify Koolshare offline plugin archives."""

import argparse
import gzip
import hashlib
import io
import json
import tarfile
from datetime import datetime
from pathlib import Path
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
MODULES = ("claudeguard", "netwatchdog")


def archive_plugin(source, version, output):
    entries = [source, *sorted(source.rglob("*"))]
    with output.open("wb") as target:
        with gzip.GzipFile(filename="", mode="wb", fileobj=target, mtime=0) as compressed:
            with tarfile.open(fileobj=compressed, mode="w", format=tarfile.USTAR_FORMAT) as archive:
                for path in entries:
                    if path.is_symlink() or not (path.is_file() or path.is_dir()):
                        raise ValueError(f"Unsupported payload entry: {path}")
                    if path.name in (".DS_Store", ".git", "version"):
                        raise ValueError(f"Unexpected payload entry: {path}")

                    relative = path.relative_to(source.parent)
                    info = archive.gettarinfo(str(path), relative.as_posix())
                    info.uid = info.gid = info.mtime = 0
                    info.uname = info.gname = "root"
                    info.mode = 0o755 if path.is_dir() or info.mode & 0o111 else 0o644
                    if path.is_file():
                        with path.open("rb") as content:
                            archive.addfile(info, content)
                    else:
                        archive.addfile(info)

                content = (version + "\n").encode("utf-8")
                info = tarfile.TarInfo(f"{source.name}/version")
                info.size = len(content)
                info.mode = 0o644
                info.uname = info.gname = "root"
                archive.addfile(info, io.BytesIO(content))


def build(module, check):
    directory = ROOT / module
    source = directory / module
    config_path = directory / "config.json.js"
    config = json.loads(config_path.read_text(encoding="utf-8"))
    version = config["version"]
    platform = (source / ".valid").read_text(encoding="utf-8").strip()
    if config["module"] != module or platform not in config["platforms"]:
        raise ValueError(f"Invalid metadata for {module}")
    if not (source / "install.sh").is_file() or not (source / "webs" / config["home_url"]).is_file():
        raise ValueError(f"Missing installer or module page for {module}")

    with TemporaryDirectory(prefix="build-", dir=directory) as scratch:
        output = Path(scratch) / f"{module}.tar.gz"
        archive_plugin(source, version, output)
        digest = hashlib.md5(output.read_bytes(), usedforsecurity=False).hexdigest()
        archive_path = directory / output.name
        version_path = directory / "version"
        version_text = f"{version}\n{digest}\n"
        if check:
            if (
                not archive_path.is_file()
                or archive_path.read_bytes() != output.read_bytes()
                or not version_path.is_file()
                or version_path.read_text(encoding="utf-8") != version_text
                or config.get("md5") != digest
                or not config.get("build_date")
            ):
                raise ValueError(f"Release files are out of date for {module}")
        else:
            if config.get("md5") != digest or not config.get("build_date"):
                config["build_date"] = datetime.now().strftime("%Y-%m-%d_%H:%M:%S")
            config["md5"] = digest
            output.replace(archive_path)
            version_path.write_text(version_text, encoding="utf-8")
            config_path.write_text(json.dumps(config, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(f"{module} {version} [{platform}] MD5 {digest}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("module", choices=MODULES, nargs="?", help="default: build both plugins")
    parser.add_argument("--check", action="store_true", help="verify release files without changing them")
    args = parser.parse_args()
    for module in (args.module,) if args.module else MODULES:
        build(module, args.check)


if __name__ == "__main__":
    main()
