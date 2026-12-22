#!/bin/sh
# Batterie UCI de non-régression de Tomate.
# Les valeurs de perft sont les valeurs de REFERENCE (positions classiques
# bien connues) ; pour obtenir les valeurs REELLEMENT produites par le
# moteur, lancez vous-meme :  printf 'uci\nposition startpos\nperft 4\nquit\n' | ./tomate
set -e
cd "$(dirname "$0")"

echo "== perft startpos (références : 20, 400, 8902, 197281, 4865609) =="
printf 'uci\nisready\nposition startpos\nperft 1\nperft 2\nperft 3\nperft 4\nperft 5\nquit\n' | ./tomate

echo "== perft Kiwipete (références : 48, 2039, 97862) =="
printf 'uci\nposition fen r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1\nperft 1\nperft 2\nperft 3\nquit\n' | ./tomate

echo "== régression plantage TOM-RUN-001 (Tomate 2.2, 24e demi-coup d'une Sicilienne) =="
echo "   partie complète depuis startpos : le moteur doit répondre un bestmove légal et quitter avec code 0"
out=$(printf 'uci\nisready\nposition startpos moves e2e4 c7c5 d2d3 b8c6 c1e3 b7b6 h2h3 g8f6 c2c3 a7a5 g1f3 d7d5 d1a4 c8d7 e4e5 c6e5 a4d1 d8b8 f3e5 b8e5 d3d4 e5d6 d4c5 b6c5\ngo wtime 10000 btime 10000 winc 100 binc 100\nquit\n' | ./tomate)
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -q '^bestmove [a-h][1-8][a-h][1-8]' || { echo "ECHEC : pas de bestmove légal"; exit 1; }

echo "   FEN direct du plantage (r3kb1r/3bpppp/3q1n2/p1pp4/8/2P1B2P/PP3PP1/RN1QKB1R w KQkq - 0 13)"
out=$(printf 'uci\nisready\nposition fen r3kb1r/3bpppp/3q1n2/p1pp4/8/2P1B2P/PP3PP1/RN1QKB1R w KQkq - 0 13\ngo wtime 10000 btime 10000 winc 100 binc 100\nquit\n' | ./tomate)
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -q '^bestmove [a-h][1-8][a-h][1-8]' || { echo "ECHEC : pas de bestmove légal"; exit 1; }

echo "== eval bornée sur positions témoins (règle v2.5 : hors finales spécialisées, |eval| <= 300 cp) =="
echo "   la position du plantage 2.2 y figure comme cas permanent ; positions tactiques/ouvertes :"
echo "   dames en jeu, rois exposés, échecs disponibles au coup suivant"
check_eval() {
    fen="$1"; label="$2"
    v=$(printf 'uci\nisready\nposition fen %s\neval\nquit\n' "$fen" | ./tomate | sed -n 's/^eval cp \([-0-9][0-9]*\)$/\1/p' | tail -1)
    echo "   $label : eval cp $v"
    if [ -z "$v" ]; then echo "ECHEC : pas de ligne 'eval cp' pour $label"; exit 1; fi
    if [ "$v" -lt -300 ] || [ "$v" -gt 300 ]; then
        echo "ECHEC : |eval| > 300 cp sur $label (valeur $v) — terme d'évaluation hors bornes"
        exit 1
    fi
}
# cas permanent : la position exacte du plantage 2.2 (Sicilienne, 24e demi-coup)
check_eval "r3kb1r/3bpppp/3q1n2/p1pp4/8/2P1B2P/PP3PP1/RN1QKB1R w KQkq - 0 13" "plantage 2.2 (cas permanent)"
# mat du Berger disponible (dame en jeu, roi exposé, échec et mat au coup suivant)
check_eval "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4" "mat du Berger dispo"
# position tactique (dames, pièces clouées, menaces des deux côtés)
check_eval "r2q1rk1/pP1p2pp/Q4n2/bbp1p3/Np6/1B3NBn/pPPP1PPP/R3K2R b KQ - 0 1" "tactique CPW pos6bis"
# Kiwipete (roques ouverts, pièces actives)
check_eval "r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1" "Kiwipete"
# échec au trait (position légale, le camp au trait est en échec)
check_eval "rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq - 1 3" "au trait en échec"
# finale CPW pos3 (roi exposé, pion passé candidat)
check_eval "8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1" "finale pos3"

echo "== recherche sur la position du plantage : bestmove légal + score vraisemblable (hors mat) =="
out=$(printf 'uci\nisready\nposition fen r3kb1r/3bpppp/3q1n2/p1pp4/8/2P1B2P/PP3PP1/RN1QKB1R w KQkq - 0 13\ngo depth 6\nquit\n' | ./tomate)
printf '%s\n' "$out" | grep '^info depth' | tail -3
printf '%s\n' "$out" | grep -q '^bestmove [a-h][1-8][a-h][1-8]' || { echo "ECHEC : pas de bestmove légal"; exit 1; }
bad=$(printf '%s\n' "$out" | sed -n 's/.* score cp \([-0-9][0-9]*\).*/\1/p' | awk '$1 > 2000 || $1 < -2000 {print; exit}')
if [ -n "$bad" ]; then echo "ECHEC : score cp hors vraisemblable ($bad) sans mat annoncé"; exit 1; fi

echo "== toutes les épreuves ont répondu un bestmove légal, processus sorti proprement =="
