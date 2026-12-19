#!/bin/bash
# Küçük ekran denetimi: tools/kucuk.sh [boyutlar]  (varsayılan "960x540 640x360")
# Çıktı: ekran/kucuk/<boyut>-menu, -oyun, -ipucu, -guc, -son, -duello1, -duello2, -duraklat
cd "$(dirname "$0")/.." || exit 1
mkdir -p ekran/kucuk
for R in ${1:-960x540 640x360}; do
  o="kucuk/$R"
  S="1 shot $o-menu;1.2 runs 0;1.3 play;4.5 shot $o-ipucu;5 hidehint;5.2 wave 6;9 shot $o-oyun;9.3 upgrade;10 shot $o-guc;10.3 pause;10.8 shot $o-duraklat;11 menu;11.3 play;13 die mermi;14 shot $o-son;14.3 duel;16 die koc;17 shot $o-duello1;17.3 next;19 die;20 shot $o-duello2;20.5 quit"
  KOS_FILTRE="EKRAN|ERROR|SCRIPT" bash tools/kos.sh 90 --resolution "$R" -- --tohum=7 "--script=$S"
done
