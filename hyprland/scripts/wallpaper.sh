#!/bin/bash
WALLPAPER_DIR="$HOME/Pictures/Wallpaper"
COLORS_CSS="$HOME/.config/waybar/colors.css"
INDEX_FILE="$HOME/.cache/wallpaper_index"

# Ambil daftar wallpaper
mapfile -t WALLPAPERS < <(find "$WALLPAPER_DIR" -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" \) | sort -V)

CURRENT=$(cat "$INDEX_FILE" 2>/dev/null || echo "0")
TOTAL=${#WALLPAPERS[@]}
INDEX=$((CURRENT % TOTAL))
WALLPAPER="${WALLPAPERS[$INDEX]}"

# Simpan index berikutnya
echo $(((INDEX + 1) % TOTAL)) >"$INDEX_FILE"

# Jalankan awww jika belum jalan
if ! pgrep -x "awww-daemon" >/dev/null; then
  awww-daemon 2>/dev/null &
  sleep 1
fi

# Ekstrak warna
COLORS=$(magick "$WALLPAPER" -resize 64x64! +dither -colors 8 -unique-colors txt:- |
  grep -oP '#[0-9A-Fa-f]{6}')

READ=$(
  python3 - <<EOF
colors = """$COLORS""".strip().split()
def lum(h):
    h = h.lstrip('#')
    r,g,b = int(h[0:2],16), int(h[2:4],16), int(h[4:6],16)
    return 0.299*r + 0.587*g + 0.114*b

def saturate_and_brighten(h, target_lum=210):
    h = h.lstrip('#')
    r,g,b = int(h[0:2],16), int(h[2:4],16), int(h[4:6],16)
    mx = max(r, g, b)
    if mx < 255:
        s_factor = 1.2
        r = min(int(r * s_factor), 255)
        g = min(int(g * s_factor), 255)
        b = min(int(b * s_factor), 255)
    current_lum = lum(f'#{r:02x}{g:02x}{b:02x}')
    if current_lum < target_lum:
        l_factor = target_lum / current_lum if current_lum > 0 else 1
        r = min(int(r * l_factor), 255)
        g = min(int(g * l_factor), 255)
        b = min(int(b * l_factor), 255)
    if r > 240 and g > 240 and b > 240:
        r, g, b = 230, 230, 230
    return f'#{r:02x}{g:02x}{b:02x}'

def is_valid(h, min_l=30, max_l=230):
    return min_l <= lum(h) <= max_l

if colors:
    def sat(h):
        h = h.lstrip('#')
        r,g,b = int(h[0:2],16)/255, int(h[2:4],16)/255, int(h[4:6],16)/255
        mx, mn = max(r,g,b), min(r,g,b)
        return (mx - mn) / mx if mx != 0 else 0
    sorted_by_sat = sorted(colors, key=sat, reverse=True)
    bright_candidates = [c for c in sorted_by_sat if is_valid(c, 50, 220)]
    base_bright = bright_candidates[0] if bright_candidates else sorted_by_sat[0]
    brightest = saturate_and_brighten(base_bright, 200)
    logo_color = saturate_and_brighten(sorted_by_sat[0], 220)
    dark_candidates = [c for c in colors if is_valid(c, 15, 100)]
    darkest = min(dark_candidates, key=lum) if dark_candidates else '#11111b'

    # Warna tambahan untuk btop box borders
    others = [c for c in sorted_by_sat if c != sorted_by_sat[0]]
    box1 = saturate_and_brighten(others[0], 180) if len(others) > 0 else brightest
    box2 = saturate_and_brighten(others[1], 180) if len(others) > 1 else logo_color
    box3 = saturate_and_brighten(others[2], 180) if len(others) > 2 else brightest
else:
    brightest, darkest, logo_color = '#89b4fa', '#11111b', '#89b4fa'
    box1, box2, box3 = '#89b4fa', '#89b4fa', '#89b4fa'

print(brightest)
print(darkest)
print(logo_color)
print(box1)
print(box2)
print(box3)
EOF
)

BRIGHTEST=$(echo "$READ" | sed -n '1p')
DARKEST=$(echo "$READ" | sed -n '2p')
LOGO_COLOR=$(echo "$READ" | sed -n '3p')
BOX1=$(echo "$READ" | sed -n '4p')
BOX2=$(echo "$READ" | sed -n '5p')
BOX3=$(echo "$READ" | sed -n '6p')

# Fallback jika kosong
BRIGHTEST="${BRIGHTEST:-#4dd9ff}"
DARKEST="${DARKEST:-#07182B}"
LOGO_COLOR="${LOGO_COLOR:-#4dd9ff}"
BOX1="${BOX1:-$BRIGHTEST}"
BOX2="${BOX2:-$LOGO_COLOR}"
BOX3="${BOX3:-$BRIGHTEST}"

# Update fastfetch
CONFIG="$HOME/.config/fastfetch/config.jsonc"
if grep -q '"color"' "$CONFIG"; then
  sed -i "/\"color\": {\"1\":/s|\"1\": \"[^\"]*\"|\"1\": \"${LOGO_COLOR}\"|g" "$CONFIG"
  sed -i "/\"color\": {\"1\":/s|\"2\": \"[^\"]*\"|\"2\": \"${LOGO_COLOR}\"|g" "$CONFIG"
else
  sed -i "s|\"padding\": {|\"color\": {\"1\": \"${LOGO_COLOR}\", \"2\": \"${LOGO_COLOR}\"},\n \"padding\": {|" "$CONFIG"
fi

echo "$BRIGHTEST" >~/.cache/dominant_color

# === UPDATE WAYBAR ===
echo "@define-color dominant ${BRIGHTEST};" >"$COLORS_CSS"
echo "@define-color dominant_dark ${DARKEST};" >>"$COLORS_CSS"

# === UPDATE ROFI DYNAMIC ===
mkdir -p ~/.config/rofi/powermenu/colors

cat >~/.config/rofi/powermenu/colors/dynamic.rasi <<EOF
/* Dynamic colors from wallpaper - generated automatically */
* {
    background:       #0d0f1a;
    background-alt:   #141729;
    foreground:       #cdd6f4;
    selected:         ${LOGO_COLOR};
    accent:           ${BRIGHTEST};
    urgent:           #f7768e;
    active:           #7aa2f7;
    dominant:         ${BRIGHTEST};
    dominant-dark:    ${DARKEST};
}
EOF

# === UPDATE BTOP THEME ===
mkdir -p ~/.config/btop/themes

cat >~/.config/btop/themes/dynamic.theme <<EOF
theme[main_bg]="${DARKEST}"
theme[main_fg]="#cdd6f4"
theme[title]="${BRIGHTEST}"
theme[hi_fg]="${LOGO_COLOR}"
theme[selected_bg]="${DARKEST}"
theme[selected_fg]="${BRIGHTEST}"
theme[inactive_fg]="#585b70"
theme[graph_text]="${BRIGHTEST}"
theme[meter_bg]="${DARKEST}"
theme[proc_misc]="${LOGO_COLOR}"
theme[cpu_box]="${BRIGHTEST}"
theme[mem_box]="${BOX1}"
theme[net_box]="${BOX2}"
theme[proc_box]="${BOX3}"
theme[div_line]="${LOGO_COLOR}"
EOF

# Reload waybar
pkill -SIGUSR2 waybar

# Restart btop jika sedang jalan
if pgrep -x btop >/dev/null; then
  pkill btop
  sleep 0.3
  hyprctl dispatch exec "[float] kitty --title btop btop"
fi

# Ganti wallpaper dengan awww
awww img "$WALLPAPER" \
  --transition-type grow \
  --transition-pos center \
  --transition-duration 0.5 \
  --transition-fps 144 \
  --transition-bezier 0.65,0,0.35,1 2>/dev/null &

# Clear kitty
sleep 0.5 && kitty @ send-text --match all "clear\r" 2>/dev/null &
