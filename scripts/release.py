#!/usr/bin/env python3
"""App Store 심사 제출을 준비하고(선택하면) 제출한다. 여러 번 실행해도 된다.

하는 일: 카테고리, 연령 등급, 콘텐츠 권리, 이름·부제·개인정보 처리방침, 설명·키워드·지원 URL,
스크린샷, 무료 가격과 판매 지역, 빌드 연결, 심사 연락처(같은 계정의 다른 앱에서 복사),
인앱결제 심사용 스크린샷, 그리고 --submit이면 심사 제출.

공개 저장소의 로그에 남지 않도록 연락처는 출력하지 않는다.

환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""
import argparse
import hashlib
import json
import pathlib
import struct
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import asc

REPO = "https://github.com/sangmin082/count_cube"
PRIVACY_URL = REPO + "/blob/main/docs/privacy.md"
SUPPORT_URL = REPO + "/blob/main/docs/support.md"
# AdMob이 app-ads.txt를 찾는 개발자 웹사이트. 이 도메인의 루트에 app-ads.txt가 있다
SITE_URL = "https://sangmin082.github.io"

INFO = {
    "ko": {"names": ["큐브 세기"], "subtitle": "쌓인 큐브를 누구보다 빨리 세기"},
    "en-US": {"names": ["Cube Count", "Cube Count: Stack Puzzle", "Cube Count - Hidden Cubes"],
              "subtitle": "Count the stacked cubes fast"},
}

VERSION = {
    "ko": {
        "description": """쌓여 있는 큐브는 모두 몇 개일까요?

큐브 세기는 큐브 더미를 보고 개수를 맞히는 두뇌 게임입니다. 보이는 큐브만 세면 틀립니다. 뒤에 가려진 큐브와 아래에 깔린 큐브까지 머릿속으로 그려 가며 세어야 합니다.

■ 큐브 나라 탐험
· 초원 마을부터 큐브 성까지, 10개 지역 200개 스테이지를 지도를 따라 올라갑니다
· 누구나 풀 수 있는 아주 작은 더미로 시작해 아주 천천히 어려워집니다
· 빠르고 정확하게 풀면 스테이지마다 별을 최대 3개 받습니다

■ 혼자 하기
· 쉬움(3×3), 보통(4×4), 어려움(5×5) 세 가지 난이도
· 문제가 나오는 순간부터 시간을 재고, 난이도마다 최고 기록을 남깁니다
· 틀려도 바로 다시 낼 수 있습니다
· 막히면 힌트로 뒤쪽 칸의 높이를 볼 수 있습니다

■ 함께 하기
· 방을 만들어 방코드를 알려 주면 친구와 같은 문제로 겨룹니다
· 먼저 맞힌 사람이 이깁니다. 한 판 더로 계속 이어 갈 수 있습니다

■ 튜토리얼
· 가려진 큐브를 세는 요령을 직접 풀어 보며 익힙니다

혼자 하기와 함께 하기 문제는 매번 새로 만들어지므로 같은 문제가 다시 나오지 않습니다.

앱에는 광고가 나오며, "광고 제거"를 한 번 구매하면 배너와 전면 광고가 사라집니다.""",
        "keywords": "큐브,세기,블록,퍼즐,두뇌,공간지각,쌓기,개수,대결,방코드,집중력,암산,입체,도형,미니게임",
        "promotionalText": "가려진 큐브까지 세어 보세요. 혼자 기록에 도전하거나 방코드로 친구와 겨룰 수 있습니다.",
        "whatsNew": "큐브 나라 탐험을 추가했습니다. 지도를 따라 200개 스테이지를 올라가며 별을 모아 보세요. 처음엔 아주 쉽게 시작해 천천히 어려워집니다.",
    },
    "en-US": {
        "description": """How many cubes are in the pile?

Cube Count is a brain game where you look at a stack of cubes and enter how many there are. Counting only what you can see gets it wrong: you have to picture the cubes hidden behind and underneath.

CUBE LAND QUEST
· Climb a map of 200 stages through 10 lands, from the Meadow to the Cube Castle
· It starts with tiny piles anyone can solve and gets harder very slowly
· Earn up to three stars per stage for speed and accuracy

SOLO
· Three levels: Easy (3×3), Normal (4×4) and Hard (5×5)
· The clock starts the moment the puzzle appears, and your best time is kept for each level
· A wrong answer costs nothing but time, so you can try again right away
· Stuck? A hint shows the heights of the back columns

PLAY TOGETHER
· Create a room, share the room code and race a friend on the same puzzle
· Whoever answers first wins, and you can keep going round after round

TUTORIAL
· Learn how to count hidden cubes by solving a pile yourself

Solo and Play Together puzzles are generated fresh, so you never see the same one twice.

The app shows ads. A one-time "Remove Ads" purchase turns off banner and full-screen ads.""",
        "keywords": "cube,count,block,puzzle,brain,spatial,stack,3d,math,logic,duel,multiplayer,focus,isometric",
        "promotionalText": "Count every cube, even the hidden ones. Beat your best time or race a friend with a room code.",
        "whatsNew": "New: Cube Land Quest. Climb a map of 200 stages and collect stars. It starts very easy and gets harder slowly.",
    },
}

REVIEW_NOTES = """No sign-in is needed. The app has no accounts and no user-generated content.

1. PURPOSE AND AUDIENCE
Cube Count is a casual brain game for a general audience. The player sees an isometric pile of cubes and enters how many cubes there are, including the ones hidden behind and underneath. It trains spatial reasoning and mental counting, and gives players a quick puzzle to play alone or against a friend.

2. HOW TO USE THE MAIN FEATURES
The app has four tabs at the bottom: Quest, Solo, Play Together and More.
- Cube Land Quest: the first tab ("탐험 / Quest") shows a map. Tap the stage with the explorer to play it. Clearing a stage gives 1 to 3 stars and unlocks the next one.
- Tutorial: open the "더보기 / More" tab and tap "튜토리얼 / Tutorial" (4 pages, with one practice pile).
- Solo: open the "혼자 하기 / Solo" tab, choose Easy, Normal or Hard and tap Start. Count the cubes, type the number on the keypad and tap Enter. A wrong answer can be retried right away. The Hint button shows the heights of the back columns after a rewarded ad.
- Play Together: needs two devices. On one, open the "함께 하기 / Play Together" tab, tap Play and create a room. On the other, enter the room code. Both get the same puzzle and the first correct answer wins. The first connection may take up to a minute while the relay server wakes up.
- No login credentials or sample files are required.

3. EXTERNAL SERVICES
- Google AdMob (Google Mobile Ads SDK): banner, interstitial and rewarded ads.
- Apple StoreKit: the in-app purchase.
- Our own WebSocket relay server (hosted on Render) that passes the room code and game events between the two players in Play Together. It stores no personal data.
- No analytics, authentication or AI services.

4. REGIONS
The app works the same in every region. It is localized in Korean and English.

5. REGULATED CONTENT
None. The app is not in a regulated industry and contains no third-party protected material. All puzzles are generated on the device and all artwork is our own.

6. IN-APP PURCHASE
One non-consumable: "광고 제거 / Remove Ads" (com.countcube.game.removeads). It permanently turns off all ads; hints then work without an ad. "Remove Ads" and "구매 복원 / Restore Purchase" are in the "더보기 / More" tab (the last tab at the bottom).

The app does not use App Tracking Transparency.
"""

BOOL_RATINGS = {
    "gambling": False, "lootBox": False, "unrestrictedWebAccess": False, "userGeneratedContent": False,
    "messagingAndChat": False, "parentalControls": False, "ageAssurance": False,
    "healthOrWellnessTopics": False, "advertising": True, "socialNetworking": False,
}
ENUM_RATINGS = [
    "alcoholTobaccoOrDrugUseOrReferences", "contests", "gamblingSimulated", "gunsOrOtherWeapons",
    "horrorOrFearThemes", "matureOrSuggestiveThemes", "medicalOrTreatmentInformation",
    "profanityOrCrudeHumor", "sexualContentGraphicAndNudity", "sexualContentOrNudity",
    "violenceCartoonOrFantasy", "violenceRealistic", "violenceRealisticProlongedGraphicOrSadistic",
]

EDITABLE = {"PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}


def api(method, path, params=None, body=None):
    """(상태 코드, 본문)을 돌려준다. 실패해도 끝내지 않는다."""
    url = path if path.startswith("http") else asc.API + path
    if params:
        url += "?" + urllib.parse.urlencode(params)
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", "Bearer " + asc.token())
    req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req) as res:
            text = res.read()
            return res.status, (json.loads(text) if text else {})
    except urllib.error.HTTPError as e:
        text = e.read().decode(errors="replace")
        try:
            return e.code, json.loads(text)
        except ValueError:
            return e.code, {"errors": [{"detail": text[:500]}]}


def errors(res):
    """애플의 오류 메시지를 사람이 읽을 수 있게 모은다."""
    lines = []
    for e in res.get("errors", []):
        lines.append(f"{e.get('code', '')}: {e.get('detail') or e.get('title')}")
        for path, items in (e.get("meta", {}).get("associatedErrors") or {}).items():
            for item in items:
                lines.append(f"  - {path}: {item.get('code', '')}: {item.get('detail') or item.get('title')}")
    return "\n".join(lines) or json.dumps(res)[:500]


def must(method, path, params=None, body=None, private=False):
    status, res = api(method, path, params, body)
    if status >= 400:
        detail = "(연락처가 들어 있어 내용은 숨깁니다)" if private else errors(res)
        sys.exit(f"::error::{method} {path} 실패 ({status})\n{detail}")
    return res


def soft(what, method, path, params=None, body=None):
    """실패하면 경고만 남기고 계속한다."""
    status, res = api(method, path, params, body)
    if status >= 400:
        print(f"::warning::{what} 실패 ({status}): {errors(res)}")
        return None
    return res


def rel(kind, ident):
    return {"data": {"type": kind, "id": ident}}


def png_size(path):
    with open(path, "rb") as f:
        head = f.read(24)
    return struct.unpack(">II", head[16:24])


def upload(kind, path, relationship):
    """애플의 자산 업로드 절차: 예약 → 조각 올리기 → 확정."""
    data = pathlib.Path(path).read_bytes()
    made = must("POST", f"/v1/{kind}", body={"data": {
        "type": kind,
        "attributes": {"fileName": pathlib.Path(path).name, "fileSize": len(data)},
        "relationships": relationship,
    }})["data"]
    for op in made["attributes"]["uploadOperations"]:
        req = urllib.request.Request(op["url"], data=data[op["offset"]:op["offset"] + op["length"]], method=op["method"])
        for h in op.get("requestHeaders", []):
            req.add_header(h["name"], h["value"])
        urllib.request.urlopen(req).read()
    must("PATCH", f"/v1/{kind}/{made['id']}", body={"data": {
        "type": kind, "id": made["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()},
    }})


# ---------------------------------------------------------------- 단계

def app_info(app_id):
    infos = must("GET", f"/v1/apps/{app_id}/appInfos")["data"]
    info = next((i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState"))
                 not in ("READY_FOR_DISTRIBUTION", "READY_FOR_SALE")), infos[0])
    info_id = info["id"]

    soft("카테고리", "PATCH", f"/v1/appInfos/{info_id}", body={"data": {
        "type": "appInfos", "id": info_id,
        "relationships": {
            "primaryCategory": rel("appCategories", "GAMES"),
            "primarySubcategoryOne": rel("appCategories", "GAMES_PUZZLE"),
            "primarySubcategoryTwo": rel("appCategories", "GAMES_CASUAL"),
        },
    }}) and print("카테고리: 게임 > 퍼즐, 캐주얼")

    # 연령 등급: 해당 없음으로 채우고 광고만 있다고 답한다
    status, res = api("GET", f"/v1/appInfos/{info_id}/ageRatingDeclaration")
    if status < 400 and res.get("data"):
        decl = res["data"]
        skip = ("kidsAgeBand", "developerAgeRatingInfoUrl", "gracRatingClassificationNumber")
        attrs = {}
        for k in decl["attributes"]:
            if "Override" in k or k in skip:
                continue
            attrs[k] = "NONE" if k in ENUM_RATINGS else BOOL_RATINGS.get(k, False)
        for _ in range(12):
            status, res = api("PATCH", f"/v1/ageRatingDeclarations/{decl['id']}", body={"data": {
                "type": "ageRatingDeclarations", "id": decl["id"], "attributes": attrs}})
            if status < 400:
                print("연령 등급 설문을 채웠습니다")
                break
            # 형식이 다른 항목은 바꿔 보고(예/아니오 ↔ 없음), 그래도 안 받으면 뺀다
            bad = {(e.get("source") or {}).get("pointer", "").rsplit("/", 1)[-1] for e in res.get("errors", [])}
            bad = [k for k in bad if k in attrs]
            if not bad:
                print(f"::warning::연령 등급 실패: {errors(res)}")
                break
            for k in bad:
                if attrs[k] is False:
                    attrs[k] = "NONE"
                else:
                    attrs.pop(k)
        missing = [k for k, v in must("GET", f"/v1/appInfos/{info_id}/ageRatingDeclaration")["data"]["attributes"].items()
                   if v is None and "Override" not in k and k not in skip]
        if missing:
            print("::warning::연령 등급에서 비어 있는 항목:", ", ".join(missing))

    locs = {l["attributes"]["locale"]: l for l in
            must("GET", f"/v1/appInfos/{info_id}/appInfoLocalizations", {"limit": 50})["data"]}
    for locale, want in INFO.items():
        if locale in locs:
            soft(f"앱 정보({locale})", "PATCH", f"/v1/appInfoLocalizations/{locs[locale]['id']}", body={"data": {
                "type": "appInfoLocalizations", "id": locs[locale]["id"],
                "attributes": {"subtitle": want["subtitle"], "privacyPolicyUrl": PRIVACY_URL}}})
            print("앱 정보를 채웠습니다:", locale, locs[locale]["attributes"].get("name"))
            continue
        for name in want["names"]:
            status, res = api("POST", "/v1/appInfoLocalizations", body={"data": {
                "type": "appInfoLocalizations",
                "attributes": {"locale": locale, "name": name, "subtitle": want["subtitle"],
                               "privacyPolicyUrl": PRIVACY_URL},
                "relationships": {"appInfo": rel("appInfos", info_id)}}})
            if status < 400:
                print("앱 정보를 만들었습니다:", locale, name)
                break
            print(f"이름 '{name}' 실패: {errors(res)}")
        else:
            print(f"::warning::{locale} 앱 정보를 만들지 못했습니다")
    for locale in set(locs) - set(INFO):
        soft(f"앱 정보({locale})", "PATCH", f"/v1/appInfoLocalizations/{locs[locale]['id']}", body={"data": {
            "type": "appInfoLocalizations", "id": locs[locale]["id"],
            "attributes": {"privacyPolicyUrl": PRIVACY_URL}}})

    soft("콘텐츠 권리", "PATCH", f"/v1/apps/{app_id}", body={"data": {
        "type": "apps", "id": app_id,
        "attributes": {"contentRightsDeclaration": "DOES_NOT_USE_THIRD_PARTY_CONTENT"}}})


def find_version(app_id, version_string):
    versions = must("GET", f"/v1/apps/{app_id}/appStoreVersions", {"filter[platform]": "IOS", "limit": 20})["data"]
    for v in versions:
        state = v["attributes"].get("appVersionState") or v["attributes"].get("appStoreState")
        print("버전", v["attributes"]["versionString"], state)
        if state in EDITABLE:
            if v["attributes"]["versionString"] != version_string:
                must("PATCH", f"/v1/appStoreVersions/{v['id']}", body={"data": {
                    "type": "appStoreVersions", "id": v["id"], "attributes": {"versionString": version_string}}})
            return v["id"], True
    waiting = next((v for v in versions if (v["attributes"].get("appVersionState") or v["attributes"].get("appStoreState"))
                    in ("WAITING_FOR_REVIEW", "IN_REVIEW", "READY_FOR_REVIEW")), None)
    if waiting:
        return waiting["id"], False
    live = next((v for v in versions if v["attributes"]["versionString"] == version_string), None)
    if live:
        # 같은 버전이 이미 출시되어 있다. 출시된 버전에서 바꿀 수 있는 것만 시도한다
        for loc in must("GET", f"/v1/appStoreVersions/{live['id']}/appStoreVersionLocalizations", {"limit": 50})["data"]:
            res = soft(f"마케팅 URL({loc['attributes']['locale']})", "PATCH",
                       f"/v1/appStoreVersionLocalizations/{loc['id']}", body={"data": {
                           "type": "appStoreVersionLocalizations", "id": loc["id"],
                           "attributes": {"marketingUrl": SITE_URL}}})
            if res is not None:
                print("마케팅 URL을 바꿨습니다:", loc["attributes"]["locale"])
        return live["id"], False
    made = must("POST", "/v1/appStoreVersions", body={"data": {
        "type": "appStoreVersions",
        "attributes": {"platform": "IOS", "versionString": version_string},
        "relationships": {"app": rel("apps", app_id)}}})
    return made["data"]["id"], True


def version_texts(version_id):
    locs = {l["attributes"]["locale"]: l["id"] for l in
            must("GET", f"/v1/appStoreVersions/{version_id}/appStoreVersionLocalizations", {"limit": 50})["data"]}
    for locale, texts in VERSION.items():
        attrs = dict(texts, supportUrl=SUPPORT_URL, marketingUrl=SITE_URL)
        if locale in locs:
            status, res = api("PATCH", f"/v1/appStoreVersionLocalizations/{locs[locale]}", body={"data": {
                "type": "appStoreVersionLocalizations", "id": locs[locale], "attributes": attrs}})
            if status >= 400 and "whatsNew" in json.dumps(res):
                # 첫 버전에는 '새로운 기능'을 넣을 수 없다
                attrs.pop("whatsNew")
                must("PATCH", f"/v1/appStoreVersionLocalizations/{locs[locale]}", body={"data": {
                    "type": "appStoreVersionLocalizations", "id": locs[locale], "attributes": attrs}})
            elif status >= 400:
                sys.exit(f"::error::설명·키워드({locale}) 실패 ({status})\n{errors(res)}")
        else:
            locs[locale] = must("POST", "/v1/appStoreVersionLocalizations", body={"data": {
                "type": "appStoreVersionLocalizations",
                "attributes": dict(attrs, locale=locale),
                "relationships": {"appStoreVersion": rel("appStoreVersions", version_id)}}})["data"]["id"]
        print("설명·키워드를 넣었습니다:", locale)
    return locs


def screenshots(locs, shots_dir):
    for locale, loc_id in locs.items():
        folder = pathlib.Path(shots_dir) / ("ko" if locale == "ko" else "en")
        files = sorted(folder.glob("store-*.png"))
        if not files:
            print(f"::warning::{locale} 스크린샷이 없습니다 ({folder})")
            continue
        size = png_size(files[0])
        kind = "APP_IPHONE_67" if size[0] >= 1260 else "APP_IPHONE_61"
        sets = must("GET", f"/v1/appStoreVersionLocalizations/{loc_id}/appScreenshotSets", {"limit": 50})["data"]
        for s in sets:  # 다시 실행해도 겹치지 않게 지우고 새로 올린다
            must("DELETE", f"/v1/appScreenshotSets/{s['id']}")
        set_id = must("POST", "/v1/appScreenshotSets", body={"data": {
            "type": "appScreenshotSets",
            "attributes": {"screenshotDisplayType": kind},
            "relationships": {"appStoreVersionLocalization": rel("appStoreVersionLocalizations", loc_id)}}})["data"]["id"]
        for f in files:
            upload("appScreenshots", f, {"appScreenshotSet": rel("appScreenshotSets", set_id)})
        print(f"스크린샷 {len(files)}장을 올렸습니다: {locale} {kind} {size[0]}x{size[1]}")


def pricing(app_id):
    status, res = api("GET", f"/v1/apps/{app_id}/appPriceSchedule/manualPrices", {"limit": 1})
    if status < 400 and res.get("data"):
        print("가격이 이미 정해져 있습니다")
    else:
        points = must("GET", f"/v1/apps/{app_id}/appPricePoints", {"filter[territory]": "KOR", "limit": 200})["data"]
        free = next(p for p in points if float(p["attributes"]["customerPrice"]) == 0)
        must("POST", "/v1/appPriceSchedules", body={
            "data": {"type": "appPriceSchedules", "relationships": {
                "app": rel("apps", app_id),
                "baseTerritory": rel("territories", "KOR"),
                "manualPrices": {"data": [{"type": "appPrices", "id": "${price}"}]}}},
            "included": [{"type": "appPrices", "id": "${price}", "attributes": {"startDate": None},
                          "relationships": {"appPricePoint": rel("appPricePoints", free["id"])}}]})
        print("가격: 무료")

    status, res = api("GET", f"/v1/apps/{app_id}/appAvailabilityV2")
    if status < 400 and res.get("data"):
        print("판매 지역이 이미 정해져 있습니다")
        return
    territories, cursor = [], None
    while True:
        page = must("GET", "/v1/territories", dict({"limit": 200}, **({"cursor": cursor} if cursor else {})))
        territories += [t["id"] for t in page["data"]]
        cursor = page.get("meta", {}).get("paging", {}).get("nextCursor")
        if not cursor or not page["data"]:
            break
    # 중국 본토는 게임에 판호가 필요해 뺀다
    included = [{"type": "territoryAvailabilities", "id": "${%s}" % t,
                 "attributes": {"available": t != "CHN"},
                 "relationships": {"territory": rel("territories", t)}} for t in territories]
    soft("판매 지역", "POST", "/v2/appAvailabilities", body={
        "data": {"type": "appAvailabilities", "attributes": {"availableInNewTerritories": True},
                 "relationships": {"app": rel("apps", app_id), "territoryAvailabilities": {
                     "data": [{"type": "territoryAvailabilities", "id": i["id"]} for i in included]}}},
        "included": included}) and print(f"판매 지역 {len(territories) - 1}곳을 열었습니다 (중국 본토 제외)")


def attach_build(app_id, version_id, version_string):
    builds = must("GET", "/v1/builds", {"filter[app]": app_id, "filter[preReleaseVersion.version]": version_string,
                                        "sort": "-uploadedDate", "limit": 10})["data"]
    build = next((b for b in builds if b["attributes"]["processingState"] == "VALID"
                  and not b["attributes"].get("expired")), None)
    if not builds:
        recent = must("GET", "/v1/builds", {"filter[app]": app_id, "sort": "-uploadedDate", "limit": 5,
                                            "include": "preReleaseVersion"})
        versions = {i["id"]: i["attributes"]["version"] for i in recent.get("included", [])}
        for b in recent["data"]:
            pre = (b["relationships"]["preReleaseVersion"].get("data") or {}).get("id")
            print("최근 빌드", versions.get(pre), b["attributes"]["version"], b["attributes"]["processingState"],
                  b["attributes"].get("uploadedDate"))
    for b in builds:
        print("빌드", b["attributes"]["version"], b["attributes"]["processingState"], b["attributes"].get("uploadedDate"))
    if build is None:
        sys.exit("::error::심사에 낼 수 있는 빌드가 없습니다. TestFlight 워크플로를 먼저 실행하세요.")
    if build["attributes"].get("usesNonExemptEncryption") is None:
        soft("수출 규정", "PATCH", f"/v1/builds/{build['id']}", body={"data": {
            "type": "builds", "id": build["id"], "attributes": {"usesNonExemptEncryption": False}}})
    must("PATCH", f"/v1/appStoreVersions/{version_id}/relationships/build", body=rel("builds", build["id"]))
    print("빌드를 연결했습니다:", build["attributes"]["version"])


def review_detail(app_id, version_id):
    """심사 연락처와 저작권. 같은 계정의 다른 앱에 적어 둔 것을 그대로 쓴다(출력하지 않는다)."""
    status, res = api("GET", f"/v1/appStoreVersions/{version_id}/appStoreReviewDetail")
    mine = res.get("data") if status < 400 else None
    contact_keys = ["contactFirstName", "contactLastName", "contactPhone", "contactEmail"]
    version = must("GET", f"/v1/appStoreVersions/{version_id}")["data"]["attributes"]
    need_contact = not (mine and all(mine["attributes"].get(k) for k in contact_keys))
    need_copyright = not version.get("copyright")

    contact, copyright_text = None, None
    if need_contact or need_copyright:
        for other in must("GET", "/v1/apps", {"limit": 200})["data"]:
            if other["id"] == app_id:
                continue
            status, res = api("GET", f"/v1/apps/{other['id']}/appStoreVersions", {"limit": 5})
            for v in (res.get("data") or []) if status < 400 else []:
                copyright_text = copyright_text or v["attributes"].get("copyright")
                if contact is None:
                    status, detail = api("GET", f"/v1/appStoreVersions/{v['id']}/appStoreReviewDetail")
                    attrs = (detail.get("data") or {}).get("attributes", {}) if status < 400 else {}
                    if all(attrs.get(k) for k in contact_keys):
                        contact = {k: attrs[k] for k in contact_keys}
            if contact and copyright_text:
                break

    if need_copyright:
        if copyright_text:
            # 연도만 올해로 바꾼다
            year = time.strftime("%Y")
            words = [year if w.isdigit() and len(w) == 4 else w for w in copyright_text.split()]
            must("PATCH", f"/v1/appStoreVersions/{version_id}", private=True, body={"data": {
                "type": "appStoreVersions", "id": version_id, "attributes": {"copyright": " ".join(words)}}})
            print("저작권 표기를 다른 앱에서 가져왔습니다")
        else:
            print("::warning::저작권 표기를 채우지 못했습니다(다른 앱에 없음)")

    attrs = {"demoAccountRequired": False, "notes": REVIEW_NOTES}
    if need_contact:
        if contact is None:
            print("::warning::심사 연락처(이름·전화·이메일)를 가져올 다른 앱이 없습니다. App Store Connect에서 직접 넣어 주세요.")
        else:
            attrs.update(contact)
            print("심사 연락처를 다른 앱에서 가져왔습니다")
    if mine:
        must("PATCH", f"/v1/appStoreReviewDetails/{mine['id']}", private=True, body={"data": {
            "type": "appStoreReviewDetails", "id": mine["id"], "attributes": attrs}})
    else:
        must("POST", "/v1/appStoreReviewDetails", private=True, body={"data": {
            "type": "appStoreReviewDetails", "attributes": attrs,
            "relationships": {"appStoreVersion": rel("appStoreVersions", version_id)}}})
    print("심사 메모를 넣었습니다")


PRIVACY = {  # 수집 항목 → 용도 (AdMob). 신원에 연결되지 않고 추적에 쓰지 않는다
    "COARSE_LOCATION": ["THIRD_PARTY_ADVERTISING", "ANALYTICS"],
    "DEVICE_ID": ["THIRD_PARTY_ADVERTISING", "ANALYTICS"],
    "PRODUCT_INTERACTION": ["THIRD_PARTY_ADVERTISING", "ANALYTICS"],
    "ADVERTISING_DATA": ["THIRD_PARTY_ADVERTISING", "ANALYTICS"],
    "CRASH_DATA": ["ANALYTICS"],
    "PERFORMANCE_DATA": ["ANALYTICS"],
}


def privacy(app_id):
    """앱 개인정보 답변. 애플이 공개하지 않은 길이라 API 키로는 막혀 있을 수 있다."""
    status, res = api("GET", f"/v1/apps/{app_id}/dataUsages", {"limit": 500})
    if status >= 400:
        print(f"::warning::앱 개인정보 답변을 API로 읽을 수 없습니다 ({status}): {errors(res)}")
        return False
    if not res.get("data"):
        for category, purposes in PRIVACY.items():
            for purpose in purposes:
                status, made = api("POST", "/v1/appDataUsages", body={"data": {
                    "type": "appDataUsages",
                    "relationships": {
                        "app": rel("apps", app_id),
                        "category": rel("appDataUsageCategories", category),
                        "purpose": rel("appDataUsagePurposes", purpose),
                        "dataProtection": rel("appDataUsageDataProtections", "DATA_NOT_LINKED_TO_YOU"),
                    }}})
                if status >= 400:
                    print(f"::warning::앱 개인정보 답변을 API로 넣을 수 없습니다 ({status}): {errors(made)}")
                    return False
        print("앱 개인정보 답변을 넣었습니다")
    status, res = api("GET", f"/v1/apps/{app_id}/dataUsagePublishState")
    if status >= 400 or not res.get("data"):
        print(f"::warning::앱 개인정보 게시 상태를 읽을 수 없습니다 ({status}): {errors(res)}")
        return False
    state = res["data"]
    if state.get("attributes", {}).get("published"):
        print("앱 개인정보 답변이 이미 게시되어 있습니다")
        return True
    status, res = api("PATCH", f"/v1/appDataUsagesPublishState/{state['id']}", body={"data": {
        "type": state["type"], "id": state["id"], "attributes": {"published": True}}})
    if status >= 400:
        print(f"::warning::앱 개인정보 답변을 게시하지 못했습니다 ({status}): {errors(res)}")
        return False
    print("앱 개인정보 답변을 게시했습니다")
    return True


def purchase(app_id, product_id, shots_dir, submit):
    found = must("GET", f"/v1/apps/{app_id}/inAppPurchasesV2", {"filter[productId]": product_id})["data"]
    if not found:
        print("::warning::인앱결제 상품이 없습니다:", product_id)
        return True
    iap = found[0]["id"]
    state = found[0]["attributes"].get("state")
    print("인앱결제 상태:", state)
    status, res = api("GET", f"/v2/inAppPurchases/{iap}/appStoreReviewScreenshot")
    if not (status < 400 and res.get("data")):
        shot = next(iter(sorted((pathlib.Path(shots_dir) / "ko").glob("store-6-*.png"))), None)
        if shot is None:
            print("::warning::인앱결제 심사용 스크린샷으로 쓸 홈 화면이 없습니다")
        else:
            upload("inAppPurchaseAppStoreReviewScreenshots", shot, {"inAppPurchaseV2": rel("inAppPurchases", iap)})
            print("인앱결제 심사용 스크린샷을 올렸습니다")
    soft("인앱결제 심사 메모", "PATCH", f"/v2/inAppPurchases/{iap}", body={"data": {
        "type": "inAppPurchases", "id": iap,
        "attributes": {"reviewNote": "Non-consumable. Removes banner and interstitial ads. "
                                     "The button is in the More tab (the last tab at the bottom)."}}})
    time.sleep(5)
    state = must("GET", f"/v2/inAppPurchases/{iap}")["data"]["attributes"].get("state")
    print("인앱결제 상태:", state)
    if submit and state in ("READY_TO_SUBMIT", "DEVELOPER_ACTION_NEEDED"):
        res = soft("인앱결제 제출", "POST", "/v1/inAppPurchaseSubmissions", body={"data": {
            "type": "inAppPurchaseSubmissions",
            "relationships": {"inAppPurchaseV2": rel("inAppPurchases", iap)}}})
        if res is not None:
            print("인앱결제를 심사에 냈습니다")
            return True
        return False
    return state in ("WAITING_FOR_REVIEW", "IN_REVIEW", "APPROVED")


def open_submission(app_id, version_id):
    """심사 묶음을 만들고 버전을 넣는다(아직 내지는 않는다).

    웹에서 인앱결제만 담은 초안이 따로 있으면, 버전만 담은 묶음을 취소하고 버전을 그 초안으로 옮긴다.
    첫 인앱결제는 버전과 같은 묶음으로 내야 하는데, API로는 묶음에 인앱결제를 넣을 수 없기 때문이다.
    """
    found = must("GET", "/v1/reviewSubmissions", {"filter[app]": app_id, "filter[platform]": "IOS",
                                                  "filter[state]": "READY_FOR_REVIEW,UNRESOLVED_ISSUES"})["data"]
    with_version, others = [], []
    for sub in found:
        items = must("GET", f"/v1/reviewSubmissions/{sub['id']}/items",
                     {"limit": 50, "include": "appStoreVersion"})["data"]
        kinds = [k for i in items for k, v in (i.get("relationships") or {}).items() if (v.get("data") or None)]
        print("심사 묶음", sub["id"][:8], sub["attributes"].get("state"), "항목", len(items), kinds)
        (with_version if "appStoreVersion" in kinds else others).append((sub, items))
    if with_version and any(items for _, items in others):
        for sub, items in with_version:
            for item in items:
                must("DELETE", f"/v1/reviewSubmissionItems/{item['id']}")
            print("버전을 기존 묶음에서 뺐습니다:", sub["id"][:8])
        found = [sub for sub, items in others if items]
        time.sleep(5)
    elif with_version:
        found = [with_version[0][0]]
    if found:
        submission = found[0]["id"]
    else:
        submission = must("POST", "/v1/reviewSubmissions", body={"data": {
            "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
            "relationships": {"app": rel("apps", app_id)}}})["data"]["id"]
    items = must("GET", f"/v1/reviewSubmissions/{submission}/items",
                 {"limit": 50, "include": "appStoreVersion"})["data"]
    if not any((i.get("relationships") or {}).get("appStoreVersion", {}).get("data") for i in items):
        status, res = api("POST", "/v1/reviewSubmissionItems", body={"data": {
            "type": "reviewSubmissionItems",
            "relationships": {"reviewSubmission": rel("reviewSubmissions", submission),
                              "appStoreVersion": rel("appStoreVersions", version_id)}}})
        if status >= 400:
            sys.stdout.flush()
            sys.exit("::error::버전을 심사 묶음에 넣지 못했습니다. 애플이 알려 준 빠진 항목:%0A" + errors(res).replace("\n", "%0A"))
    print("버전을 심사 묶음에 넣었습니다")
    return submission


def add_purchase_item(app_id, submission, product_id):
    """인앱결제를 버전과 같은 심사 묶음에 넣어 본다."""
    found = must("GET", f"/v1/apps/{app_id}/inAppPurchasesV2", {"filter[productId]": product_id})["data"]
    if not found:
        return False
    iap = found[0]["id"]
    items = must("GET", f"/v1/reviewSubmissions/{submission}/items",
                 {"limit": 50, "include": "appStoreVersion"})["data"]
    others = [i for i in items if not (i.get("relationships") or {}).get("appStoreVersion", {}).get("data")]
    print("심사 묶음 항목:", len(items), "버전이 아닌 항목:", len(others))
    if others:
        # 웹에서 넣은 인앱결제가 이미 묶음에 있다
        return True
    for name, kind in (("inAppPurchaseV2", "inAppPurchases"), ("inAppPurchase", "inAppPurchases")):
        status, res = api("POST", "/v1/reviewSubmissionItems", body={"data": {
            "type": "reviewSubmissionItems",
            "relationships": {"reviewSubmission": rel("reviewSubmissions", submission), name: rel(kind, iap)}}})
        if status < 400:
            print("인앱결제를 심사 묶음에 넣었습니다")
            return True
        print(f"심사 묶음에 인앱결제 넣기({name}) 실패 ({status}): {errors(res)}")
    return False


def send_submission(submission):
    status, res = api("PATCH", f"/v1/reviewSubmissions/{submission}", body={"data": {
        "type": "reviewSubmissions", "id": submission, "attributes": {"submitted": True}}})
    if status >= 400:
        sys.stdout.flush()
        sys.exit("::error::심사 제출이 거절되었습니다. 애플이 알려 준 빠진 항목:%0A" + errors(res).replace("\n", "%0A"))
    print("심사에 제출했습니다:", res["data"]["attributes"].get("state"))
    asc.summary("## 심사에 제출했습니다\n\n상태: " + str(res["data"]["attributes"].get("state")))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle-id", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--screenshots", default="", help="ko/, en/ 아래에 store-*.png가 있는 폴더")
    parser.add_argument("--submit", action="store_true")
    args = parser.parse_args()

    app = asc.find_app(args.bundle_id)
    if app is None:
        sys.exit(f"::error::App Store Connect에 {args.bundle_id} 앱이 없습니다.")
    app_id = app["id"]

    version_id, editable = find_version(app_id, args.version)
    if not editable:
        print("심사 중이거나 출시된 버전입니다. 더 바꾸지 않습니다.")
        found = must("GET", f"/v1/apps/{app_id}/inAppPurchasesV2", {"limit": 50})["data"]
        for iap in found:
            print("인앱결제", iap["attributes"].get("productId"), iap["attributes"].get("state"))
            if args.submit and iap["attributes"].get("state") == "READY_TO_SUBMIT":
                res = soft("인앱결제 제출", "POST", "/v1/inAppPurchaseSubmissions", body={"data": {
                    "type": "inAppPurchaseSubmissions",
                    "relationships": {"inAppPurchaseV2": rel("inAppPurchases", iap["id"])}}})
                if res is not None:
                    print("인앱결제를 심사에 냈습니다")
        return
    app_info(app_id)
    locs = version_texts(version_id)
    if args.screenshots:
        screenshots(locs, args.screenshots)
    pricing(app_id)
    attach_build(app_id, version_id, args.version)
    review_detail(app_id, version_id)
    product = args.bundle_id + ".removeads"
    if args.submit:
        privacy(app_id)
        submission = open_submission(app_id, version_id)
        # 첫 인앱결제는 버전과 함께 내야 한다. 버전을 묶음에 넣은 뒤에 낸다
        bundled = add_purchase_item(app_id, submission, product)
        if not bundled and not purchase(app_id, product, args.screenshots or ".", True):
            sys.stdout.flush()
            sys.exit("::error::인앱결제를 함께 내지 못해 제출을 멈췄습니다. 버전 페이지의 '앱 내 구입 및 구독'에서 광고 제거를 고른 뒤 제출해 주세요.")
        send_submission(submission)
    else:
        purchase(app_id, product, args.screenshots or ".", False)
        print("준비만 했습니다. 제출하려면 submit을 켜고 다시 실행하세요.")


if __name__ == "__main__":
    main()
