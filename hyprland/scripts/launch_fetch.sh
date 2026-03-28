#!/bin/bash
kitty --class kitty-fetch -e /home/rmustard/.config/hypr/scripts/ff.sh &

# tunggu window muncul
sleep 0.5

hyprctl dispatch resizewindowpixel exact 1050 620,class:kitty-fetch
hyprctl dispatch centerwindow class:kitty-fetch
