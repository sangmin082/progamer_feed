#!/usr/bin/env python3
"""App Store Connect API로 프로게이머 키우기의 출시 준비를 한다.

--mode inspect      지금 상태만 보여 준다 (아무것도 바꾸지 않음)
--mode apply        아래를 만들거나 고친다. 여러 번 돌려도 결과는 같다.
  1. 앱 정보: 부제, 개인정보 처리방침 URL, 카테고리, 콘텐츠 권한
  2. 앱 버전: 버전 만들기, 설명·키워드·프로모션 문구·URL(docs/APP_STORE.md), 저작권, 빌드 연결, 심사 메모
  3. 연령 등급 설문, 무료 가격, 판매 국가
--mode screenshots  한국어 스크린샷을 --shots-dir/ko 의 png로 바꾼다
--mode submit       앱 버전을 심사에 제출한다

사람이 해야 하는 일은 하지 않는다: 앱 개인정보 보호(API가 없음).
연락처 같은 개인정보는 로그에 찍지 않는다.

환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""

import argparse
import hashlib
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import jwt

API = "https://api.appstoreconnect.apple.com"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

EDITABLE_VERSION_STATES = {
    "PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY",
}


class ApiError(Exception):
    pass


# MARK: - API

def token():
    with open(os.environ["ASC_KEY_PATH"]) as f:
        key = f.read()
    now = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 1200, "aud": "appstoreconnect-v1"},
        key,
        algorithm="ES256",
        headers={"kid": os.environ["ASC_KEY_ID"], "typ": "JWT"},
    )


def call(method, path, params=None, body=None):
    url = path if path.startswith("http") else API + path
    if params:
        url += ("&" if "?" in url else "?") + urllib.parse.urlencode(params)
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", "Bearer " + token())
    if data is not None:
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=60) as res:
            raw = res.read()
            return json.loads(raw) if raw else None
    except urllib.error.HTTPError as e:
        detail = e.read().decode(errors="replace")
        try:
            errors = json.loads(detail).get("errors", [])
            parts = []
            for err in errors:
                text = f"{err.get('code')}: {err.get('detail') or err.get('title')}"
                if err.get("source"):
                    text += f" {err['source']}"
                parts.append(text)
            detail = " | ".join(parts) or detail
        except ValueError:
            pass
        short = path.replace(API, "")
        raise ApiError(f"{method} {short} → {e.code}: {detail}") from None


def get_or_none(path, params=None):
    try:
        return call("GET", path, params)
    except ApiError as e:
        if "→ 404" in str(e):
            return None
        raise


def get_all(path, params=None):
    out = []
    res = call("GET", path, params)
    while True:
        out += res.get("data", [])
        nxt = (res.get("links") or {}).get("next")
        if not nxt:
            return out
        res = call("GET", nxt)


def related(res):
    """GET .../relationship 응답의 data (없으면 None)"""
    if not res:
        return None
    return res.get("data") or None


# MARK: - 문서에서 문구 읽기

def store_texts():
    text = open(os.path.join(ROOT, "docs", "APP_STORE.md"), encoding="utf-8").read()

    def block(marker):
        at = text.index(marker)
        return re.findall(r"```\n(.*?)\n```", text[at:], re.S)[0].strip()

    def table_value(label):
        line = re.search(r"^\| " + re.escape(label) + r" \| (.+?) \|$", text, re.M)
        return line.group(1).strip()

    texts = {
        "subtitle": table_value("부제 (30)"),
        "privacyUrl": table_value("개인정보 처리방침 URL"),
        "copyright": table_value("저작권"),
        "version": {
            "description": block("### 설명 (4000)"),
            "keywords": block("### 키워드 (100)"),
            "promotionalText": block("### 프로모션 텍스트 (170)"),
            "supportUrl": table_value("지원 URL"),
            "marketingUrl": table_value("마케팅 URL (선택)"),
        },
        "reviewNotes": block("### 앱 심사 정보 › 메모"),
    }
    limits = [("부제", texts["subtitle"], 30), ("설명", texts["version"]["description"], 4000),
              ("키워드", texts["version"]["keywords"], 100), ("프로모션 텍스트", texts["version"]["promotionalText"], 170),
              ("심사 메모", texts["reviewNotes"], 4000)]
    for name, value, limit in limits:
        if len(value) > limit:
            raise SystemExit(f"{name}가 {limit}자를 넘습니다 ({len(value)}자)")
    return texts


# MARK: - 결과 기록

RESULTS = []


def step(name, func, *args):
    try:
        detail = func(*args)
        RESULTS.append(("✅", name, detail or ""))
        print(f"✅ {name}: {detail or ''}")
        return detail
    except ApiError as e:
        RESULTS.append(("❌", name, str(e)))
        print(f"❌ {name}: {e}")
        return None


def summary(lines):
    path = os.environ.get("GITHUB_STEP_SUMMARY")
    if path:
        with open(path, "a") as f:
            f.write("\n".join(lines) + "\n")


# MARK: - 조회

def find_app(bundle_id):
    apps = call("GET", "/v1/apps", {"filter[bundleId]": bundle_id})["data"]
    app = next((a for a in apps if a["attributes"]["bundleId"] == bundle_id), None)
    if not app:
        raise SystemExit(f"App Store Connect에 {bundle_id} 앱이 없습니다")
    return app


def versions_of(app_id):
    return get_all(f"/v1/apps/{app_id}/appStoreVersions", {"filter[platform]": "IOS", "limit": 50})


def version_state(version):
    attrs = version["attributes"]
    return attrs.get("appVersionState") or attrs.get("appStoreState")


def builds_for(app_id, version_string):
    res = call("GET", "/v1/builds", {
        "filter[app]": app_id,
        "filter[preReleaseVersion.version]": version_string,
        "sort": "-uploadedDate",
        "limit": 20,
    })
    return res.get("data", [])


def inspect(app, version_string):
    app_id = app["id"]
    aa = app["attributes"]
    print(f"\n== 앱: {aa.get('name')} ({app_id}) primaryLocale={aa.get('primaryLocale')} "
          f"contentRights={aa.get('contentRightsDeclaration')}")

    print("\n== 버전")
    for v in versions_of(app_id):
        a = v["attributes"]
        print(f"  {a['versionString']:8} {version_state(v):28} release={a.get('releaseType')} "
              f"copyright={'있음' if a.get('copyright') else '없음'} created={a.get('createdDate')}")

    print(f"\n== 빌드 ({version_string})")
    for b in builds_for(app_id, version_string)[:8]:
        a = b["attributes"]
        print(f"  build {a['version']:5} {a['processingState']:12} expired={a.get('expired')} uploaded={a.get('uploadedDate')}")

    v = next((v for v in versions_of(app_id) if v["attributes"]["versionString"] == version_string), None)
    if v:
        print(f"\n== 버전 {version_string} 메타데이터")
        for loc in get_all(f"/v1/appStoreVersions/{v['id']}/appStoreVersionLocalizations"):
            la = loc["attributes"]
            print(f"  · {la.get('locale')}: description={len(la.get('description') or '')}자 "
                  f"keywords={len(la.get('keywords') or '')}자 promo={len(la.get('promotionalText') or '')}자 "
                  f"support={la.get('supportUrl')} marketing={la.get('marketingUrl')}")
            for shot_set in get_all(f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets"):
                count = len(get_all(f"/v1/appScreenshotSets/{shot_set['id']}/appScreenshots"))
                print(f"     스크린샷 {shot_set['attributes'].get('screenshotDisplayType')}: {count}장")
        build = related(get_or_none(f"/v1/appStoreVersions/{v['id']}/build"))
        print(f"  연결된 빌드: {build['attributes']['version'] if build else '없음'}")
        detail = related(get_or_none(f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail"))
        if detail:
            da = detail["attributes"]
            contact = all(da.get(k) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail"))
            print(f"  심사 정보: 연락처 {'있음' if contact else '빠짐'}, 메모 {len(da.get('notes') or '')}자, "
                  f"데모 계정 필요={da.get('demoAccountRequired')}")
        else:
            print("  심사 정보: 없음")

    print("\n== 앱 정보 / 연령 등급")
    for info in get_all(f"/v1/apps/{app_id}/appInfos"):
        ia = info["attributes"]
        state = ia.get("state") or ia.get("appStoreState")
        print(f"  appInfo {info['id']} state={state}")
        for l in get_all(f"/v1/appInfos/{info['id']}/appInfoLocalizations"):
            la = l["attributes"]
            print(f"   · {la['locale']}: {la.get('name')} / {la.get('subtitle')} / privacy={la.get('privacyPolicyUrl')}")
        for rel in ("primaryCategory", "primarySubcategoryOne", "primarySubcategoryTwo", "secondaryCategory"):
            cat = related(get_or_none(f"/v1/appInfos/{info['id']}/{rel}"))
            print(f"   {rel}: {cat['id'] if cat else '없음'}")
        decl = related(get_or_none(f"/v1/appInfos/{info['id']}/ageRatingDeclaration"))
        if decl:
            print("   연령 등급: " + json.dumps(decl["attributes"], ensure_ascii=False))

    print("\n== 가격 / 판매 국가")
    try:
        prices = call("GET", f"/v1/appPriceSchedules/{app_id}/manualPrices", {"include": "appPricePoint", "limit": 5})
        points = [i["attributes"].get("customerPrice") for i in prices.get("included", [])]
        print(f"  가격: {points or '정해지지 않음'}")
    except ApiError as e:
        print(f"  가격: 정해지지 않음 ({str(e)[:80]})")
    try:
        avail = call("GET", f"/v2/appAvailabilities/{app_id}/territoryAvailabilities", {"limit": 200})
        on = [t for t in avail.get("data", []) if t["attributes"].get("available")]
        print(f"  판매 국가: {len(on)}곳 이상" if on else "  판매 국가: 없음")
    except ApiError as e:
        print(f"  판매 국가: 정해지지 않음 ({str(e)[:80]})")


def short(text, n=40):
    if not text:
        return "없음"
    text = text.replace("\n", " ")
    return text[:n] + ("…" if len(text) > n else "")


def editable_app_info(app_id):
    live = {"READY_FOR_DISTRIBUTION", "READY_FOR_SALE", "REPLACED_WITH_NEW_INFO", "PROCESSING_FOR_DISTRIBUTION"}
    infos = get_all(f"/v1/apps/{app_id}/appInfos")
    editable = [i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState")) not in live]
    if not editable:
        raise ApiError("편집할 수 있는 앱 정보가 없습니다 (새 버전을 먼저 만들어야 함)")
    return editable[0]


# MARK: - 앱 정보

def ensure_app_info(app_id, texts):
    info = editable_app_info(app_id)
    done = []
    for loc in get_all(f"/v1/appInfos/{info['id']}/appInfoLocalizations"):
        la = loc["attributes"]
        if not la["locale"].startswith("ko"):
            done.append(f"{la['locale']} 건너뜀")
            continue
        attrs = {}
        if la.get("subtitle") != texts["subtitle"]:
            attrs["subtitle"] = texts["subtitle"]
        if la.get("privacyPolicyUrl") != texts["privacyUrl"]:
            attrs["privacyPolicyUrl"] = texts["privacyUrl"]
        if attrs:
            call("PATCH", f"/v1/appInfoLocalizations/{loc['id']}", body={"data": {
                "type": "appInfoLocalizations", "id": loc["id"], "attributes": attrs,
            }})
        done.append(f"{la['locale']}: " + ("·".join(attrs) or "그대로"))
    return ", ".join(done) or "한국어 현지화 없음"


def ensure_categories(app_id):
    info = editable_app_info(app_id)
    want = {"primaryCategory": "GAMES", "primarySubcategoryOne": "GAMES_SIMULATION",
            "primarySubcategoryTwo": "GAMES_CASUAL"}
    now = {rel: (related(get_or_none(f"/v1/appInfos/{info['id']}/{rel}")) or {}).get("id") for rel in want}
    if now == want:
        return "그대로 (게임 › 시뮬레이션, 캐주얼)"
    call("PATCH", f"/v1/appInfos/{info['id']}", body={"data": {
        "type": "appInfos", "id": info["id"],
        "relationships": {rel: {"data": {"type": "appCategories", "id": cat}} for rel, cat in want.items()},
    }})
    return "게임 › 시뮬레이션, 캐주얼"


def ensure_content_rights(app):
    if app["attributes"].get("contentRightsDeclaration") == "DOES_NOT_USE_THIRD_PARTY_CONTENT":
        return "그대로"
    call("PATCH", f"/v1/apps/{app['id']}", body={"data": {
        "type": "apps", "id": app["id"],
        "attributes": {"contentRightsDeclaration": "DOES_NOT_USE_THIRD_PARTY_CONTENT"},
    }})
    return "서드파티 콘텐츠 없음으로 설정"


# 광고가 있고, 만화풍 대전·사격 장면이 가끔 나온다. 나머지는 모두 없음.
AGE_RATING = {
    "advertising": True,
    "violenceCartoonOrFantasy": "INFREQUENT_OR_MILD",
    "gunsOrOtherWeapons": "INFREQUENT_OR_MILD",
}
AGE_BOOLEANS = {"gambling", "unrestrictedWebAccess", "lootBox", "healthOrWellnessTopics", "messagingAndChat",
                "parentalControls", "ageAssurance", "userGeneratedContent", "socialMedia", "socialMediaAgeRestricted",
                "sharedLocation", "datingAndRelationships"}
AGE_SKIP = {"kidsAgeBand", "ageRatingOverride", "ageRatingOverrideV2", "koreaAgeRatingOverride", "developerAgeRatingInfoUrl",
            "gracRatingClassificationNumber"}


def ensure_age_rating(app_id):
    decl = related(get_or_none(f"/v1/appInfos/{editable_app_info(app_id)['id']}/ageRatingDeclaration"))
    if not decl:
        raise ApiError("연령 등급 설문을 찾지 못했습니다")
    attrs = {}
    for key, value in decl["attributes"].items():
        if key in AGE_SKIP:
            continue
        want = AGE_RATING.get(key, False if key in AGE_BOOLEANS else "NONE")
        if value != want and (value is None or key in AGE_RATING):
            attrs[key] = want
    if not attrs:
        return "그대로"
    # 항목마다 예/아니요인지 단계(없음·드물게·자주)인지 문서와 다를 수 있어, 거절된 항목은 형식을 바꿔 다시 보낸다
    for _ in range(12):
        try:
            call("PATCH", f"/v1/ageRatingDeclarations/{decl['id']}", body={"data": {
                "type": "ageRatingDeclarations", "id": decl["id"], "attributes": attrs,
            }})
            return f"{len(attrs)}개 항목 채움 (광고 예, 만화풍 폭력·무기 드물게)"
        except ApiError as e:
            bad = [k for k in set(re.findall(r"/data/attributes/(\w+)", str(e))) if k in attrs and k not in AGE_RATING]
            if not bad:
                raise
            for key in bad:
                attrs[key] = "NONE" if attrs[key] is False else False
    raise ApiError("연령 등급 항목 형식을 맞추지 못했습니다")


def ensure_free_price(app_id):
    try:
        prices = call("GET", f"/v1/appPriceSchedules/{app_id}/manualPrices", {"limit": 5}).get("data", [])
    except ApiError:
        prices = []
    if prices:
        return "가격이 이미 정해져 있어 그대로 둠"
    points = call("GET", f"/v1/apps/{app_id}/appPricePoints", {"filter[territory]": "KOR", "limit": 200})["data"]
    free = next((p for p in points if float(p["attributes"].get("customerPrice") or 1) == 0), None)
    if not free:
        raise ApiError("무료 가격 지점을 찾지 못했습니다")
    call("POST", "/v1/appPriceSchedules", body={
        "data": {
            "type": "appPriceSchedules",
            "relationships": {
                "app": {"data": {"type": "apps", "id": app_id}},
                "baseTerritory": {"data": {"type": "territories", "id": "KOR"}},
                "manualPrices": {"data": [{"type": "appPrices", "id": "${price}"}]},
            },
        },
        "included": [{
            "type": "appPrices", "id": "${price}",
            "attributes": {"startDate": None},
            "relationships": {"appPricePoint": {"data": {"type": "appPricePoints", "id": free["id"]}}},
        }],
    })
    return "무료로 설정 (기준 국가: 한국)"


def ensure_availability(app_id):
    try:
        avail = call("GET", f"/v2/appAvailabilities/{app_id}/territoryAvailabilities", {"limit": 200}).get("data", [])
    except ApiError:
        avail = []
    if any(t["attributes"].get("available") for t in avail):
        return "판매 국가가 이미 정해져 있어 그대로 둠"
    territories = get_all("/v1/territories", {"limit": 200})
    included = [{
        "type": "territoryAvailabilities", "id": "${" + t["id"] + "}",
        "attributes": {"available": True},
        "relationships": {"territory": {"data": {"type": "territories", "id": t["id"]}}},
    } for t in territories]
    call("POST", "/v2/appAvailabilities", body={
        "data": {
            "type": "appAvailabilities",
            "attributes": {"availableInNewTerritories": True},
            "relationships": {
                "app": {"data": {"type": "apps", "id": app_id}},
                "territoryAvailabilities": {"data": [{"type": i["type"], "id": i["id"]} for i in included]},
            },
        },
        "included": included,
    })
    return f"전체 {len(territories)}개 국가"


# MARK: - 앱 버전

def ensure_version(app_id, version_string):
    versions = versions_of(app_id)
    version = next((v for v in versions if v["attributes"]["versionString"] == version_string), None)
    if version:
        return version["id"], f"있음 ({version_state(version)})"
    editable = [v for v in versions if version_state(v) in EDITABLE_VERSION_STATES]
    if editable:
        # 앱을 만들 때 생긴 버전의 번호를 빌드와 같게 맞춘다
        other = editable[0]
        call("PATCH", f"/v1/appStoreVersions/{other['id']}", body={"data": {
            "type": "appStoreVersions", "id": other["id"], "attributes": {"versionString": version_string},
        }})
        return other["id"], f"{other['attributes']['versionString']} → {version_string}로 번호 바꿈"
    res = call("POST", "/v1/appStoreVersions", body={"data": {
        "type": "appStoreVersions",
        "attributes": {"platform": "IOS", "versionString": version_string, "releaseType": "AFTER_APPROVAL"},
        "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
    }})
    return res["data"]["id"], "새로 만듦 (심사 통과 후 자동 출시)"


def ensure_copyright(version_id, copyright_text):
    version = call("GET", f"/v1/appStoreVersions/{version_id}")["data"]
    if version["attributes"].get("copyright") == copyright_text:
        return "그대로"
    call("PATCH", f"/v1/appStoreVersions/{version_id}", body={"data": {
        "type": "appStoreVersions", "id": version_id, "attributes": {"copyright": copyright_text},
    }})
    return "설정"


def ensure_version_texts(version_id, want):
    done = []
    for loc in get_all(f"/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations"):
        la = loc["attributes"]
        if not la["locale"].startswith("ko"):
            done.append(f"{la['locale']} 건너뜀")
            continue
        attrs = {k: v for k, v in want.items() if (la.get(k) or "").strip() != v}
        if attrs:
            call("PATCH", f"/v1/appStoreVersionLocalizations/{loc['id']}", body={"data": {
                "type": "appStoreVersionLocalizations", "id": loc["id"], "attributes": attrs,
            }})
        done.append(f"{la['locale']}: " + ("·".join(attrs) or "그대로"))
    return ", ".join(done) or "한국어 현지화 없음"


def ensure_build(app_id, version_id, version_string):
    builds = [b for b in builds_for(app_id, version_string)
              if b["attributes"]["processingState"] == "VALID" and not b["attributes"].get("expired")]
    if not builds:
        raise ApiError(f"{version_string}의 처리 완료된 빌드가 없습니다 (TestFlight 처리 중일 수 있음)")
    newest = max(builds, key=lambda b: int(b["attributes"]["version"]) if b["attributes"]["version"].isdigit() else 0)
    current = related(get_or_none(f"/v1/appStoreVersions/{version_id}/build"))
    if current and current["id"] == newest["id"]:
        return f"빌드 {newest['attributes']['version']} 이미 연결됨"
    call("PATCH", f"/v1/appStoreVersions/{version_id}/relationships/build",
         body={"data": {"type": "builds", "id": newest["id"]}})
    return f"빌드 {newest['attributes']['version']} 연결"


def ensure_review_detail(app_id, version_id, notes):
    detail = related(get_or_none(f"/v1/appStoreVersions/{version_id}/appStoreReviewDetail"))
    if detail:
        da = detail["attributes"]
        attrs = {}
        if (da.get("notes") or "").strip() != notes:
            attrs["notes"] = notes
        if da.get("demoAccountRequired") is not False:
            attrs["demoAccountRequired"] = False
        if attrs:
            call("PATCH", f"/v1/appStoreReviewDetails/{detail['id']}", body={"data": {
                "type": "appStoreReviewDetails", "id": detail["id"], "attributes": attrs,
            }})
            return "메모 갱신"
        return "그대로"

    # 이 앱의 첫 버전이면 같은 계정의 다른 앱에 넣어 둔 심사 연락처를 그대로 가져온다 (값은 찍지 않는다)
    contact = None
    for other in get_all("/v1/apps", {"limit": 200}):
        for v in versions_of(other["id"]):
            if v["id"] == version_id:
                continue
            prev = related(get_or_none(f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail"))
            if prev and all(prev["attributes"].get(k) for k in
                            ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")):
                contact = {k: prev["attributes"].get(k) for k in
                           ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")}
                break
        if contact:
            break
    if not contact:
        raise ApiError("다른 앱에도 심사 연락처가 없어 새로 만들 수 없습니다. App Store Connect에서 직접 넣어 주세요")
    call("POST", "/v1/appStoreReviewDetails", body={"data": {
        "type": "appStoreReviewDetails",
        "attributes": {**contact, "demoAccountRequired": False, "notes": notes},
        "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": version_id}}},
    }})
    return "만듦 (연락처는 계정의 다른 앱에서 복사)"


def submit_version(app_id, version_string):
    """버전을 심사에 제출한다. 붙은 빌드가 가장 최신의 처리 완료 빌드일 때만."""
    version = next((v for v in versions_of(app_id) if v["attributes"]["versionString"] == version_string), None)
    if not version:
        raise ApiError(f"{version_string} 버전이 없습니다")
    state = version_state(version)
    if state != "PREPARE_FOR_SUBMISSION":
        return f"제출할 상태가 아님 ({state})"
    current = related(get_or_none(f"/v1/appStoreVersions/{version['id']}/build"))
    if not current:
        raise ApiError("연결된 빌드가 없습니다")
    builds = [b for b in builds_for(app_id, version_string)
              if b["attributes"]["processingState"] == "VALID" and not b["attributes"].get("expired")]
    newest = max(builds, key=lambda b: int(b["attributes"]["version"]) if b["attributes"]["version"].isdigit() else 0)
    if current["id"] != newest["id"]:
        raise ApiError(f"연결된 빌드가 최신({newest['attributes']['version']})이 아닙니다. apply를 먼저 돌리세요")

    # 열려 있는 제출 묶음이 있으면 다시 쓰고, 없으면 만든다
    open_subs = call("GET", "/v1/reviewSubmissions", {
        "filter[app]": app_id, "filter[platform]": "IOS", "filter[state]": "READY_FOR_REVIEW",
    }).get("data", [])
    if open_subs:
        sub_id = open_subs[0]["id"]
    else:
        sub_id = call("POST", "/v1/reviewSubmissions", body={"data": {
            "type": "reviewSubmissions",
            "attributes": {"platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
        }})["data"]["id"]
    items = call("GET", f"/v1/reviewSubmissions/{sub_id}/items", {"include": "appStoreVersion"}).get("data", [])
    has_version = any(((i.get("relationships") or {}).get("appStoreVersion") or {}).get("data", {}) and
                      i["relationships"]["appStoreVersion"]["data"]["id"] == version["id"] for i in items)
    if not has_version:
        call("POST", "/v1/reviewSubmissionItems", body={"data": {
            "type": "reviewSubmissionItems",
            "relationships": {
                "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub_id}},
                "appStoreVersion": {"data": {"type": "appStoreVersions", "id": version["id"]}},
            },
        }})
    res = call("PATCH", f"/v1/reviewSubmissions/{sub_id}", body={"data": {
        "type": "reviewSubmissions", "id": sub_id, "attributes": {"submitted": True},
    }})
    return f"{version_string} (빌드 {newest['attributes']['version']}) 제출함 → {res['data']['attributes'].get('state')}"


# MARK: - 스크린샷

def upload_asset(create_path, create_type, relationship, parent_type, parent_id, file_path):
    data = open(file_path, "rb").read()
    res = call("POST", create_path, body={"data": {
        "type": create_type,
        "attributes": {"fileName": os.path.basename(file_path), "fileSize": len(data)},
        "relationships": {relationship: {"data": {"type": parent_type, "id": parent_id}}},
    }})
    created = res["data"]
    for op in created["attributes"].get("uploadOperations") or []:
        chunk = data[op["offset"]:op["offset"] + op["length"]]
        req = urllib.request.Request(op["url"], data=chunk, method=op["method"])
        for header in op.get("requestHeaders") or []:
            req.add_header(header["name"], header["value"])
        try:
            urllib.request.urlopen(req, timeout=120).read()
        except urllib.error.HTTPError as e:
            raise ApiError(f"{os.path.basename(file_path)} 업로드 실패 ({e.code})") from None
    call("PATCH", f"{create_path}/{created['id']}", body={"data": {
        "type": create_type, "id": created["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()},
    }})


def replace_screenshots(app_id, version_string, shots_dir):
    """한국어 스크린샷을 shots_dir/ko 의 png(이름순)로 모두 바꾼다."""
    version = next((v for v in versions_of(app_id) if v["attributes"]["versionString"] == version_string), None)
    if not version:
        raise ApiError(f"{version_string} 버전이 없습니다")
    state = version_state(version)
    if state not in EDITABLE_VERSION_STATES:
        raise ApiError(f"지금은 스크린샷을 바꿀 수 없는 상태입니다 ({state})")
    done = []
    for loc in get_all(f"/v1/appStoreVersions/{version['id']}/appStoreVersionLocalizations"):
        locale = loc["attributes"]["locale"]
        lang = "ko" if locale.startswith("ko") else "en" if locale.startswith("en") else None
        folder = os.path.join(shots_dir, lang) if lang else None
        if not folder or not os.path.isdir(folder):
            done.append(f"{locale} 건너뜀")
            continue
        files = sorted(f for f in os.listdir(folder) if f.endswith(".png"))
        if not files:
            done.append(f"{locale} 파일 없음")
            continue
        sets = get_all(f"/v1/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets")
        display_type = sets[0]["attributes"]["screenshotDisplayType"] if sets else "APP_IPHONE_67"
        target = next((x for x in sets if x["attributes"]["screenshotDisplayType"] == display_type), None)
        if not target:
            target = call("POST", "/v1/appScreenshotSets", body={"data": {
                "type": "appScreenshotSets",
                "attributes": {"screenshotDisplayType": display_type},
                "relationships": {"appStoreVersionLocalization": {
                    "data": {"type": "appStoreVersionLocalizations", "id": loc["id"]}}},
            }})["data"]
        old = get_all(f"/v1/appScreenshotSets/{target['id']}/appScreenshots")
        for shot in old:
            call("DELETE", f"/v1/appScreenshots/{shot['id']}")
        for name in files:
            upload_asset("/v1/appScreenshots", "appScreenshots", "appScreenshotSet", "appScreenshotSets",
                         target["id"], os.path.join(folder, name))
        done.append(f"{locale}: {len(old)}장 → {len(files)}장 ({display_type})")
    return ", ".join(done)


# MARK: - 실행

def apply(app, version_string):
    app_id = app["id"]
    texts = store_texts()

    version = step(f"버전 {version_string}", ensure_version, app_id, version_string)
    step("부제·개인정보 처리방침 URL", ensure_app_info, app_id, texts)
    step("카테고리", ensure_categories, app_id)
    step("콘텐츠 권한", ensure_content_rights, app)
    step("연령 등급", ensure_age_rating, app_id)
    step("가격", ensure_free_price, app_id)
    step("판매 국가", ensure_availability, app_id)
    if version:
        version_id = version[0]
        step("설명·키워드·프로모션 문구·URL", ensure_version_texts, version_id, texts["version"])
        step("저작권", ensure_copyright, version_id, texts["copyright"])
        step("빌드 연결", ensure_build, app_id, version_id, version_string)
        step("앱 심사 메모", ensure_review_detail, app_id, version_id, texts["reviewNotes"])

    lines = [f"## App Store Connect: {app['attributes'].get('name')} {version_string}", "",
             "| | 단계 | 결과 |", "|---|---|---|"]
    for mark, name, detail in RESULTS:
        flat = str(detail).replace("|", "/").replace("\n", " ")
        lines.append(f"| {mark} | {name} | {flat} |")
    lines += ["", "사람이 해야 하는 일: 앱 개인정보 보호 입력 (docs/APP_STORE.md 참고)."]
    summary(lines)
    return all(mark == "✅" for mark, _, _ in RESULTS)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle-id", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--mode", choices=["inspect", "apply", "submit", "screenshots"], default="inspect")
    parser.add_argument("--shots-dir", default="screenshots")
    args = parser.parse_args()

    app = find_app(args.bundle_id)
    if args.mode == "screenshots":
        ok = step("스크린샷 바꾸기", replace_screenshots, app["id"], args.version, args.shots_dir) is not None
        if not ok:
            sys.exit(1)
        return
    if args.mode == "submit":
        ok = step("앱 버전 심사 제출", submit_version, app["id"], args.version) is not None
        print("\n== 제출 후 상태")
        inspect(app, args.version)
        if not ok:
            sys.exit(1)
        return
    if args.mode == "inspect":
        inspect(app, args.version)
        return
    ok = apply(app, args.version)
    print("\n== 적용 후 상태")
    inspect(app, args.version)
    if not ok:
        sys.exit(1)


if __name__ == "__main__":
    main()
