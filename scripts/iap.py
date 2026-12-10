#!/usr/bin/env python3
"""App Store Connect에 '광고 제거' 인앱결제(비소모성)를 만든다. 이미 있으면 빠진 것만 채운다.

- 상품, 한국어·영어 이름과 설명, 가격(한국 기준), 판매 지역(전체)
- 심사용 스크린샷은 API로 올리지 않는다. 심사에 낼 때 App Store Connect에서 넣는다.

환경 변수: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH
"""
import argparse
import sys

import asc
from tester import call

NAME = "광고 제거"
LOCALIZATIONS = {
    "ko": ("광고 제거", "배너와 전면 광고를 모두 없앱니다."),
    "en-US": ("Remove Ads", "Removes all banner and full-screen ads."),
}


def pages(path, params):
    """목록을 끝까지 읽는다."""
    items, cursor = [], None
    while True:
        query = dict(params, limit=200)
        if cursor:
            query["cursor"] = cursor
        res = call("GET", path, query)
        items += res["data"]
        cursor = res.get("meta", {}).get("paging", {}).get("nextCursor")
        if not cursor or not res["data"]:
            return items


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--bundle-id", required=True)
    parser.add_argument("--product-id", required=True)
    parser.add_argument("--krw", type=int, required=True, help="한국 가격(원)")
    args = parser.parse_args()

    app = asc.find_app(args.bundle_id)
    if app is None:
        sys.exit(f"::error::App Store Connect에 {args.bundle_id} 앱이 없습니다.")
    app_id = app["id"]
    ref = lambda iap: {"data": {"type": "inAppPurchases", "id": iap}}

    # 1. 상품
    found = call("GET", f"/v1/apps/{app_id}/inAppPurchasesV2", {"filter[productId]": args.product_id})["data"]
    if found:
        iap = found[0]["id"]
        print("상품이 이미 있습니다:", found[0]["attributes"].get("state"))
    else:
        iap = call("POST", "/v2/inAppPurchases", body={"data": {
            "type": "inAppPurchases",
            "attributes": {"name": NAME, "productId": args.product_id, "inAppPurchaseType": "NON_CONSUMABLE"},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
        }})["data"]["id"]
        print("상품을 만들었습니다")

    # 2. 이름과 설명
    have = {l["attributes"]["locale"] for l in
            call("GET", f"/v2/inAppPurchases/{iap}/inAppPurchaseLocalizations", {"limit": 50})["data"]}
    for locale, (name, description) in LOCALIZATIONS.items():
        if locale in have:
            continue
        call("POST", "/v1/inAppPurchaseLocalizations", body={"data": {
            "type": "inAppPurchaseLocalizations",
            "attributes": {"locale": locale, "name": name, "description": description},
            "relationships": {"inAppPurchaseV2": ref(iap)},
        }})
        print("이름을 넣었습니다:", locale)

    # 3. 가격: 한국 기준 가격을 정하면 다른 나라는 애플이 맞춘다
    points = pages(f"/v2/inAppPurchases/{iap}/pricePoints", {"filter[territory]": "KOR"})
    point = next((p for p in points if float(p["attributes"]["customerPrice"]) == args.krw), None)
    if point is None:
        near = sorted(float(p["attributes"]["customerPrice"]) for p in points)
        sys.exit(f"::error::₩{args.krw} 가격이 없습니다. 가능한 가격(앞부분): {near[:25]}")
    call("POST", "/v1/inAppPurchasePriceSchedules", body={
        "data": {
            "type": "inAppPurchasePriceSchedules",
            "relationships": {
                "inAppPurchase": ref(iap),
                "baseTerritory": {"data": {"type": "territories", "id": "KOR"}},
                "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": "${price}"}]},
            },
        },
        "included": [{
            "type": "inAppPurchasePrices",
            "id": "${price}",
            "attributes": {"startDate": None},
            "relationships": {
                "inAppPurchaseV2": ref(iap),
                "inAppPurchasePricePoint": {"data": {"type": "inAppPurchasePricePoints", "id": point["id"]}},
            },
        }],
    })
    print(f"가격을 ₩{args.krw}으로 정했습니다")

    # 4. 판매 지역: 전체
    territories = pages("/v1/territories", {})
    call("POST", "/v1/inAppPurchaseAvailabilities", body={"data": {
        "type": "inAppPurchaseAvailabilities",
        "attributes": {"availableInNewTerritories": True},
        "relationships": {
            "inAppPurchase": ref(iap),
            "availableTerritories": {"data": [{"type": "territories", "id": t["id"]} for t in territories]},
        },
    }})
    print(f"판매 지역 {len(territories)}곳을 열었습니다")

    state = call("GET", f"/v2/inAppPurchases/{iap}")["data"]["attributes"].get("state")
    print("상품 상태:", state)


if __name__ == "__main__":
    main()
