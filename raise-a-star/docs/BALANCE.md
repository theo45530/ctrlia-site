# Raise a Star — Économie & équilibrage

Doc de référence pour tuner le jeu. **Tous les nombres vivent dans `src/shared/Config/`** ; ce fichier explique *pourquoi* ils sont là et comment les bouger sans casser la courbe.

## Modèle de monnaie

| Monnaie | Source | Sink | Notes |
|---|---|---|---|
| **Stardust** | Light Tide (idle/offline), quêtes, gift, codes, découvertes, release | Hatch, Feed | La monnaie gagnée. Jamais achetable *directement* contre de la puissance sur autrui. |
| **Robux** | Réel | Game passes, dev products, cosmétiques | Vend identité / convenience / temps. |
| **Tokens** | Daily Dreams | Cosmétique hebdo garanti | Progression visible anti-frustration. |
| **Monnaie d'event** | Saisons (à brancher) | Cosmétiques limités | FOMO saisonnier. |

## Courbe core (valeurs actuelles)

**Light Tide** — `BasePerSecond = 0.75`, `OfflineEfficiency = 0.75`, cap `8h`.
Un Lumi commun Spark produit `0.75/s`. Contribution = `Base × rareté × mutation × stage × branche`.

**Feed** — `25 ✨` → `+20 growth`. **Évolutions** (`GrowthToNext = {120,360,900}`) :

| Palier | Growth | Feeds | Coût cumulé |
|---|---|---|---|
| Spark → Glow | 120 | 6 | 150 ✨ |
| Glow → Radiant | 360 | 18 | 450 ✨ |
| Radiant → Star | 900 | 45 | 1 125 ✨ |
| **Total → Star** | | **69** | **1 725 ✨** |

**Stage tide multiplier** = `{1.0, 1.8, 3.2, 6.0}` — évoluer est toujours le plus gros levier de revenu (×6 à Star).

**Hatch** = `150 ✨`. Le joueur démarre avec `200 ✨` + un Twinkle commun → premier hatch immédiat possible.

## Tables de rareté (multiplicateur de tide × poids de hatch)

| Rareté | Poids | Odds ≈ | Tide × | Radiance |
|---|---|---|---|---|
| Common | 1000 | ~63.6% | 1.0 | 1 |
| Uncommon | 420 | ~26.7% | 1.4 | 2 |
| Rare | 120 | ~7.6% | 2.2 | 4 |
| Epic | 32 | ~2.0% | 3.6 | 8 |
| Legendary | 7 | ~0.45% | 6.0 | 16 |
| Secret | 1 | ~0.06% | 10.0 | 32 |

> Odds base (sans Lucky Hatch / Dream Storm / premium egg). **Pity** : un 10-pack garantit ≥1 Rare+.
> Mutations (indépendantes) : Frost 8% ×1.5 · Golden 3% ×2 · Glitched 0.8% ×3 · Galaxy 0.2% ×5.

## Repères de revenu (compte f2p, mult ×1)

| Lumi | Tide/s | Tide/h |
|---|---|---|
| Common Spark | 0.75 | 2 700 |
| Common Star | 4.5 | 16 200 |
| Rare Star | 9.9 | 35 640 |
| Secret Star | 45 | 162 000 |
| Secret Star + Galaxy | 225 | 810 000 |

Offline 8h (Common Spark, efficiency 0.75) ≈ **16 200 ✨**. La montée en puissance vient de la **rareté** et de l'**évolution**, pas du grind de clics.

## Prestige (Ascend)

`multiplier += BaseMultPerStar(0.05) + radiance × MultPerRadiance(0.01)` par étoile enshrinée.
- Common Star (radiance 4) → **+0.09×**
- Secret Star (radiance 32) → **+0.37×**

Account-wide, permanent, empilable. C'est la spine long terme + le flex.

## Divergent paths (biomes)

À l'évolution vers **stage 3**, le chemin se verrouille selon le **biome où tu te tiens** (sinon défaut de l'espèce). Chaque branche donne un `tideBonus` (1.0–1.3) → le *où* tu élèves change le *quoi*. C'est le hook theorycraft (« evolve X in the Deep → Abyssal »).

## Les knobs (par ordre d'impact)

1. `GameConfig.LightTide.BasePerSecond` — vitesse globale de l'économie.
2. `GameConfig.LightTide.OfflineEfficiency` — poids de l'idle vs actif.
3. `GameConfig.StageTideMultiplier` — force du levier « évoluer ».
4. `GameConfig.GrowthToNext` / `Feed` — vitesse d'évolution.
5. `RarityConfig` poids — rareté du chase (⚠️ afficher les odds si tu bouges).
6. `ProgressionConfig.Ascend` — puissance du prestige.
7. Récompenses `ProgressionConfig.DawnGift` / `QuestPool` — revenu quotidien garanti.

## Rappel monétisation

70/30 + DevEx → **263 R$ ≈ $1 net**. Pass à 199 R$ ≈ **$0.53**. C'est du **volume**.
Prix lus en **live** via `GetProductInfo` (regional pricing). Min 30 000 R$ pour cashout.
Philosophie : *monetize **with** the player* — identité, convenience, awe, temps. Jamais la peur/perte.
