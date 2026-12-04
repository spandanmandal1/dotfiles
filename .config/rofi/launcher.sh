#!/usr/bin/env bash
# App launcher (Super+P, Super+Space → Apps): rofi drun with the repo's style.rasi

dir="$HOME/.config/rofi"
theme='style'

## Run
rofi \
    -show drun \
    -theme "${dir}/${theme}.rasi"

