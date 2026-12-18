"""The local runner must exercise active source, not the archived starter."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

PROJECT = Path(__file__).resolve().parents[1]


@unittest.skipUnless(shutil.which("bash"), "runner requires Bash")
class LocalTestRunner(unittest.TestCase):
    def test_a_bad_active_checkout_cannot_pass_using_archived_tests(self):
        with tempfile.TemporaryDirectory() as tmp:
            checkout = Path(tmp) / "project"
            shutil.copytree(PROJECT, checkout, ignore=shutil.ignore_patterns(".project14_work", "__pycache__"))
            test_module = checkout / "source/tests/test_coverage_guide.py"
            with test_module.open("a", encoding="utf-8") as stream:
                stream.write("\n\ndef test_new_active_source_failure():\n    assert False, 'active source marker'\n")
            env = dict(os.environ, PATH=str(Path(sys.executable).parent) + os.pathsep + os.environ["PATH"])
            result = subprocess.run(["bash", "run_python_tests.sh"], cwd=checkout, env=env,
                                    text=True, capture_output=True, timeout=45)
            self.assertNotEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("active source marker", result.stdout)
            self.assertFalse((checkout / ".project14_work").exists())
