"""Offline regression coverage for SDK signer output; no real APK downloads."""
import contextlib
import io
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from verify_ticktick_archive import CERTIFICATE, main, verify_certificate
from apk_publisher_digest import publisher_digest, publisher_digests

OTHER = "a" * 64


def record(label, digest=CERTIFICATE):
    return f"{label} certificate SHA-256 digest: {digest}\n"


class CertificateTests(unittest.TestCase):
    def test_old_sdk(self):
        verify_certificate("Number of signers: 1\n" + record("Signer #1"))

    def test_sdk_37(self):
        for label in ("V1 Signer:", "V2 Signer:", "V3.0 Signer:", "V3.1 Signer:"):
            with self.subTest(label=label):
                verify_certificate("Number of signers: 1\n" + record(label))

    def test_sdk_range_and_multiple_schemes(self):
        verify_certificate(record("Signer (minSdkVersion=24, maxSdkVersion=32)") +
                           record("V3.0 Signer:") + record("V2 Signer:", CERTIFICATE.upper()))

    def test_source_stamp_is_not_publisher(self):
        verify_certificate(record("V2 Signer:") + record("Source Stamp Signer", OTHER))
        with self.assertRaises(ValueError):
            verify_certificate(record("Source Stamp Signer", CERTIFICATE))

    def test_wrong_mixed_missing_or_malformed_signers(self):
        for output in (record("V2 Signer:", OTHER),
                       record("Signer #1") + record("Signer #2", OTHER),
                       record("Signer #1") + record("Signer #2"),
                       record("V2 Signer:") + record("V3.0 Signer:", OTHER),
                       "Number of signers: 2\n" + record("Signer #1") + record("Signer #2"),
                       "Signer #1 public key SHA-256 digest: " + CERTIFICATE,
                       record("V2 Signer:", CERTIFICATE[:-1]),
                       record("Unknown signer"), ""):
            with self.subTest(output=output), self.assertRaises(ValueError):
                verify_certificate(output)

    def test_sdk_37_qualified_signer_from_ci(self):
        digest = "990fae0816f004ce277129ce118cac3f078f13db669dc6a117da5a94cf4f265d"
        label = "V3.1 Signer: (minSdkVersion=33, maxSdkVersion=2147483647)"
        self.assertEqual(publisher_digest(record(label, digest)), digest)
        verify_certificate(record(label))
        with self.assertRaises(ValueError):
            publisher_digest(record(label, digest) + record(label, digest))
        with self.assertRaises(ValueError):
            publisher_digest(record("V3.1 Signer: (minSdkVersion=bad)", digest))

    def test_verified_rotation_requires_complete_certificate_set(self):
        old = record("V3.0 Signer: (minSdkVersion=28, maxSdkVersion=32)")
        new = record("V3.1 Signer: (minSdkVersion=33, maxSdkVersion=2147483647)", OTHER)
        self.assertEqual(publisher_digests(old + new, allow_rotation=True), {CERTIFICATE, OTHER})
        self.assertEqual(publisher_digests(new + old + record("V2 Signer:"), allow_rotation=True),
                         {CERTIFICATE, OTHER})
        self.assertNotEqual(publisher_digests(old, allow_rotation=True),
                            publisher_digests(old + new, allow_rotation=True))
        with self.assertRaises(ValueError):
            verify_certificate(old + new)
        with self.assertRaises(ValueError):
            publisher_digests(record("V2 Signer:") + record("V3.0 Signer:", OTHER),
                              allow_rotation=True)
        with self.assertRaises(ValueError):
            publisher_digests("Number of signers: 2\n" + old + new, allow_rotation=True)

    def test_generic_publisher_digest(self):
        self.assertEqual(publisher_digest(record("V2 Signer:", OTHER) +
                                          record("V3.0 Signer:", OTHER)), OTHER)
        with self.assertRaises(ValueError):
            publisher_digest(record("V2 Signer:") + record("V3.0 Signer:", OTHER))
        with self.assertRaises(ValueError):
            publisher_digest(record("Source Stamp Signer", OTHER))

    def test_archive_verification_checks_every_split(self):
        with tempfile.TemporaryDirectory() as tmp:
            archive = Path(tmp) / "stock.xapk"
            with ZipFile(archive, "w") as bundle:
                bundle.writestr("base.apk", b"base fixture")
                bundle.writestr("config.arm64_v8a.apk", b"split fixture")
            good = subprocess.CompletedProcess([], 0, record("V2 Signer:"), "")
            bad = subprocess.CompletedProcess([], 1, record("V2 Signer:"), "DOES NOT VERIFY")
            with patch("verify_ticktick_archive.subprocess.run", side_effect=[good, good]) as signer:
                with contextlib.redirect_stdout(io.StringIO()):
                    main(archive, "apksigner")
                self.assertEqual(signer.call_count, 2)
            with patch("verify_ticktick_archive.subprocess.run", side_effect=[good, bad]):
                with contextlib.redirect_stdout(io.StringIO()), self.assertRaisesRegex(ValueError, "config.arm64_v8a.apk"):
                    main(archive, "apksigner")


if __name__ == "__main__":
    unittest.main()
