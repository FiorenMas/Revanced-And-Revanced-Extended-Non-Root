"""Verify every original APK signature before APKEditor changes the archive."""
import hashlib
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import BadZipFile, ZipFile

from apk_publisher_digest import publisher_digest

# TickTick publisher certificate, independent of the app version.
CERTIFICATE = "80efccbbbc822a799ff7e787b889d02f3376cc4b829875eaa237adf19e578196"


def verify_certificate(output):
    digest = publisher_digest(output)
    if digest != CERTIFICATE:
        raise ValueError(f"Unexpected publisher SHA-256: {digest}")

def main(archive, apksigner):
    with open(archive, "rb") as source:
        print(f"[+] Stock archive SHA-256: {hashlib.file_digest(source, 'sha256').hexdigest()}", flush=True)
    with ZipFile(archive) as bundle, tempfile.TemporaryDirectory() as tmp:
        splits = [item for item in bundle.infolist() if item.filename.lower().endswith(".apk") and not item.is_dir()]
        if not splits:
            raise ValueError("No APK splits in downloaded archive")
        print(f"[+] Verifying {len(splits)} original APK signatures", flush=True)
        for item in splits:
            apk = Path(tmp) / "split.apk"
            with bundle.open(item) as source, apk.open("wb") as output:
                shutil.copyfileobj(source, output)
            result = subprocess.run([apksigner, "verify", "--verbose", "--print-certs", str(apk)],
                                    capture_output=True, text=True, timeout=60)
            if result.returncode:
                raise ValueError(f"{item.filename}: apksigner exited {result.returncode}: {result.stderr.strip()}")
            try:
                verify_certificate(result.stdout)
            except ValueError as exc:
                raise ValueError(f"{item.filename}: {exc}") from exc
        print(f"[+] Verified publisher signatures on {len(splits)} original APKs", flush=True)


if __name__ == "__main__":
    try:
        main(*sys.argv[1:])
    except (BadZipFile, OSError, ValueError, subprocess.SubprocessError) as exc:
        print(f"[-] TickTick archive verification failed: {exc}", file=sys.stderr)
        sys.exit(1)
