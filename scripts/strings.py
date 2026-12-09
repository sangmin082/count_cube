#!/usr/bin/env python3
"""화면 문구의 영어 번역표. 실행하면 CountCube/Localizable.xcstrings와 InfoPlist.xcstrings를 다시 쓴다.

    python3 scripts/strings.py          # 다시 쓰기
    python3 scripts/strings.py --check  # 코드에 있는데 표에 없는 문구 찾기
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = ROOT / "CountCube"

STRINGS = {
    # 홈
    "큐브 세기": "Cube Count",
    "보이지 않는 큐브까지, 누구보다 먼저": "Every cube, even the hidden ones. Faster than anyone.",
    "규칙 보기": "Rules",
    "다섯 줄로 끝나는 규칙": "Five short rules",
    "순위전": "Ranked",
    "20명이 한 문제를 두고 겨루기": "20 players, one puzzle",
    "연습": "Practice",
    "혼자서 시간 재기": "Solo, against the clock",
    "최고 기록 %@초": "Best %@s",
    "오답은 20초 잠금 · 먼저 맞힌 순서대로 순위 · 15명이 맞히면 종료":
        "Wrong answer: 20s lockout · ranked by who answers first · ends at 15 correct",
    "쉬움": "Easy",
    "보통": "Normal",
    "어려움": "Hard",
    "기록 없음": "No games yet",
    "%lld판 · 순위 밖": "%lld played · unranked",
    "%lld판 · 최고 %lld위 · 1위 %lld번": "%lld played · best #%lld · %lld wins",
    # 게임 화면
    "나가기": "Leave",
    "규칙": "Rules",
    "정답자": "Correct",
    "딜러: 20명이 단말기를 들고 기다립니다": "Dealer: 20 players are holding their terminals",
    "딜러: 플레이어 %lld 정답 · %lld위": "Dealer: Player %lld is correct · #%lld",
    "딜러: 문제가 공개되었습니다. 아직 정답자가 없습니다": "Dealer: The puzzle is out. No correct answers yet",
    "딜러: 정답입니다. %lld위로 확정되었습니다": "Dealer: Correct. You finish #%lld",
    "딜러: 15명이 정답을 맞혀 게임을 종료합니다": "Dealer: 15 players are correct. The game is over",
    "곧 문제가 공개됩니다": "The puzzle is about to be revealed",
    "큐브 더미": "Cube pile",
    "오답! %lld초 뒤에 다시 입력": "Wrong! Try again in %llds",
    "개": "cubes",
    "지우기": "Delete",
    "제출": "Enter",
    # 결과
    "정답!": "Correct!",
    "%lld위": "#%lld",
    "순위 밖": "Unranked",
    "새 기록": "NEW BEST",
    "15명이 먼저 맞혔습니다 · 정답은 %lld개": "15 players got there first · the answer was %lld",
    "%@초 · 오답 %lld번 · 정답은 %lld개": "%@s · %lld wrong · the answer was %lld",
    "플레이어 %lld": "Player %lld",
    "나": "You",
    "홈으로": "Home",
    "한 판 더": "Play again",
    # 규칙
    "닫기": "Done",
    "요령": "Tips",
    "쌓여 있는 큐브가 모두 몇 개인지, 누구보다 먼저 맞히는 게임입니다.":
        "Work out how many cubes are in the pile, before anyone else does.",
    "문제 공개": "The reveal",
    "카운트다운이 끝나면 큐브 더미가 공개되고 시계가 돌기 시작합니다.":
        "When the countdown ends the pile is revealed and the clock starts.",
    "보이지 않는 큐브까지 모두 셉니다. 큐브는 바닥이나 다른 큐브 위에만 놓입니다. 떠 있는 큐브도, 속이 빈 곳도 없습니다.":
        "Count every cube, including the ones you can't see. Cubes only rest on the floor or on other cubes: nothing floats and nothing is hollow.",
    "정답 입력": "Answering",
    "숫자판으로 큐브의 개수를 입력하고 제출합니다. 맞았는지 틀렸는지는 바로 알려 줍니다.":
        "Type the number of cubes on the keypad and enter it. You're told right away whether it's correct.",
    "오답": "Wrong answers",
    "틀리면 20초 동안 답을 낼 수 없습니다.": "A wrong answer locks you out for 20 seconds.",
    "순위": "Ranking",
    "순위전에서는 20명이 같은 문제를 동시에 풉니다. 먼저 맞힌 순서대로 순위가 정해지고, 15명이 맞히면 게임이 끝납니다.":
        "In a ranked game 20 players solve the same puzzle at once. Rank follows the order of correct answers, and the game ends once 15 players are correct.",
    "칸마다 높이를 읽어 줄 단위로 더하면 빠뜨리지 않습니다. 윗면이 보이는 칸은 그 아래가 바닥까지 꽉 차 있습니다.":
        "Read each column's height and add them up row by row so you don't miss any. If you can see a top face, everything beneath it is filled down to the floor.",
    "찍지 마세요. 오답 한 번의 20초면 다섯 명쯤이 앞질러 갑니다.":
        "Don't guess. The 20 seconds from one wrong answer lets about five players pass you.",
    "게임이 끝나면 칸마다 높이가 적힌 풀이가 나옵니다. 어디서 잘못 셌는지 확인해 보세요.":
        "After the game each column shows its height, so you can see where your count went wrong.",
}


# 문구에 끼워 넣는 변수 중 문자열인 것
STRING_VARIABLES = {"seconds"}


def catalog(entries):
    strings = {}
    for ko in sorted(entries):
        strings[ko] = {"localizations": {
            "en": {"stringUnit": {"state": "translated", "value": entries[ko]}},
            "ko": {"stringUnit": {"state": "translated", "value": ko if ko != "CFBundleDisplayName" else "큐브 세기"}},
        }}
    return json.dumps({"sourceLanguage": "ko", "strings": strings, "version": "1.0"},
                      ensure_ascii=False, indent=2) + "\n"


def used_keys():
    keys = set()
    for path in (APP / "Views").glob("*.swift"):
        for line in path.read_text().splitlines():
            code = line.split("//")[0]
            for literal in re.findall(r'"((?:[^"\\]|\\.)*)"', code):
                if not re.search(r"[가-힣]", literal):
                    continue
                key, depth, out, i = literal, 0, "", 0
                # \( ... ) → %lld
                while i < len(key):
                    if key.startswith("\\(", i):
                        depth, i, start = 1, i + 2, i + 2
                        while depth:
                            depth += {"(": 1, ")": -1}.get(key[i], 0)
                            i += 1
                        # 문자열 변수는 %@, 나머지(숫자)는 %lld
                        out += "%@" if key[start:i - 1] in STRING_VARIABLES else "%lld"
                    else:
                        out += key[i]
                        i += 1
                keys.add(out)
    return keys


if __name__ == "__main__":
    if "--check" in sys.argv:
        missing = sorted(used_keys() - set(STRINGS))
        unused = sorted(set(STRINGS) - used_keys())
        for key in missing:
            print("표에 없음:", key)
        for key in unused:
            print("코드에 없음:", key)
        sys.exit(1 if missing else 0)
    (APP / "Localizable.xcstrings").write_text(catalog(STRINGS))
    (APP / "InfoPlist.xcstrings").write_text(catalog({"CFBundleDisplayName": "Cube Count"}))
    print(f"{len(STRINGS)}개 문구를 썼습니다")
