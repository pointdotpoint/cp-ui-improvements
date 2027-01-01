"""TEST ONLY. setsize.py <UserSettings.json> <2560x1440> : the game's own Resolution setting, nothing else in the file. It decides the size the
2.31 copy draws, whatever gamescope offers (#1046: 1152x720 with bars). run.sh's putback brings the saved file back."""
import re, sys

def set_size(text, want):
    """the text with the new value, and the old value"""
    found = re.findall(r'("name": "Resolution",[^{}]*?"value": ")([^"]*)', text)
    assert len(found) == 1, f"Resolution is there {len(found)} times"
    return text.replace("".join(found[0]), found[0][0] + want), found[0][1]

if __name__ == "__main__":
    f, want = sys.argv[1:]; t, was = set_size(open(f, newline="").read(), want); open(f, "w", newline="").write(t); print("Resolution", was, "->", want)
