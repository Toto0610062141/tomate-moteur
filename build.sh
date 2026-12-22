#!/bin/sh
# Compilation du moteur TOM (nécessite tomc 2.0.0 dans le PATH)
set -e
cd "$(dirname "$0")"
tomc build src/moteur.tom --link src/aide.c -o moteur
echo "binaire : ./moteur"
