"""Read publisher certificates from verified apksigner output."""
import re
import subprocess
import sys

# SDK 37 can put the colon before the SDK range, not just at the end.
SDK_RANGE = r"\(minSdkVersion=\d+(?: \(dev release=true\))?, maxSdkVersion=\d+\)"
SIGNER = re.compile(
    rf"(?:Signer #\d+|Signer {SDK_RANGE}|"
    rf"V(?:1|2|3(?:\.[01])?|4) Signer(?: #\d+)?(?::? {SDK_RANGE})?):?"
)


def publisher_digests(output, *, allow_rotation=False):
    digests = set()
    range_digests = set()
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
        label = label.replace(": (", " (").rstrip(":")
        number = re.search(r"Signer #(\d+)", label)
        if label in labels or (number and number.group(1) != "1"):
            raise ValueError(f"Unexpected additional signer record: {label}")
        labels.add(label)
        digests.add(digest)
        if " (minSdkVersion=" in label:
            range_digests.add(digest)
    if not digests:
        raise ValueError("No publisher SHA-256 digest in apksigner output")
    # Verified v3.1 rotation can report different keys for different SDKs.
    # Only the 17TRACK reference comparison permits this, and every digest
    # must appear in an SDK-qualified signer record. Never pick just one key.
    if len(digests) != 1 and not (allow_rotation and digests == range_digests):
        raise ValueError("Conflicting publisher SHA-256 digests")
    return digests


def publisher_digest(output):
    return next(iter(publisher_digests(output)))


if __name__ == "__main__":
    try:
        result = subprocess.run([sys.argv[1], "verify", "--verbose", "--print-certs", sys.argv[2]],
                                capture_output=True, text=True, timeout=60, check=True)
        print(",".join(sorted(publisher_digests(result.stdout, allow_rotation=True))))
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        print(f"[-] APK publisher verification failed: {exc}", file=sys.stderr)
        sys.exit(1)
