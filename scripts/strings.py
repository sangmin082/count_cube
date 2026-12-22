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
    "힌트":
        "Hint",
    "광고":
        "AD",
    "%@초 · 힌트 사용 · 오답 %lld번 · 정답은 %lld개":
        "%@s · hint used · %lld wrong · the answer was %lld",
    "혼자 하기에서 막히면 힌트를 눌러 보세요. 광고를 하나 보면 뒤쪽 절반 칸의 높이를 적어 줍니다. 힌트를 쓴 판은 최고 기록에 들어가지 않습니다.":
        "Stuck in a solo game? Tap Hint. Watch one ad and the back half of the columns show their heights. Games where you use a hint don't count toward your best time.",
    "광고 제거":
        "Remove Ads",
    "광고 제거 %@":
        "Remove Ads %@",
    "구매 복원":
        "Restore Purchase",
    "결제를 마치지 못했습니다":
        "The purchase didn't go through",
    "확인":
        "OK",
    "잠시 후 다시 시도해 주세요.":
        "Please try again shortly.",
    "큐브 세기":
        "Cube Count",
    "보이지 않는 큐브까지, 누구보다 먼저":
        "Every cube, even the hidden ones. Faster than anyone.",
    "가려진 큐브까지 세는 법을 네 장으로":
        "How to count hidden cubes, in four cards",
    "같은 문제, 먼저 맞히는 사람이 승리":
        "Same puzzle. First right answer wins.",
    "기록":
        "Records",
    "기록, 도움말, 광고 제거":
        "Records, help and Remove Ads",
    "깬 스테이지":
        "Stages cleared",
    "난이도는 방을 만든 사람 기준":
        "The host's level is used",
    "난이도별 최고 기록":
        "Best time by level",
    "대결하기":
        "Play",
    "더보기":
        "More",
    "먼저 맞힌 사람이 이깁니다. 틀려도 바로 다시 낼 수 있어요":
        "First correct answer wins. You can retry right after a miss.",
    "문제가 나오면 바로 시계가 돕니다. 틀려도 바로 다시 낼 수 있어요":
        "The clock starts as soon as the puzzle appears. You can retry right after a miss.",
    "방을 만들어 코드를 보내거나, 받은 코드로 입장하세요":
        "Create a room and share the code, or join with a friend's code.",
    "방코드로 대결":
        "Play with a room code",
    "별":
        "Stars",
    "시작":
        "Start",
    "아직 기록이 없어요":
        "No record yet",
    "지금 스테이지":
        "Current stage",
    "친구가 코드를 넣으면 두 사람에게 같은 문제가 동시에 나옵니다":
        "When your friend enters it, you both get the same puzzle at once.",
    "탐험":
        "Quest",
    "한 번 구매하면 배너와 전면 광고가 사라지고 힌트를 광고 없이 씁니다":
        "One purchase removes banner and full-screen ads, and hints no longer need an ad.",
    "한 사람이 방을 만들고 코드를 친구에게 보냅니다":
        "One player creates a room and sends the code to a friend.",
    "혼자서 시간 재기":
        "Solo, against the clock",
    "최고 기록 %@초":
        "Best %@s",
    "쉬움":
        "Easy",
    "보통":
        "Normal",
    "어려움":
        "Hard",
    "나가기":
        "Leave",
    "큐브 더미":
        "Cube pile",
    "개":
        "cubes",
    "지우기":
        "Delete",
    "제출":
        "Enter",
    "정답!":
        "Correct!",
    "새 기록":
        "NEW BEST",
    "%@초 · 오답 %lld번 · 정답은 %lld개":
        "%@s · %lld wrong · the answer was %lld",
    "홈으로":
        "Home",
    "한 판 더":
        "Play again",
    "닫기":
        "Done",
    "게임이 끝나면 칸마다 높이가 적힌 풀이가 나옵니다. 어디서 잘못 셌는지 확인해 보세요.":
        "After the game each column shows its height, so you can see where your count went wrong.",
    "가려진 큐브도 셉니다":
        "Hidden cubes count too",
    "게임을 시작합니다.":
        "Starting the game.",
    "나 %@초 · 상대 %@초 · 정답은 %lld개":
        "You %@s · opponent %@s · the answer was %lld",
    "나 %lld : %lld 상대":
        "You %lld : %lld Opponent",
    "내가 만드는 방:":
        "Your room:",
    "눈에 보이는 큐브는 3개지만 정답은 4개입니다. 2층으로 쌓인 칸의 아래층 큐브가 앞의 큐브들에 가려져 있기 때문입니다.":
        "You can see 3 cubes, but the answer is 4. The bottom cube of the two-high column is hidden behind the cubes in front.",
    "다시 세어 보세요. 칸마다 높이를 적어 두었습니다.":
        "Count again. Each column now shows its height.",
    "다음":
        "Next",
    "먼저 맞힌 사람이 이깁니다":
        "First correct answer wins",
    "모두 몇 개일까요? 아래 숫자판으로 답을 넣어 보세요.":
        "How many cubes in all? Enter your answer on the keypad.",
    "모였습니다":
        "Matched",
    "방 만들기":
        "Create a room",
    "방을 만들어 코드를 공유하거나, 받은 코드로 입장하세요. 두 사람에게 같은 문제가 동시에 공개되고, 먼저 맞힌 사람이 이깁니다.":
        "Create a room and share the code, or join with a code you received. You both get the same puzzle at the same moment, and the first correct answer wins.",
    "방이 가득 찼습니다.":
        "That room is full.",
    "방이 열렸습니다":
        "Room open",
    "방장이 문제를 내는 중…":
        "The host is setting the puzzle…",
    "방코드로 입장":
        "Join with a code",
    "방코드로 친구와 대결":
        "Play a friend with a room code",
    "상대 오답 %lld번":
        "Opponent: %lld wrong",
    "상대가 %@초에 먼저 맞혔습니다 · 정답은 %lld개":
        "Your opponent got it in %@s · the answer was %lld",
    "상대가 나갔습니다":
        "Your opponent left",
    "상대가 한 판 더를 원합니다":
        "Your opponent wants another game",
    "상대도 세는 중…":
        "Your opponent is counting too…",
    "상대를 기다리는 중…":
        "Waiting for an opponent…",
    "상대의 답을 기다리는 중…":
        "Waiting for your opponent's reply…",
    "서버가 잠들어 있으면 깨우는 데 최대 1분 정도 걸릴 수 있어요.":
        "If the server is asleep it can take up to a minute to wake.",
    "서버에 연결할 수 없습니다. 잠시 후 다시 시도해 주세요.":
        "Can't reach the server. Please try again shortly.",
    "서버와 연결이 끊어졌습니다.":
        "Lost the connection to the server.",
    "세는 법을 네 장으로":
        "How to count, in four pages",
    "승리!":
        "You win!",
    "시작하기":
        "Start",
    "알 수 없는 오류가 발생했습니다.":
        "Something went wrong.",
    "연결 중…":
        "Connecting…",
    "오답 %lld번":
        "%lld wrong",
    "이전":
        "Back",
    "이제 시작입니다":
        "Ready to play",
    "입장":
        "Join",
    "정답! 13개입니다. 뒤쪽의 3층짜리 두 칸에 가려진 큐브가 있었습니다.":
        "Correct! 13 cubes. The two three-high columns at the back were hiding some.",
    "존재하지 않는 방 코드입니다.":
        "No room with that code.",
    "직접 세어 보세요":
        "Your turn",
    "취소":
        "Cancel",
    "친구에게 이 코드를 보내주세요. 입장하는 즉시 게임이 시작됩니다.":
        "Send this code to a friend. The game starts as soon as they join.",
    "친구와 한 판":
        "Play a friend",
    "칸마다 높이를 읽으세요":
        "Read each column's height",
    "코드 공유하기":
        "Share code",
    "큐브 세기에서 한 판 하자! 방코드: %@":
        "Play me at Cube Count! Room code: %@",
    "큐브는 바닥이나 다른 큐브 위에만 놓입니다. 떠 있는 큐브도, 속이 빈 곳도 없습니다. 그래서 윗면이 보이는 칸의 높이만 더하면 됩니다. 3+2+1+2+1+1+1+1 = 12개":
        "Cubes only rest on the floor or on other cubes: nothing floats and nothing is hollow. So just add up the height of every column whose top you can see. 3+2+1+2+1+1+1+1 = 12",
    "튜토리얼":
        "Tutorial",
    "패배":
        "You lose",
    "풀이":
        "The solution",
    "함께 하기":
        "Play Online",
    "혼자 하기":
        "Solo",
    "방을 만들어 방코드를 친구에게 보내세요. 두 사람에게 같은 문제가 동시에 공개되고, 먼저 맞힌 사람이 이깁니다. 난이도는 방을 만든 사람이 고릅니다.":
        "Create a room and send the code to a friend. You both get the same puzzle at the same moment, and the first correct answer wins. Whoever creates the room picks the difficulty.",
    "시작하면 바로 문제가 공개되고 시계가 돕니다. 틀려도 바로 다시 답을 낼 수 있고, 난이도마다 최고 기록이 남습니다.":
        "The puzzle is revealed as soon as you start and the clock runs. A wrong answer doesn't stop you from trying again, and your best time is kept for each difficulty.",
    "틀려도 바로 다시 낼 수 있습니다 · 함께 하기는 방을 만든 사람의 난이도를 따릅니다":
        "Wrong answers don't lock you out · online games use the room creator's difficulty",
    "%lld개 스테이지로 출발":
        "%lld stages to explore",
    "구름 섬":
        "Cloud Isles",
    "기록 갱신":
        "IMPROVED",
    "다시":
        "Retry",
    "도전 가능":
        "Open",
    "모든 스테이지를 지나면 큐브 성의 꼭대기":
        "Clear every stage to reach the top of Cube Castle",
    "모래 사막":
        "Sand Desert",
    "버섯 숲":
        "Mushroom Forest",
    "별 %lld개":
        "%lld stars",
    "별 셋: 틀리지 않고 힌트 없이 %@초 안에":
        "3 stars: no mistakes, no hint, within %@s",
    "별빛 신전":
        "Starlight Temple",
    "수정 동굴":
        "Crystal Cave",
    "스테이지 %lld":
        "Stage %lld",
    "스테이지 %lld · 별 %lld개":
        "Stage %lld · %lld stars",
    "얼음 산":
        "Ice Mountain",
    "용암 화산":
        "Lava Volcano",
    "이 지역을 모두 지났습니다. 다음 지역이 열렸어요!":
        "Region complete. The next region is open!",
    "잠김":
        "Locked",
    "지도":
        "Map",
    "초원 마을":
        "Meadow Village",
    "출발":
        "Start",
    "큐브 나라 탐험":
        "Cube Land Quest",
    "큐브 나라를 모두 탐험했습니다!":
        "You've explored all of Cube Land!",
    "큐브 성":
        "Cube Castle",
    "호숫가":
        "Lakeside",
}


# 문구에 끼워 넣는 변수 중 문자열인 것
STRING_VARIABLES = {"seconds", "mine", "theirs", "code", "price"}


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
