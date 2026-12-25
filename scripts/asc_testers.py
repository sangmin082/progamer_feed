#!/usr/bin/env python3
"""TestFlight 내부 테스터 그룹을 만들고 계정 관리자를 넣는다.

- 앱에 내부 그룹이 없으면 "Internal"을 만든다(모든 빌드 자동 배포).
- App Store Connect 사용자 중 계정 소유자·관리자를 그 그룹의 테스터로 추가한다.

공개 저장소의 로그에 남지 않도록 이메일은 출력하지 않는다.
환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""

import argparse
import json
import sys
import urllib.error
import urllib.parse
import urllib.request

from asc import API, find_app, summary, token

GROUP_NAME = "Internal"
ROLES = {"ACCOUNT_HOLDER", "ADMIN"}


def call(method, path, params=None, body=None):
    """(상태 코드, 응답)을 돌려준다. 실패해도 끝내지 않는다."""
    url = API + path
    if params:
        url += "?" + urllib.parse.urlencode(params)
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", "Bearer " + token())
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req) as res:
            text = res.read().decode()
            return res.status, json.loads(text) if text else {}
    except urllib.error.HTTPError as e:
        text = e.read().decode(errors="replace")
        try:
            return e.code, json.loads(text)
        except ValueError:
            return e.code, {"errors": [{"detail": text}]}


def error_text(response):
    return "; ".join(e.get("detail") or e.get("title") or "?" for e in response.get("errors", [])) or "알 수 없는 오류"


def ensure_group(app_id):
    status, res = call("GET", "/v1/betaGroups", {"filter[app]": app_id, "filter[isInternalGroup]": "true"})
    if status != 200:
        sys.exit(f"::error::내부 그룹 조회 실패 ({status}): {error_text(res)}")
    if res["data"]:
        group = res["data"][0]
        print(f"내부 그룹 있음: {group['attributes']['name']}")
        return group["id"]
    status, res = call("POST", "/v1/betaGroups", body={"data": {
        "type": "betaGroups",
        "attributes": {"name": GROUP_NAME, "isInternalGroup": True, "hasAccessToAllBuilds": True},
        "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
    }})
    if status != 201:
        sys.exit(f"::error::내부 그룹 생성 실패 ({status}): {error_text(res)}")
    print(f"내부 그룹 만듦: {GROUP_NAME}")
    return res["data"]["id"]


def add_tester(group_id, user):
    """추가했으면 True, 이미 있었으면 False."""
    attrs = user["attributes"]
    email = attrs["username"]
    status, res = call("GET", "/v1/betaTesters", {"filter[email]": email, "filter[betaGroups]": group_id})
    if status == 200 and res["data"]:
        return False
    status, res = call("POST", "/v1/betaTesters", body={"data": {
        "type": "betaTesters",
        "attributes": {"email": email, "firstName": attrs.get("firstName"), "lastName": attrs.get("lastName")},
        "relationships": {"betaGroups": {"data": [{"type": "betaGroups", "id": group_id}]}},
    }})
    if status in (200, 201):
        return True
    # 이미 다른 앱의 테스터로 등록된 사람은 기존 레코드를 그룹에 연결한다
    status2, found = call("GET", "/v1/betaTesters", {"filter[email]": email, "limit": 1})
    if status2 == 200 and found["data"]:
        status3, res3 = call("POST", f"/v1/betaGroups/{group_id}/relationships/betaTesters",
                             body={"data": [{"type": "betaTesters", "id": found["data"][0]["id"]}]})
        if status3 in (200, 204):
            return True
        res = res3
    sys.exit(f"::error::테스터 추가 실패 ({status}): {error_text(res)}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle-id", required=True)
    args = parser.parse_args()

    app = find_app(args.bundle_id)
    if app is None:
        sys.exit(f"::error::App Store Connect에 {args.bundle_id} 앱이 없습니다.")
    group_id = ensure_group(app["id"])

    status, res = call("GET", "/v1/users", {"limit": 200})
    if status != 200:
        sys.exit(f"::error::사용자 조회 실패 ({status}): {error_text(res)}")
    admins = [u for u in res["data"] if ROLES & set(u["attributes"].get("roles") or [])]
    if not admins:
        sys.exit("::error::계정 소유자·관리자 사용자를 찾지 못했습니다.")

    added = sum(add_tester(group_id, user) for user in admins)
    summary(
        "## TestFlight 내부 테스터\n\n"
        f"- 대상(계정 소유자·관리자): {len(admins)}명\n"
        f"- 새로 추가: {added}명, 이미 등록됨: {len(admins) - added}명\n\n"
        "빌드 처리가 끝나면 TestFlight 앱에 나타납니다."
    )


if __name__ == "__main__":
    main()
