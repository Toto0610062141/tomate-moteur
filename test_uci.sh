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

echo "== toutes les épreuves ont répondu un bestmove légal, processus sorti proprement =="
