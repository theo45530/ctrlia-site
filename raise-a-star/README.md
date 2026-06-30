# RAISE A STAR 🌟 — MVP (Roblox / Luau)

Code de départ jouable pour la boucle core du GDD : **hatch → Light Tide (idle/offline) → feed/grow → Starbloom → île qui se transforme → boutique**. Tout est construit en code (UI comprise) : aucune construction manuelle de GUI dans Studio n'est requise pour tester.

---

## 1. Structure

```
raise-a-star/
├── default.project.json          # mapping Rojo
└── src/
    ├── shared/                    → ReplicatedStorage.Shared (ModuleScripts)
    │   ├── Config/
    │   │   ├── GameConfig.lua     # tous les tunables (tide, growth, feed, hatch…)
    │   │   ├── RarityConfig.lua   # tiers, poids de hatch, couleurs de glow
    │   │   ├── MutationConfig.lua # mutations (Frost/Golden/Glitched/Galaxy) + odds
    │   │   ├── LumiConfig.lua     # espèces de Lumi + lignes d'évolution
    │   │   └── ShopConfig.lua     # game passes & dev products (⚠️ mettre les vrais IDs)
    │   ├── Remotes.lua            # surface réseau (RemoteEvents/Functions)
    │   └── Util.lua               # helpers purs (weighted pick, abbrev…)
    │
    ├── server/                    → ServerScriptService.Server (Script + modules)
    │   ├── init.server.lua        # bootstrap : crée les remotes, démarre les services
    │   ├── PlayerDataService.lua  # DataStore, schéma profil, autosave, BindToClose
    │   ├── LumiMath.lua           # tide & radiance (source de vérité partagée)
    │   ├── StardustService.lua    # Light Tide (online tick + offline cap 8h)
    │   ├── HatchService.lua       # RNG rareté + mutation, pity sur le 10-pack
    │   ├── EvolutionService.lua   # feed → grow → déclenche le Starbloom
    │   ├── IslandService.lua      # calcule le tier visuel de l'île
    │   └── MonetizationService.lua# ProcessReceipt idempotent + GetProductInfo + passes
    │
    └── client/                    → StarterPlayer.StarterPlayerScripts.Client (LocalScript + modules)
        ├── init.client.lua        # bootstrap client + écoute des events
        ├── ClientState.lua        # miroir local du profil + signal de changement
        ├── UI.lua                 # HUD (Stardust, Collect, Hatch, Feed, Shop) construit en code
        ├── Starbloom.lua          # LA cinématique de révélation (scalée par rareté)
        └── IslandVisual.lua       # applique l'ambiance/lighting par tier
```

---

## 2. Importer dans Roblox Studio

### Option A — Rojo (recommandé)
1. Installe [Rojo](https://rojo.space/) (plugin Studio + CLI, ou l'extension VS Code).
2. Dans ce dossier : `rojo serve`
3. Dans Studio : ouvre le plugin Rojo → **Connect**. L'arbre se synchronise tout seul.

### Option B — copier-coller manuel
Recrée l'arborescence dans Studio en respectant le mapping ci-dessus :
- `src/shared/*` → un dossier **Shared** dans **ReplicatedStorage** (chaque `.lua` = ModuleScript, garde la sous-arbo `Config`).
- `src/server/init.server.lua` → un **Script** nommé `Server` dans **ServerScriptService** ; les autres `.lua` du dossier = ModuleScripts **enfants** de ce Script.
- `src/client/init.client.lua` → un **LocalScript** nommé `Client` dans **StarterPlayer › StarterPlayerScripts** ; les autres `.lua` = ModuleScripts **enfants**.

> Le découpage `init.server.lua` / `init.client.lua` suit la convention Rojo : le dossier devient le Script, les fichiers voisins deviennent ses enfants.

---

## 3. Tester la boucle (F5 dans Studio)

1. **Active l'API DataStore** : Game Settings → Security → *Enable Studio Access to API Services* (sinon les saves échouent en Studio, mais le jeu tourne quand même avec un profil volatile).
2. Lance une session. Tu démarres avec **200 Stardust** + un **Twinkle** commun (équipé).
3. Regarde **🌊 Collect Tide** monter → clique pour encaisser (c'est le Light Tide).
4. **🍬 Feed** ton Lumi (25 Stardust / feed, +20 growth). À 100 de growth → **Starbloom** + l'île change de tier.
5. **🥚 Hatch** (150 Stardust) → nouveau Lumi avec rareté + mutation aléatoires.
6. Quitte et reviens → tu reçois la récolte **offline** (capée 8h).
7. **🛒 Shop** → les passes/produits s'affichent (prix « setup » tant que les IDs ne sont pas renseignés).

---

## 4. Brancher la monétisation (avant de publier)

Dans `src/shared/Config/ShopConfig.lua`, remplace chaque `id = 0` par le vrai **Game Pass ID** / **Developer Product ID** créé depuis le Creator Dashboard.
- Les prix sont lus **en live** via `GetProductInfo` → le regional pricing s'applique automatiquement. Le `refRobux` n'est qu'une référence de design.
- `ProcessReceipt` est **idempotent** : le `PurchaseId` est persisté dans le profil et n'est confirmé qu'après une sauvegarde réussie → aucun double-grant, aucune monnaie perdue sur un retry.

---

## 5. Garde-fous déjà en place (cf. GDD / de-risk EU)

- **Odds transparentes** : tout est dans `RarityConfig` / `MutationConfig`, prêt à afficher dans l'UI.
- **Pity** : un hatch de 10 garantit au moins un Rare+ (`GameConfig.Hatch.PityHatchCount`).
- **Pas de mécanique de perte/punition** : on récompense l'awe (Starbloom), jamais l'anxiété.
- **Multiplicateurs « avec » le joueur** : ×2 Stardust, VIP, Lucky Hatch — du temps/identité, pas de la puissance sur autrui.

---

## 6. Prochaines vagues (LiveOps, post-MVP)

Biomes additionnels & chemins d'évolution divergents · trading · Ascend/prestige · events saisonniers (Dream Storms) · Featured Dream + leaderboards · Daily Dreams & Dawn Gift (streaks qui adoucissent) · Photo Mode + watermark · creator program.

> Le code est structuré pour ça : `LumiConfig` accueille de nouvelles espèces/biomes, `GameConfig` centralise les tunables, et chaque système est un service isolé.
