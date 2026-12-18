#!/bin/bash
# Önce/sonra karşılaştırması için aynı sahnelerin görüntüsü: tools/sahneler.sh <onek>
# Çıktı: ekran/<onek>-menu.png, -oyun1, -oyun2, -patron, -guc, -son
o="${1:-sahne}"
S="1 shot $o-menu;1.4 demo;1.5 hidehint;9 shot $o-oyun1;14 shot $o-oyun2;14.2 wave 5;19 shot $o-patron;19.3 own;19.4 upgrade;20.2 shot $o-guc;20.5 die;21.4 shot $o-son;21.8 quit"
KOS_FILTRE="EKRAN|ERROR|SCRIPT" bash "$(dirname "$0")/kos.sh" 60 --resolution 1280x720 -- --tohum=7 "--script=$S"
