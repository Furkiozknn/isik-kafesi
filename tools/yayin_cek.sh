#!/bin/bash
# Yayın görselleri için ham ekranlar (ekran/ham-*.png); sonra tools/yayin_gorsel.py birleştirir.
S="1.2 demo;1.3 hidehint;1.6 wave 12;8 shot ham-kalabalik;10.5 shot ham-kalabalik2;10.7 wave 10;16 shot ham-patron;18.5 shot ham-patron2;18.7 hud 0;18.8 wave 14;24 shot ham-temiz;24.2 hud 1;24.3 own;24.4 upgrade;25 shot ham-guc;25.2 menu;26 shot ham-menu;26.3 quit"
KOS_FILTRE="EKRAN|ERROR|SCRIPT" bash "$(dirname "$0")/kos.sh" 80 --resolution 1280x720 -- --tohum=11 "--script=$S"
