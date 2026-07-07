#!/usr/bin/env python3
"""Extract Canvas Authoring MCP connection values from a Power Apps Studio URL."""

import argparse
import json
import re
import sys
from urllib.parse import parse_qs, unquote, urlparse


GUID_RE = re.compile(
    r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}"
)


def first(values):
    return values[0] if values else None


def extract_environment_id(parsed, query):
    path_parts = [part for part in parsed.path.split("/") if part]

    for marker in ("e", "environments"):
        if marker in path_parts:
            index = path_parts.index(marker)
            if len(path_parts) > index + 1:
                return path_parts[index + 1]

    for key in ("environmentId", "environmentid", "env", "environment"):
        value = first(query.get(key))
        if value:
            return value

    return None


def extract_app_id(query):
    for key in ("app-id", "appid", "appId"):
        value = first(query.get(key))
        if not value:
            continue

        decoded = unquote(value)
        matches = GUID_RE.findall(decoded)
        if matches:
            return matches[-1]

    return None


def infer_cluster_category(hostname):
    host = (hostname or "").lower()
    if "appsplatform.us" in host or "powerapps.us" in host:
        return "gov"
    if "powerapps.cn" in host:
        return "china"
    return "prod"


def parse_designer_url(url):
    parsed = urlparse(url.strip())
    query = parse_qs(parsed.query)

    environment_id = extract_environment_id(parsed, query)
    app_id = extract_app_id(query)
    cluster_category = infer_cluster_category(parsed.hostname)

    missing = []
    if not environment_id:
        missing.append("environment_id")
    if not app_id:
        missing.append("app_id")

    if missing:
        raise ValueError(f"Could not extract: {', '.join(missing)}")

    return {
        "environment_id": environment_id,
        "app_id": app_id,
        "cluster_category": cluster_category,
        "auth_flow": "browser",
    }


def main():
    parser = argparse.ArgumentParser(
        description="Extract Canvas Authoring MCP connect payload from a Power Apps Studio Designer URL."
    )
    parser.add_argument("url", help="Power Apps Studio Designer URL")
    parser.add_argument(
        "--json",
        action="store_true",
        help="Print only the JSON payload for mcp__canvas_authoring.connect.",
    )
    args = parser.parse_args()

    try:
        payload = parse_designer_url(args.url)
    except ValueError as error:
        print(f"Error: {error}", file=sys.stderr)
        return 1

    if args.json:
        print(json.dumps(payload, indent=2))
        return 0

    print("MCP connect payload:")
    print(json.dumps(payload, indent=2))
    print()
    print("Use these values with mcp__canvas_authoring.connect before sync_canvas or compile_canvas.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

