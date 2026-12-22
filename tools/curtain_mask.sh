#!/usr/bin/env bash
# The general store's window glow mask (game/assets/converted is not in git): its panes are flat
# pink with drawn curtains, which tools/window_masks.py does not key. Glass 255, curtains 90.
P="$(dirname "$0")/../game/assets/converted/props"
E='if(gt(r(X,Y),235)*lt(g(X,Y),205),255,if(lt(abs(r(X,Y)-170),16)*lt(abs(b(X,Y)-157),16)*lt(g(X,Y),150),90,0))'
ffmpeg -v error -y -i "$P/pv_general_general2.png" -vf "format=gbrp,geq=r='$E':g='$E':b='$E',format=gray" "$P/pv_general_win_general2.png"
