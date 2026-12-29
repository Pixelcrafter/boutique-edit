#!/bin/bash
# Lists where the shared Core code still depends on the JD-08 module (or on the JD-08 specific AppModel).
# Goal while preparing further modules: bring every count to 0.
cd "$(dirname "$0")/../BoutiqueEdit" || exit 1
pattern='JD08|PartState|PartID|partA|partB|AppModel'
total=0
for f in $(find Core -name '*.swift' | sort); do
    n=$(grep -cE "$pattern" "$f")
    if [ "$n" -gt 0 ]; then
        printf '%4d  %s\n' "$n" "$f"
        total=$((total + n))
    fi
done
echo "----"
printf '%4d  references to the JD-08 module in Core\n' "$total"
