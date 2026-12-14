#!/usr/bin/env bash
# measure.sh 가 남긴 CSV 를 요약한다.
# 사용법: scripts/summarize.sh <측정.csv>
set -euo pipefail
csv="${1:?사용법: $0 <측정.csv>}"

awk -F',' '
NR == 1 { next }
{
    total++
    if ($2 == "200") ok++
    else {
        fail++
        codes[$2]++
        if (first_fail == "") first_fail = $1
        last_fail = $1
    }
    if ($3 != "-" && !($3 in seen)) { seen[$3] = 1; order[++nv] = $3 }
}
END {
    printf "---------- 측정 결과: %s ----------\n", FILENAME
    printf "전체 요청   : %d\n", total
    printf "성공 (200)  : %d\n", ok
    printf "실패        : %d\n", fail
    if (fail > 0) {
        printf "실패 코드   :"
        for (c in codes) printf " %s x%d", (c == "000" ? "000(연결 실패/시간 초과)" : c), codes[c]
        printf "\n첫 실패     : %s\n마지막 실패 : %s\n", first_fail, last_fail
    }
    printf "응답한 판   :"
    for (i = 1; i <= nv; i++) printf " %s", order[i]
    printf "\n"
}' "$csv"
