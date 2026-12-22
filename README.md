# Tomate 2.2 — moteur d'échecs UCI en TOM 1.6, logique Stockfish 10

Moteur d'échecs complet écrit en TOM 1.6 (compilé par `tomc` 2.0.0). La version
2.0 garde le **générateur de coups de la v1.0.1, validé par perft** (byte-identique),
et remplace toute la partie « intelligence » (évaluation + recherche) par un port
fidèle de la logique de **Stockfish 10** (à partir du port Rust « rattle » fourni,
licence GPL v3) : PSQ tassé, déséquilibre matériel, structure de pions, mobilité,
sécurité du roi, menaces, pions passés, espace, initiative, facteurs d'échelle et
finales spécialisées côté évaluation ; côté recherche : quiescence avec SEE,
alpha-bêta PVS, table de transposition (entrées 48 octets), MovePicker avec
killers / contre-coups / historiques butterfly + continuation + captures, LMR avec
table de réduction, ProbCut, null move + vérification, extensions (singulier,
échec, roque), élagages de futilité, razoring, iterative deepening avec fenêtres
d'aspiration, détection des nulles (50 coups + répétitions), mat distance pruning.

Mono-thread (TOM n'a pas de threads) ; l'état mutable de la recherche (TT,
killers, historiques, pile de recherche, compteurs) vit dans un tampon C adressé
par octets (`src/aide.c`), parce que les `Array[T]` de TOM ont une sémantique de
valeur (copie à l'écriture) impropre à une grande table mutée en place.

## Compilation

```sh
tomc build src/moteur.tom --link src/aide.c -o moteur        # ou build.sh / build.bat
```

Backends disponibles : `--backend c11` (défaut), `llvm`, `native`.

## Utilisation (UCI)

```sh
./moteur
uci
position startpos moves e2e4 e7e5
go depth 10
quit
```

Commandes extensions : `perft <n>` (depuis la position courante), `d` (affiche
l'échiquier), `eval` (évaluation statique, en centipions, du point de vue du
camp au trait).

## Vérification du générateur de coups : perft

`perft <n>` compte les feuilles de l'arbre des coups de profondeur `n`. Valeurs
de référence pour la position initiale : 20, 400, 8 902, 197 281, 4 865 609.
Le générateur étant inchangé depuis la v1.0.1, ces valeurs doivent être
retrouvées à l'identique. Pour obtenir les valeurs **réellement produites par ce
binaire**, exécutez vous-même `perft 4` (voir `test_uci.sh`) et comparez.

Autres positions de test classiques :

| Position (FEN) | perft 1 | perft 2 | perft 3 |
|---|---|---|---|
| startpos | 20 | 400 | 8 902 |
| Kiwipete `r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1` | 48 | 2 039 | 97 862 |
| pos3 (ep) `8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - - 0 1` | 14 | 191 | 2 812 |
| pos4 (promos) `r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1` | 6 | 264 | 9 467 |
| pos5 `rnbq1k1r/pp1Pbppp/2p5/8/2B5/8/PPP1NnPP/RNBQK2R w KQ - 1 8` | 44 | 1 486 | 62 379 |

## Historique

- **v1.0.1** : corrections du générateur (FEN de départ `RNBQKBNR`, tour du petit
  roque en f1 et non e1, tronquage des rayons glissants par bit fort/faible selon
  la direction), validé par perft.
- **v2.0** : évaluation et recherche portées de Stockfish 10 (voir ci-dessus) ;
  le générateur de coups est inchangé.
- **v2.1** : deux fautes du portage d'évaluation corrigées — masque « camp » du
  roi asymétrique dans la sécurité du roi (rangs 1-5 / 4-8 comme SF10) et
  dépaquetage mg/eg des scores tassés pour les valeurs négatives (division TOM
  tronquée vers zéro). Générateur et recherche inchangés.
- **v2.2** : fiabilité — pile des hachages avec push/pop par nœud (détection des
  répétitions réparée, corrige le blocage des finales dame contre roi en a1/h1),
  horloge vérifiée tous les 1024 nœuds avec marge de 25 % sur le temps alloué et
  meilleur coup de la dernière profondeur terminée toujours disponible, PV des
  lignes `info` remplie (entrée TT de la racine enfin écrite).

## Vérifications statiques effectuées avec tomc 2.0.0

`tomc check`, `tomc check --contracts`, `tomc fmt --check`, `tomc ir` passent sans
erreur ; `tomc lint` ne remonte que des avertissements TOM-LINT-002 faux positifs
sur les liaisons mutées par index/champ (`let mut` requis par le typage, non
reconnus par le lint).

## Licence

Derive de Stockfish 10 (port rattle), distribue sous GNU GPL v3 (voir LICENSE).
