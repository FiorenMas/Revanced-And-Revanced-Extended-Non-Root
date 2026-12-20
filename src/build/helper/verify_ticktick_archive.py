"""Verify every original APK signature before APKEditor changes the archive."""
import hashlib
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from zipfile import BadZipFile, ZipFile

# TickTick publisher certificate, independent of the app version.
CERTIFICATE = "80efccbbbc822a799ff7e787b889d02f3376cc4b829875eaa237adf19e578196"
# SDK 36 and earlier use numbered or SDK-range signers; SDK 37 names the
# signature scheme (for example V2 Signer: or V3.0 Signer:).
SIGNER = re.compile(
    r"(?:Signer (?:#\d+|\(minSdkVersion=.*\))|"
    r"V(?:1|2|3(?:\.[01])?|4) Signer(?: #\d+)?(?: \(.*\))?):?"
)


def verify_certificate(output):
    digests = set()
    labels = set()
    for line in output.splitlines():
        line = line.strip()
        if line.startswith("Number of signers:") and line != "Number of signers: 1":
            raise ValueError(f"Unexpected {line}")
        if " certificate SHA-256 digest:" not in line:
            continue
        label, digest = line.split(" certificate SHA-256 digest:", 1)
        if label.rstrip(":") == "Source Stamp Signer":
            continue  # A store stamp is not an APK publisher signature.
        digest = digest.strip().lower()
        if not SIGNER.fullmatch(label) or not re.fullmatch(r"[0-9a-f]{64}", digest):
            raise ValueError(f"Unrecognized signer record: {line}")
        number = re.search(r"Signer #(\d+)", label)
        if label in labels or (number and number.group(1) != "1"):
            raise ValueError(f"Unexpected additional signer record: {label}")
        labels.add(label)
        digests.add(digest)
    if not digests:
        raise ValueError("No publisher SHA-256 digest in apksigner output")
    if digests != {CERTIFICATE}:
        raise ValueError(f"Unexpected publisher SHA-256: {', '.join(sorted(digests))}")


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
