#!/bin/sh
# Test rapide du protocole UCI + perft depuis la position initiale.
# Les valeurs de perft ci-dessous sont les valeurs de REFERENCE (positions
# classiques bien connues) ; pour obtenir les valeurs REELLEMENT produites
# par le moteur, lancez vous-meme :  printf 'uci\nposition startpos\nperft 4\nquit\n' | ./moteur
set -e
cd "$(dirname "$0")"
printf 'uci\nisready\nposition startpos\nperft 1\nperft 2\nperft 3\nperft 4\nquit\n' | ./moteur
