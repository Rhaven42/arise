# ROADMAP.md — ARISE

> Une case par livrable. Avant chaque phase : plan court + validation. Après chaque phase : bilan (fait / comment tester / limites) puis cases cochées ici.
> Définition de « terminé » pour chaque phase : compile, se lance, `flutter analyze` et lint TS sans avertissement, tests verts, aucun TODO.

## Étape préalable
- [x] CLAUDE.md, docs/SPEC.md, docs/ANATOMY.md, docs/ROADMAP.md créés
- [x] Questions bloquantes répondues et documentation validée (décisions : SPEC.md §20)
- [x] Dépôt GitHub créé et relié à Claude

## Phase 0 — Fondations
- [x] Projet Flutter (Android + iOS) initialisé, identifiants d'application définis
- [x] Projet Firebase configuré + émulateurs — retiré en phase 1 (passage hors ligne)
- [x] Structure Clean Architecture (`core/`, `features/*/domain|data|presentation`, `functions/`, `assets/`, `test/` miroir)
- [x] Thème fantasy (couleurs, typographies médiévales sous licence libre, cadres pierre/bois)
- [x] Design system (boutons, cadres, fenêtre « Système », barres, badges) + page de démonstration
- [x] Navigation `go_router` + garde d'authentification
- [x] Riverpod + générateur configurés
- [x] Base locale Drift (schéma initial + migrations)
- [x] Configuration de jeu partagée (`game_config.dart` / `gameConfig.ts`) + **test de parité** — côté serveur retiré en phase 1
- [x] Localisation FR (ARB)
- [x] Lint strict Dart et TypeScript, zéro avertissement
- [x] Intégration continue (analyse, tests Flutter, tests Functions, parité, règles, lancement réel sur émulateur Android, APK de debug)

## Phase 1 — Accueil, questionnaire et sauvegarde (hors ligne)
- [x] Passage en 100 % hors ligne : retrait de Firebase et du serveur, doc mise à jour
- [x] Écran titre taverne
- [x] Questionnaire : objectif, niveau, équipement, 1 à 3 jours de repos, brouillon conservé
- [x] Consentement santé (révocable) et rappel de prudence
- [x] Profil enregistré dans la base locale (migration testée)
- [x] Navigation selon l'état du profil
- [x] Paramètres : export, import et effacement des données
- [x] Parcours complet testé sur émulateur Android

## Phase 2 — Exercices et planning
- [x] Catalogue des 27 exercices de référence conforme à ANATOMY.md, vérifié par un test
- [x] Catalogue complété à 80 exercices (lot 1 validé le 05/11/2026, lots 2 à 6 validés le 11/11/2026 ; 61 mouvements animés)
- [x] `ExerciseAnimationPlayer` + animations 2D de substitution (24 mouvements, muscles colorés)
- [x] Démonstration des exercices par photos d'un athlète (free-exercise-db, domaine public ; mannequin 2D pour les exercices sans photo) — remplace le personnage 3D
- [x] Retour au mannequin 2D, mouvements vérifiés et dédiés à chaque variante, nouveau rendu (12/11/2026)
- [x] Lot 7 publié : 95 exercices, 87 mouvements (02/12/2026)
- [x] Lot 8 publié : 13 exercices pour les muscles peu sollicités (adducteurs, moyen fessier, soléaire, avant-bras, trapèzes, coiffe des rotateurs, obliques, cou) — 108 exercices, 99 mouvements (05/12/2026)
- [x] Clamshell et abductions à quatre pattes corrigés d'après des sources de référence : jambes en perspective (raccourci des cuisses), genoux à 90°, pieds joints, genou levé jusqu'à hauteur de hanche (05/12/2026)
- [x] Mode admin (versions de test) : réglages de progression et retouche en direct de la pose des coiffures, enregistrée puis exportable (05/12/2026)
- [x] Vidéos récompensées facultatives (identifiants de test AdMob, consentement RGPD) à 7 moments clés, plafonnées (05/12/2026)
- [x] Achat unique « Héros Soutien » : bonus sans vidéo, tenue exclusive, restauration (05/12/2026)
- [x] Packs cosmétiques : 3 packs de 3 tenues teintes, achat et restauration (05/12/2026)
- [ ] Comptes AdMob et Play Console, vrais identifiants
- [x] Mannequin épuré : retrait de la pose opposée, de la trajectoire et des halos, buste plus large, mains plus fines, cadre plus serré (02/12/2026)
- [x] Démonstration : matériel en main (haltères, barre, kettlebell, élastique, corde), muscles secondaires rayés, phase de la répétition (descente / montée, respiration), cadre 4:3 (04/12/2026)
- [x] Mannequin vu de face : épaules par-dessus les deux bras, short vu de face (ceinture, couture), jambes symétriques ; mains sur les hanches corrigées pour les cercles de hanches ; revue visuelle des 87 mouvements (04/12/2026)
- [x] Mannequin redessiné : silhouette galbée et modelée, muscles travaillés en halo pulsé, trajectoire du membre le plus mobile avec flèche de sens, pose opposée discrète (02/12/2026)
- [x] Mannequin épuré : retrait de la pose opposée, de la trajectoire et des halos, buste plus large, mains plus fines, cadre plus serré (02/12/2026)
- [x] Démonstration : matériel en main (haltères, barre, kettlebell, élastique, corde), muscles secondaires rayés, phase de la répétition (descente / montée, respiration), cadre 4:3 (04/12/2026)
- [x] Mannequin vu de face : épaules par-dessus les deux bras, short vu de face (ceinture, couture), jambes symétriques ; mains sur les hanches corrigées pour les cercles de hanches ; revue visuelle des 87 mouvements (04/12/2026)
- [x] Silhouettes SVG face et dos (33 zones), motifs + libellés pour les daltoniens
- [x] Fiche exercice (consignes, erreurs fréquentes, muscles, animation en boucle)
- [x] Exercices personnalisés avec sélection des muscles sur la silhouette
- [x] Éditeur de programmes (musculation, Tabata/HIIT/circuit, cardio, mobilité)
- [x] Planning hebdomadaire glisser-déposer, séances récurrentes, jours de repos
- [x] Rappels (notifications locales)
- [x] Base locale v3 (migration testée) et sauvegarde v2 (v1 toujours lisible)
- [x] Parcours sur émulateur : exercice, programme et planning

## Phase 3 — Lecteur de séance
- [x] Lecteur : minuteur visuel et sonore, voix optionnelle, animation synchronisée, compteur de séries
- [x] Saisie de l'intensité ressentie + avertissement douleur/fatigue
- [x] Enregistrement des séances dans la base locale (base v4, sauvegarde v3)
- [x] Récapitulatif (XP gagnée, muscles travaillés) — XP provisoire, plafond de 120 min appliqué
- [x] Parcours sur émulateur : lancement depuis le planning et arrêt de prudence

## Phase 4 — Moteur de progression
- [x] Calcul de l'XP par séance (bonus de série, malus de pénalité, plafond 120 min)
- [x] Niveaux, points de stat, cristaux par niveau
- [x] Rangs avec blocage au dernier niveau sans boss
- [x] Stats automatiques et répartition des points libres
- [x] Séries de jours, jours de repos, coffres 7/30/100/365
- [x] Boucliers, Zone de Pénalité, quête de pénalité (version simple : terminer une séance)
- [x] Mode maladie / blessure (≤ 14 jours)
- [x] Bascule quotidienne à l'ouverture, jours manqués inclus
- [x] Tests : changements d'heure, jours manqués multiples, boucliers, maladie, base v5 et sauvegarde v4
- [x] Fenêtre du Système (tableau de bord)

## Phase 5 — Analyse musculaire
- [x] Silhouettes SVG face et dos (33 zones identifiées)
- [x] Coloration post-exercice (principaux / secondaires)
- [x] Agrégats par période (jour, semaine, mois, année)
- [x] Seuils configurables + motifs + libellés (accessibilité daltonisme)
- [x] Indicateur de souplesse séparé
- [x] Suggestions basées sur le référentiel
- [x] Alertes poussée/tirage et avant/arrière

## Phase 6A — Créateur de personnage (livré)
- [x] Interface `CharacterRenderer` + rendu 3D hors ligne (three.js embarqué, modèles `.glb`)
- [x] Créateur à menus déroulants (race Humain/Elfe/Orque, sexe, coiffure, couleur de peau, couleur des cheveux) mettant à jour la fiche JSON avec rendu en direct
- [x] Six corps de substitution distincts (3 races × 2 sexes, homme et femme sur des maillages différents)
- [x] Curseurs corpulence et musculature (libellés bienveillants, différents par sexe) et taille
- [x] Tenue de départ et coiffures qui suivent la morphologie (mêmes formes que le corps)
- [x] Aléatoire, réinitialiser, annuler / rétablir (20 actions)
- [x] Nom : longueur + filtre anti-insultes ; brouillon local ; base v6, sauvegarde v5
- [x] Monnaie bronze / argent / or (gains selon la difficulté, niveaux, coffres) ; cristaux convertis
- [x] Parcours sur émulateur avec le vrai rendu 3D

## Phase 6B — Créateur avancé (livré)
- [x] Morphotype, posture, 12 préréglages par sexe
- [x] Écrans visage, yeux, sourcils, barbe, maquillage
- [x] Coiffures : catégories, favoris (verrouillage livré avec la boutique, phase 7)
- [x] Scène : 4 poses, 3 éclairages, capture, avant / après
- [x] `docs/ASSETS.md` complété (squelette, poses, équipements de la boutique)

## Phase 7 — Boutique et inventaire (livré)
- [x] Boutique (catégories, raretés, essayage)
- [x] Achat en pièces (bronze, argent, or)
- [x] Inventaire et équipement par emplacement
- [x] Teinture
- [x] Coupes de cheveux verrouillées

## Phase 8A — Quête quotidienne et épreuves de rang (livré)
- [x] Quête quotidienne générée par le moteur de jeu (catalogue validé, équipement, niveau), progression automatique, récompense et validation du jour
- [x] Quête de pénalité (moitié de la quête du jour)
- [x] Épreuves de rang (force, endurance, agilité), conditions d'accès, délai de 48 h
- [x] Récompenses de boss (rang, titre, objet exclusif teinté, fenêtre de victoire animée)
- [x] Base v8 et sauvegarde v7 (v6 toujours lisible), migration testée
- [x] Parcours sur émulateur : quête du jour et page d'épreuve

## Phase 8B — Quêtes hebdomadaires, donjons, classes (livré)
- [x] Quêtes hebdomadaires et d'événement
- [x] Donjons hebdomadaires (trois salles, une par jour, butin cosmétique)
- [x] Classes (choix au rang C, changement mensuel, bonus d'XP)
- [x] Sauvegarde v8 (v7 toujours lisible)

## Phase 9 — Hauts faits, titres, auras, Ombres
- [x] 60 hauts faits (7 catégories, dont secrets) — 63 hauts faits, SPEC §34
- [x] Titres équipables
- [x] Auras cosmétiques
- [x] Ombres (extraction rang B+, bonus passif, limites 5/7)

## Phase 10 — ~~Coach caméra~~ (retiré du MVP, SPEC §21)

## Ajouts du 12/11/2026
- [x] Nom « Hero Protocol », logo, icône et écran de lancement
- [x] Écran des statistiques dans la barre d'action
- [x] Comptes locaux (plusieurs joueurs, code PIN facultatif)

## Phase 11 — Santé (13/11/2026)
- [x] Health Connect / HealthKit en lecture seule
- [x] Conversion plafonnée en Endurance / Vitalité
- [x] Bonus sommeil ≥ 7 h
- [x] Saisie manuelle de l'hydratation

## Héros en pixel art (19/11/2026)
- [x] 10 races × 2 sexes générées avec SpriteCook, calques assemblés dans l'appli
- [x] Création : peau, 10 coiffures par sexe, 6 barbes, couleurs
- [x] Boutique : 38 tenues sur 5 gabarits et 20 armes ; anciennes pièces converties
- [x] Pièces séparées (20) : haut, bas, chaussures, gants, combinables et teignables
- [x] 17 coiffures par sexe, 10 barbes ; coiffures masquées selon la race
- [x] Coiffures dessinées sur la tête de l'orc, du gnome, du gobelin et du minotaure (hommes et femmes)
- [x] Retrait de la 3D (modèles, tenues, visualiseur, vidéos)
- [x] Interface allégée (22/11/2026) : accueil épuré (héros, barre de stats, quête du jour, série, raccourcis), boutique et sac en grilles de vignettes avec fiche au toucher, quêtes en cartes compactes
- [x] Armes tenues en main (main devant la poignée, armes courtes lame vers le bas) ; menton intact sous les tenues
- [x] Mannequins des exercices vérifiés sur tout le cycle (outil et test automatique)
- [x] Tenues sombres (5) et nouvelles armes (arcs, mousquet, lance, baguette, faux, lame et dague sombres)
- [x] Tenues pirate, viking et mage royal débloquées par les hauts faits de zone (remplacé par les univers)
- [x] Pièces séparées sans peau ajoutée ; barbes dessinées sur le visage de chaque race (nain, gnome, gobelin, minotaure, orc)

## Univers (25/11/2026)
- [x] Haut fait d'appel sur 60 jours pour Magie, Viking et Pirate
- [x] Ambiance par univers : palette, police des titres, musiques, noms des stats, de l'XP et de la monnaie
- [x] Écran « Univers » (choix, verrou, avancement)
- [x] Tenues, pièces et armes rangées par univers et matière ; filtres de la boutique et du sac
- [x] Vignettes des tenues et pièces tirées des images générées ; barbes recalées sur le visage
- [x] Pièces séparées retirées : seules restent les tenues complètes et les armes
- [x] Nouvelles tenues par univers et matière : 10 tenues le 26/11/2026 (4 Pirate, 2 Viking, 2 Magie, 2 Médiéval rigolotes)
- [ ] Retirer `ARISE_UNLOCK_WORLDS` de l'APK de la CI une fois les univers vérifiés
- [x] Musiques Pirate (ouverture, Système, boutique)
- [ ] Musiques Viking manquantes (ouverture, boutique, level up) et jingle Pirate

## Phase 12 — Finitions et publication
- [x] Sons et ambiance (musiques et jingle fournis par la propriétaire du projet, 11/11/2026)
- [ ] Performances (profilage, temps de démarrage)
- [ ] Audit d'accessibilité
- [ ] Audit de confidentialité (aucune donnée ne quitte le téléphone sans action de l'utilisateur)
- [ ] Textes du store et politique de confidentialité
- [ ] Builds de publication Android et iOS
- [ ] Relecture du référentiel anatomique par un coach diplômé ou un kinésithérapeute
