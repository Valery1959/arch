#!/bin/bash

for f in mocha macchiato frappe latte; do
  cat <<EOF > "$HOME/.local/share/konsole/Catppuccin-${f^}.profile"
[Appearance]
ColorScheme=catppuccin-${f}
Font=JetBrainsMono Nerd Font,13.2,-1,5,400,0,0,0,0,0,0,0,0,0,0,1,,0,0

[General]
Name=Catppuccin-${f^}
Parent=FALLBACK/
EOF
done

