#!/bin/bash
# Upload this mod to the Steam Workshop with steamcmd.
#
#   STEAM_USER=<steam login> ./publish.sh "What changed"
#
# Title, description and the Workshop item id come from workshop.txt. steamcmd uses
# its cached login if there is one; otherwise it asks for the password and Steam Guard code.
set -euo pipefail

cd "$(dirname "$0")"
root="$PWD"
note="${1:?usage: STEAM_USER=<login> ./publish.sh \"change note\"}"
user="${STEAM_USER:?set STEAM_USER to your Steam login}"

vdf="$(mktemp -t profession-skills).vdf"
trap 'rm -f "$vdf"' EXIT

python3 -I - "$root" "$note" "$vdf" <<'EOF'
import sys
root, note, out = sys.argv[1:4]
fields, desc = {}, []
for line in open(f"{root}/workshop.txt", encoding="utf-8").read().splitlines():
    key, _, value = line.partition("=")
    if key == "description":
        desc.append(value)
    else:
        fields[key] = value
def esc(s):
    # steamcmd's VDF reader does not honour \" escapes: a straight double quote ends the
    # value and silently truncates it. Use typographic quotes instead.
    out, opening = [], True
    for ch in s:
        if ch == '"':
            out.append("“" if opening else "”")
            opening = not opening
        else:
            out.append(ch)
    return "".join(out)
visibility = {"public": "0", "friendsOnly": "1", "private": "2", "unlisted": "3"}.get(fields.get("visibility", "public"), "0")
with open(out, "w", encoding="utf-8") as f:
    f.write(f'''"workshopitem"
{{
\t"appid"\t"108600"
\t"publishedfileid"\t"{esc(fields.get("id", "0"))}"
\t"contentfolder"\t"{esc(root)}/Contents"
\t"previewfile"\t"{esc(root)}/preview.png"
\t"visibility"\t"{visibility}"
\t"title"\t"{esc(fields["title"])}"
\t"description"\t"{esc(chr(10).join(desc))}"
\t"changenote"\t"{esc(note)}"
}}
''')
EOF

steamcmd +login "$user" +workshop_build_item "$vdf" +quit
