#!/usr/bin/env bash
# Vérifie les réglages de l'écran principal sous KDE Wayland et propose les corrections.
# Usage : ./verifier-ecran.sh           (vérifie seulement)
#         ./verifier-ecran.sh --corriger (applique 180 Hz + VRR automatique)

G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; B=$'\e[1m'; N=$'\e[0m'
ok()   { echo "  ${G}✓${N} $*"; }
warn() { echo "  ${Y}!${N} $*"; }
bad()  { echo "  ${R}✗${N} $*"; }

INFO=$(kscreen-doctor -o 2>/dev/null | sed 's/\x1b\[[0-9;]*m//g')
OUT=$(grep -m1 -oE '\b(DP|HDMI|eDP|DVI)-[A-Za-z0-9-]*[0-9]' <<<"$INFO")
field() { grep -m1 -E "^\s*$1:" <<<"$INFO" | sed -E "s/^\s*$1:\s*//"; }

EDIDF=$(ls /sys/class/drm/card*-"$OUT"/edid 2>/dev/null | head -1)
EDID=$(edid-decode "$EDIDF" 2>/dev/null)
NAME=$(grep -m1 "Display Product Name" <<<"$EDID" | cut -d"'" -f2)
RANGE=$(grep -m1 -oE '[0-9]+-[0-9]+ Hz V' <<<"$EDID")
MAXHZ=$(sed -E 's/.*-([0-9]+) Hz V/\1/' <<<"$RANGE")

echo "${B}Écran : ${NAME:-inconnu} sur $OUT${N}  (plage VRR EDID : ${RANGE:-?})"

CUR=$(grep -oE '[0-9]+:[0-9]+x[0-9]+@[0-9.]+\*' <<<"$INFO" | head -1 | cut -d: -f2 | tr -d '*')
RES=${CUR%@*}; HZ=${CUR#*@}
BEST=$(grep -oE "[0-9]+:${RES}@[0-9.]+" <<<"$INFO" | cut -d@ -f2 | sort -n | tail -1)
echo; echo "${B}Fluidité${N}"
if [ "${HZ%.*}" -ge "${BEST%.*}" ]; then ok "Fréquence : $RES @ $HZ Hz (maximum disponible)"
else bad "Fréquence : $RES @ $HZ Hz alors que $BEST Hz est disponible"; FIX=1; fi
VRR=$(field Vrr)
case "$VRR" in
  Automatic) ok "VRR (FreeSync/G-Sync) : automatique (actif dans les jeux plein écran)";;
  Always)    ok "VRR : toujours (si le bureau scintille, préférer Automatique)";;
  *)         bad "VRR : $VRR → à mettre sur Automatique"; FIX=1;;
esac
[ -n "$MAXHZ" ] && echo "    Limite FPS conseillée en jeu avec VRR : $(( MAXHZ * 3600 / (MAXHZ + 3600) )) FPS"

echo; echo "${B}Couleurs${N}"
HDR=$(field HDR); SRC=$(field "Color profile source"); RGB=$(field RgbRange)
[ "$HDR" = disabled ] && echo "    HDR désactivé (le SDR est le bon choix sur le bureau ; l'HDR vaut le coup dans les jeux/films HDR sur cet OLED)" || ok "HDR : $HDR"
python3 -I - "$EDIDF" <<'PY'
import sys, subprocess, re
t = subprocess.run(["edid-decode", sys.argv[1]], capture_output=True, text=True).stdout
def g(n):
    m = re.search(n + r"\s*:\s*([0-9.]+),\s*([0-9.]+)", t); return (float(m[1]), float(m[2])) if m else None
mon = [g("Red"), g("Green"), g("Blue")]
if None in mon: sys.exit()
def area(p): return abs(sum(p[i][0]*p[i-1][1]-p[i-1][0]*p[i][1] for i in range(len(p))))/2
srgb = [(.64,.33),(.30,.60),(.15,.06)]
print(f"    Gamut de la dalle (EDID) : {100*area(mon)/area(srgb):.0f} % de la surface sRGB")
PY
case "$SRC" in
  EDID) ok "Profil couleur : EDID (KDE corrige la sursaturation du gamut large)";;
  ICC)  ok "Profil couleur : ICC";;
  *)    warn "Profil couleur : $SRC → avec un gamut large, couleurs sursaturées sauf si l'écran a son propre mode sRGB";;
esac
echo "    Plage RGB : ${RGB:-?} (vérifier avec l'onglet « Noirs » de test-ecran.html)"
SCALE=$(field Scale); echo "    Échelle : $SCALE"

if [ "$1" = "--corriger" ] && [ -n "$FIX" ]; then
  echo; echo "${B}Correction…${N}"
  kscreen-doctor "output.$OUT.mode.${RES}@${BEST%.*}" "output.$OUT.vrrpolicy.automatic" >/dev/null 2>&1 \
    && ok "Appliqué : ${RES}@${BEST} Hz + VRR automatique" || bad "Échec de kscreen-doctor"
elif [ -n "$FIX" ]; then
  echo; echo "Relance avec ${B}--corriger${N} pour appliquer."
fi
