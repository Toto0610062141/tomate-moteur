# Tomate 2.4 — moteur d'échecs UCI en TOM 1.6, logique Stockfish 10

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
tomc build src/tomate.tom --link src/aide.c -o tomate        # ou build.sh / build.bat
```

Backends disponibles : `--backend c11` (défaut), `llvm`, `native`.

## Utilisation (UCI)

```sh
./tomate
uci
position startpos moves e2e4 e7e5
go depth 10
quit
```

Commandes extensions : `perft <n>` (depuis la position courante), `d` (affiche
l'échiquier), `eval` (évaluation statique, en centipions, du point de vue du
camp au trait), `bench` (vitesse mesurée : 100 000 nœuds sur chacune des 8
positions témoins ci-dessous, affiche `nodes` / `ms` / `nps` par position).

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
- **v2.3** : quatre chantiers du retour d'épreuve 2.2 —
  1. **horloge dans la quiescence** : `verifier_temps` en entrée de chaque nœud
     de quiescence avec remontée immédiate si le temps est écoulé, test
     d'arrêt à chaque coup de la boucle de quiescence, granularité 256 nœuds ;
     porte : test de charge provoqué 20/20 dans le délai ;
  2. **garde-fou positions illégales** : `position_legale` (un roi par camp,
     pas de pion sur les rangs 1/8, ≤ 8 pions et ≤ 16 pièces par camp, camp
     sans le trait non en échec) ; sur `go` illégal, réponse bornée en moins
     d'une seconde (premier coup légal du camp au trait, sinon `bestmove 0000`)
     sans lancer de recherche ;
  3. **recalibration des ouvertures** : part positionnelle du score amortie de
     1/5 à pleine ouverture (phase 128), 1/1 dès phase ≤ 100 (milieu/finale
     inchangés), avec retenue de la magnitude minimale donc |eval 2.3| ≤ |eval
     2.2| point par point : miroir exact et balayage toujours dans les bornes ;
  4. **vitesse mesurée puis optimisée** : quiescence en une seule génération de
     coups (au lieu de deux) à `qd == 0`, et commande `bench` sur positions
     témoins pour chiffrer les nœuds/s avant/après.

- **v2.4** : plus aucun plantage TOM-RUN-001 (débordement `Int`) en recherche —
  1. **cause racine** : la boucle d'aspiration de la racine (`chercher`) faisait
     `delta += delta / 4 + 5` sans plafond. Quand le score reste hors de la
     fenêtre (score de mat >= `VAL_INF` après ajustement TT), la boucle
     resserre indéfiniment : delta dépasse 2^63 en ~180 itérations et
     l'arithmétique vérifiée de TOM stoppe le processus (code 101). Reproduction
     exacte : Sicilienne du match 40 parties, 24e demi-coup, FEN
     `r3kb1r/3bpppp/3q1n2/p1pp4/8/2P1B2P/PP3PP1/RN1QKB1R w KQkq - 0 13`,
     `go wtime 10000 btime 10000 winc 100 binc 100` ->
     `moteur.tom:3364 TOM-RUN-001: 8083267697089216093 + 2020816924272304028`.
     Correctif : `delta` plafonné à 64004 (au-delà la fenêtre est pleine, donc
     inutile) et sortie de boucle quand la fenêtre est déjà pleine du côté du
     score : la boucle termine toujours, toutes les additions d'ici restent
     < 100 000 ;
  2. **audit des autres accumulateurs** : `perft` accumule de façon saturante
     (borne 9e18), les durées et nœuds lus dans `go` sont bornés (1 h, 1e15)
     avant tout calcul d'échéance, le compteur de demi-coups du FEN est borné
     à 1e6 (sinon `demi + 1` déborde dans `faire`) ; les hachages Zobrist sont
     en `UInt` (xor + décalages < 64, aucun débordement possible par
     construction) ;
  3. **test de non-régression** : `test_uci.sh` rejoue la partie complète du
     plantage depuis `startpos moves ...` puis le FEN direct, suivis du `go`
     du rapport : le moteur doit répondre un `bestmove` légal et quitter avec
     le code 0.

## Profilage vitesse (v2.3)

Profil par inspection du code (postes dominants) : génération des coups légaux
(`coups_legaux` = pseudo-légale + `faire` par coup pour le filtre d'échec) et
évaluation complète (`evaluer`) à chaque nœud, copies de `Pos` (sémantique de
valeur) dans `faire`, tris par insertion des listes de coups. La commande
`bench` mesure le débit réel sur 8 positions témoins (startpos, Kiwipete,
positions 3-6 de Chess Programming Wiki, une position tactique, une position
de finale) : comparez les `nps` 2.2 vs 2.3 sur les mêmes positions, et vérifiez
que `go depth N` donne le même meilleur coup et le même score à profondeur
fixée (l'optimisation de la quiescence est neutre par construction : mêmes
coups, mêmes scores, même ordre).

## Vérifications statiques effectuées avec tomc 2.0.0

`tomc check`, `tomc check --contracts`, `tomc fmt --check`, `tomc ir` passent sans
erreur ; `tomc lint` ne remonte que des avertissements TOM-LINT-002 faux positifs
sur les liaisons mutées par index/champ (`let mut` requis par le typage, non
reconnus par le lint).

## Licence

Derive de Stockfish 10 (port rattle), distribue sous GNU GPL v3 (voir LICENSE).
