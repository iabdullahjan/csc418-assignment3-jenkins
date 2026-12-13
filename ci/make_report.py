"""Convert pytest's JUnit XML results into the JSON test report.

Usage:  python ci/make_report.py results.xml test-report.json

The build information (job name, build number, agent name, commit, branch)
comes from the environment variables that Jenkins sets automatically for
every build. When the script is run by hand outside Jenkins they show "local".
"""
import json
import os
import sys
import xml.etree.ElementTree as ET
from datetime import datetime, timezone


def env(name, default="local"):
    return os.environ.get(name) or default


def read_tests(xml_path):
    """Return a list of {name, result, failure_message} from the JUnit XML file."""
    tests = []
    if not os.path.exists(xml_path):
        # pytest did not even run (for example the install step failed)
        return tests

    root = ET.parse(xml_path).getroot()
    for case in root.iter("testcase"):
        result = "passed"
        message = None
        for tag in ("failure", "error", "skipped"):
            element = case.find(tag)
            if element is not None:
                result = "skipped" if tag == "skipped" else "failed"
                message = element.get("message") or (element.text or "").strip()
                break
        tests.append({
            "name": case.get("name"),
            "result": result,
            "failure_message": message if result == "failed" else None,
        })
    return tests


def make_report(xml_path):
    tests = read_tests(xml_path)
    passed = sum(1 for t in tests if t["result"] == "passed")
    failed = sum(1 for t in tests if t["result"] == "failed")
    skipped = sum(1 for t in tests if t["result"] == "skipped")
    return {
        "student": "Mian Abdullah Jan (FA23-BSE-019)",
        "ci_server": "Jenkins",
        "job_name": env("JOB_NAME"),
        "build_number": env("BUILD_NUMBER"),
        "build_id": env("BUILD_TAG"),
        "build_url": env("BUILD_URL"),
        "agent_name": env("NODE_NAME"),
        "repository": env("GIT_URL"),
        "branch": env("GIT_BRANCH"),
        "commit_sha": env("GIT_COMMIT"),
        "timestamp": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "tests": tests,
        "total": len(tests),
        "passed": passed,
        "failed": failed,
        "skipped": skipped,
        # No tests at all also counts as failed, because nothing was proven.
        "overall_status": "passed" if tests and failed == 0 else "failed",
    }


if __name__ == "__main__":
    xml_file = sys.argv[1] if len(sys.argv) > 1 else "results.xml"
    out_file = sys.argv[2] if len(sys.argv) > 2 else "test-report.json"
    report = make_report(xml_file)
    with open(out_file, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(f"Wrote {out_file}: {report['overall_status'].upper()} "
          f"({report['passed']} passed, {report['failed']} failed, {report['total']} total)")
