#!/usr/bin/env python3
"""Validate the example Tailscale policy (HuJSON: JSON with comments and trailing commas)."""
import json
import re
import sys


def strip_hujson(text: str) -> str:
    out, i, in_str = [], 0, False
    while i < len(text):
        c = text[i]
        if in_str:
            out.append(c)
            if c == "\\":
                out.append(text[i + 1])
                i += 1
            elif c == '"':
                in_str = False
        elif c == '"':
            in_str = True
            out.append(c)
        elif text.startswith("//", i):
            while i < len(text) and text[i] != "\n":
                i += 1
            continue
        else:
            out.append(c)
        i += 1
    return re.sub(r",(\s*[}\]])", r"\1", "".join(out))


def main(path: str) -> int:
    policy = json.loads(strip_hujson(open(path, encoding="utf-8").read()))
    hosts = policy.get("hosts", {})
    errors = []
    if not policy.get("grants"):
        errors.append("no grants defined")
    if not policy.get("tests"):
        errors.append("no tests defined")
    for n, g in enumerate(policy.get("grants", [])):
        for name in g.get("src", []) + g.get("dst", []):
            if name not in hosts and name != "*":
                errors.append(f"grant {n}: unknown host '{name}'")
        if "*" in g.get("src", []) and "*" in g.get("dst", []):
            errors.append(f"grant {n}: allow-all grant defeats default-deny")
    for err in errors:
        print("ERROR:", err)
    print(f"{len(hosts)} hosts, {len(policy.get('grants', []))} grants, {len(policy.get('tests', []))} tests")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
