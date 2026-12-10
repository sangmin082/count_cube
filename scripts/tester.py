#!/usr/bin/env python3
"""TestFlight 내부 테스터 그룹을 만들고 계정 소유자를 테스터로 넣는다.

- 앱에 내부 그룹("내부 테스터")이 없으면 만든다. 새 빌드가 자동으로 배포된다.
- 팀의 계정 소유자(ACCOUNT_HOLDER)를 그 그룹에 넣는다. 이미 있으면 그대로 둔다.
- 공개 저장소의 로그에 남지 않도록 이메일은 출력하지 않는다.

환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""
import argparse
import json
import sys
import urllib.error
import urllib.parse
import urllib.request

import asc

GROUP = "내부 테스터"


def call(method, path, params=None, body=None, secret=""):
    """asc.call과 같지만 오류 메시지에서 이메일을 가린다."""
    url = asc.API + path
    if params:
        url += "?" + urllib.parse.urlencode(params)
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", "Bearer " + asc.token())
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req) as res:
            text = res.read()
            return json.loads(text) if text else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode(errors="replace")
        if secret:
            detail = detail.replace(secret, "***")
        sys.exit(f"::error::App Store Connect API {method} {path.split('?')[0]} 실패 ({e.code}): {detail}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle-id", required=True)
    args = parser.parse_args()

    app = asc.find_app(args.bundle_id)
    if app is None:
        sys.exit(f"::error::App Store Connect에 {args.bundle_id} 앱이 없습니다.")
    app_id = app["id"]

    groups = call("GET", f"/v1/apps/{app_id}/betaGroups", {"limit": 200})["data"]
    group = next((g for g in groups if g["attributes"].get("isInternalGroup")), None)
    if group is None:
        group = call("POST", "/v1/betaGroups", body={"data": {
            "type": "betaGroups",
            "attributes": {"name": GROUP, "isInternalGroup": True, "hasAccessToAllBuilds": True},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
        }})["data"]
        print("내부 그룹을 만들었습니다")
    else:
        print("내부 그룹이 이미 있습니다")
    group_id = group["id"]

    users = call("GET", "/v1/users", {"limit": 200})["data"]
    holder = next((u for u in users if "ACCOUNT_HOLDER" in u["attributes"].get("roles", [])), None)
    if holder is None:
        sys.exit("::error::계정 소유자를 찾지 못했습니다.")
    email = holder["attributes"]["username"]

    existing = call("GET", "/v1/betaTesters",
                    {"filter[email]": email, "filter[betaGroups]": group_id}, secret=email)["data"]
    if existing:
        print("계정 소유자는 이미 테스터입니다")
        return
    call("POST", "/v1/betaTesters", secret=email, body={"data": {
        "type": "betaTesters",
        "attributes": {
            "email": email,
            "firstName": holder["attributes"].get("firstName") or "Tester",
            "lastName": holder["attributes"].get("lastName") or "Tester",
        },
        "relationships": {"betaGroups": {"data": [{"type": "betaGroups", "id": group_id}]}},
    }})
    print("계정 소유자를 내부 테스터로 넣었습니다")


if __name__ == "__main__":
    main()
