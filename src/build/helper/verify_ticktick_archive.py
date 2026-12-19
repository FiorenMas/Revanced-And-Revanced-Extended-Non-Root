"""Verify each original split against TickTick's known publisher certificate."""
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import BadZipFile, ZipFile

# APKMirror certificate SHA-256, corroborated by the provider's baseline SHA-1.
CERTIFICATE = "80efccbbbc822a799ff7e787b889d02f3376cc4b829875eaa237adf19e578196"


def main(archive, apksigner):
    with ZipFile(archive) as bundle, tempfile.TemporaryDirectory() as tmp:
        splits = [item for item in bundle.infolist() if item.filename.endswith(".apk") and not item.is_dir()]
        if not splits:
            raise ValueError("No APK splits in downloaded archive")
        for item in splits:
            apk = Path(tmp) / "split.apk"
            with bundle.open(item) as source, apk.open("wb") as output:
                shutil.copyfileobj(source, output)
            result = subprocess.run([apksigner, "verify", "--print-certs", str(apk)],
                                    capture_output=True, text=True, check=True, timeout=30)
            digests = re.findall(r"^Signer #\d+ certificate SHA-256 digest: ([a-fA-F0-9]+)$",
                                 result.stdout, re.MULTILINE)
            if [digest.lower() for digest in digests] != [CERTIFICATE]:
                raise ValueError("Unexpected TickTick publisher certificate")
        print(f"[+] Verified publisher signatures on {len(splits)} original APKs")


if __name__ == "__main__":
    try:
        main(*sys.argv[1:])
    except (BadZipFile, OSError, ValueError, subprocess.SubprocessError) as exc:
        print(f"[-] TickTick archive verification failed: {type(exc).__name__}", file=sys.stderr)
        sys.exit(1)
