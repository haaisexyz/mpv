"""Package verified upstream Windows builds. Pass the mpv ZIP, FFmpeg ZIP and output folder."""
import hashlib
import shutil
import sys
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
NAME = "mpv-0.0.1-alpha-windows-x64"
CONFIG = ("input.conf", "menu.conf", "mpv.conf", "script-opts/osc.conf",
          "scripts/imagem.lua", "scripts/osc.lua", "scripts/trecho.lua")


def verify(path, expected):
    with path.open("rb") as stream:
        digest = hashlib.file_digest(stream, "sha256").hexdigest()
    if digest != expected:
        raise ValueError(f"Unexpected SHA-256 for {path}")


def package(player, encoder, dest):
    verify(player, "c7d4ff6a67dd33659f71d81efa56335fea2213c7522fd67235f3abf0d9ea1dbd")
    verify(encoder, "f9a83be8f97b8989a223a15e4af234accd0842bacf7c126af5a3aae759785e48")
    dest.mkdir(parents=True, exist_ok=True)
    with ZipFile(dest / (NAME + ".zip"), "x", ZIP_DEFLATED, compresslevel=5) as out:
        def copy(archive, src, dst):
            with archive.open(src) as source, out.open(NAME + "/" + dst, "w") as target:
                shutil.copyfileobj(source, target, 1024 * 1024)

        with ZipFile(player) as archive:
            for item in ("mpv.exe", "mpv.com", "libbluray-awt-j2se-1.5.1.jar",
                         "libbluray-j2se-1.5.1.jar", "LICENSE.GPL"):
                copy(archive, item, item)
        with ZipFile(encoder) as archive:
            prefix = "ffmpeg-9.1-full_build/"
            copy(archive, prefix + "bin/ffmpeg.exe", "ffmpeg.exe")
            for item in ("LICENSE", "README.txt"):
                copy(archive, prefix + item, "licenses/ffmpeg/" + item)
        for item in ("Copyright", "LICENSE.LGPL", "PORTABLE.md"):
            out.write(ROOT / item, NAME + "/" + item)
        for item in CONFIG:
            path = "portable_config/" + item
            out.write(ROOT / path, NAME + "/" + path)


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit("Python 3.11+ required. Usage: package-portable.py MPV.zip FFMPEG.zip OUTPUT_DIR")
    package(*map(Path, sys.argv[1:]))
