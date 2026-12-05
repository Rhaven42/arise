# ANATOMY.md — Référentiel anatomique ARISE

> **Source unique de vérité.** Aucune correspondance muscle ↔ exercice ne doit exister dans le code ou les catalogues si elle n'est pas écrite ici.
>
> ⚠️ **Relecture obligatoire** : ce référentiel doit être relu et validé par un **coach diplômé ou un kinésithérapeute** avant toute publication de l'application. Tout ajout ou modification doit également être relu avant publication.

## 1. Identifiants des muscles

Les identifiants (colonne `id`) sont utilisés partout : catalogues d'exercices, zones des SVG, agrégats serveur. Ils ne changent jamais une fois publiés.

### 1.1 Muscles visibles de face (`front`)
| id | Nom affiché | Remarque |
|---|---|---|
| `sternocleidomastoid` | Sterno-cléido-mastoïdien | |
| `pectoralis_upper` | Grand pectoral — partie haute | « pectoraux hauts » |
| `pectoralis_mid_lower` | Grand pectoral — partie moyenne-basse | « pectoraux moyens-bas » |
| `deltoid_anterior` | Deltoïde antérieur | |
| `deltoid_lateral` | Deltoïde latéral | |
| `biceps_brachii` | Biceps brachial | |
| `brachialis` | Brachial | |
| `forearm_flexors` | Fléchisseurs de l'avant-bras | |
| `brachioradialis` | Brachio-radial | |
| `rectus_abdominis` | Grand droit de l'abdomen | |
| `obliques` | Obliques | |
| `transversus_abdominis` | Transverse | Muscle profond, affiché avec les abdominaux |
| `serratus_anterior` | Dentelé antérieur | |
| `hip_flexors` | Fléchisseurs de la hanche (ilio-psoas) | |
| `adductors` | Adducteurs | |
| `abductors` | Abducteurs (tenseur du fascia lata) | |
| `quadriceps` | Quadriceps | |
| `tibialis_anterior` | Tibial antérieur | |

### 1.2 Muscles visibles de dos (`back`)
| id | Nom affiché |
|---|---|
| `trapezius_upper` | Trapèze supérieur |
| `trapezius_mid_lower` | Trapèze moyen-inférieur |
| `rhomboids` | Rhomboïdes |
| `latissimus_dorsi` | Grand dorsal |
| `teres_major` | Grand rond |
| `deltoid_posterior` | Deltoïde postérieur |
| `rotator_cuff` | Coiffe des rotateurs |
| `triceps_brachii` | Triceps brachial |
| `forearm_extensors` | Extenseurs de l'avant-bras |
| `erector_spinae` | Érecteurs du rachis |
| `gluteus_maximus` | Grand fessier |
| `gluteus_medius` | Moyen fessier |
| `hamstrings` | Ischio-jambiers |
| `gastrocnemius` | Gastrocnémien |
| `soleus` | Soléaire |

Total : **33 zones** (18 face, 15 dos). Chaque SVG contient exactement une zone `id="<muscle_id>"` par muscle de sa vue (zones symétriques gauche/droite regroupées dans un même groupe `<g id="...">`).

## 2. Mapping des exercices de référence

Format : **principaux** (P) puis **secondaires** (S). « Faiblement » est conservé tel quel et devra être traduit en coefficient uniquement après validation (voir question ouverte dans la ROADMAP).

| Exercice (`id`) | Principaux | Secondaires |
|---|---|---|
| Pompes (`push_up`) | pectoralis_mid_lower, deltoid_anterior, triceps_brachii | pectoralis_upper, serratus_anterior, rectus_abdominis, transversus_abdominis |
| Pompes déclinées (`decline_push_up`) | pectoralis_upper, deltoid_anterior, triceps_brachii | pectoralis_mid_lower, serratus_anterior |
| Pompes diamant (`diamond_push_up`) | triceps_brachii, pectoralis_mid_lower | deltoid_anterior |
| Dips (`dips`) | triceps_brachii, pectoralis_mid_lower, deltoid_anterior | trapezius_mid_lower, rhomboids |
| Tractions en pronation (`pull_up_pronated`) | latissimus_dorsi, teres_major, biceps_brachii, brachialis | rhomboids, trapezius_mid_lower, deltoid_posterior, brachioradialis, forearm_flexors |
| Rowing (`row`) | latissimus_dorsi, rhomboids, trapezius_mid_lower, deltoid_posterior | biceps_brachii, brachialis, erector_spinae |
| Développé militaire (`overhead_press`) | deltoid_anterior, deltoid_lateral, triceps_brachii | trapezius_upper, serratus_anterior |
| Élévations latérales (`lateral_raise`) | deltoid_lateral | trapezius_upper, deltoid_anterior |
| Curl biceps (`biceps_curl`) | biceps_brachii, brachialis | brachioradialis |
| Squat (`squat`) | quadriceps, gluteus_maximus | adductors, erector_spinae, soleus, hamstrings (faiblement) |
| Fentes (`lunge`) | quadriceps, gluteus_maximus | gluteus_medius, adductors, hamstrings |
| Soulevé de terre roumain (`romanian_deadlift`) | hamstrings, gluteus_maximus | erector_spinae, adductors, forearm_flexors |
| Hip thrust (`hip_thrust`) | gluteus_maximus | hamstrings, gluteus_medius |
| Pont fessier (`glute_bridge`) | gluteus_maximus | hamstrings, gluteus_medius |
| Mollets debout (`standing_calf_raise`) | gastrocnemius, soleus | — |
| Planche (`plank`) | rectus_abdominis, transversus_abdominis | obliques, serratus_anterior, deltoid_anterior, gluteus_maximus |
| Planche latérale (`side_plank`) | obliques, transversus_abdominis | gluteus_medius |
| Crunch (`crunch`) | rectus_abdominis | obliques |
| Relevés de jambes (`leg_raise`) | hip_flexors, rectus_abdominis | obliques |
| Superman (`superman`) | erector_spinae | gluteus_maximus, hamstrings, trapezius_mid_lower |
| Burpees (`burpee`) | quadriceps, gluteus_maximus, pectoralis_mid_lower | deltoid_anterior, triceps_brachii, rectus_abdominis, gastrocnemius |
| Jumping jacks (`jumping_jack`) | gastrocnemius, soleus, abductors, gluteus_medius | deltoid_lateral, adductors |
| Mountain climbers (`mountain_climber`) | rectus_abdominis, hip_flexors | deltoid_anterior, quadriceps, obliques |
| Marche (`walking`) | quadriceps, hamstrings, gluteus_maximus, gastrocnemius, soleus, tibialis_anterior | — |
| Course (`running`) | quadriceps, hamstrings, gluteus_maximus, gastrocnemius, soleus, tibialis_anterior, hip_flexors | — |
| Vélo (`cycling`) | quadriceps, gluteus_maximus | hamstrings, gastrocnemius, soleus |
| Corde à sauter (`jump_rope`) | gastrocnemius, soleus | quadriceps, deltoid_lateral, forearm_flexors |
| Pompes inclinées, mains surélevées (`incline_push_up`) | pectoralis_mid_lower, deltoid_anterior, triceps_brachii | serratus_anterior, rectus_abdominis |
| Pompes piquées (`pike_push_up`) | deltoid_anterior, deltoid_lateral, triceps_brachii | trapezius_upper, pectoralis_upper, serratus_anterior |
| Tractions en supination (`chin_up`) | latissimus_dorsi, biceps_brachii, brachialis | teres_major, rhomboids, trapezius_mid_lower, forearm_flexors |
| Rowing inversé (`inverted_row`) | latissimus_dorsi, rhomboids, trapezius_mid_lower | deltoid_posterior, biceps_brachii, brachialis |
| Squat bulgare (`bulgarian_split_squat`) | quadriceps, gluteus_maximus | gluteus_medius, adductors, hamstrings |
| Squat sumo (`sumo_squat`) | quadriceps, gluteus_maximus, adductors | hamstrings, erector_spinae |
| Montées sur banc (`step_up`) | quadriceps, gluteus_maximus | gluteus_medius, hamstrings, gastrocnemius |
| Bird dog (`bird_dog`) | erector_spinae, gluteus_maximus | transversus_abdominis, obliques, deltoid_anterior |
| Crunch vélo (`bicycle_crunch`) | obliques, rectus_abdominis | hip_flexors |
| Curl marteau (`hammer_curl`) | brachialis, brachioradialis | biceps_brachii |
| Chat-vache (`cat_cow`) | erector_spinae, rectus_abdominis | obliques, trapezius_mid_lower |
| Posture de l'enfant (`child_pose`) | latissimus_dorsi, erector_spinae | gluteus_maximus, deltoid_posterior |
| Étirement des fléchisseurs de hanche (`hip_flexor_stretch`) | hip_flexors, quadriceps | rectus_abdominis |
| Étirement des ischio-jambiers (`hamstring_stretch`) | hamstrings | gastrocnemius, erector_spinae |
| Étirement des quadriceps debout (`quad_stretch`) | quadriceps | hip_flexors |
| Étirement des mollets au mur (`calf_stretch`) | gastrocnemius, soleus | — |
| Étirement des pectoraux contre un mur (`chest_stretch`) | pectoralis_mid_lower, pectoralis_upper | deltoid_anterior, biceps_brachii |
| Étirement de l'épaule, bras croisé (`shoulder_stretch`) | deltoid_posterior, rotator_cuff | trapezius_mid_lower, rhomboids |
| Cobra (`cobra_stretch`) | rectus_abdominis, hip_flexors | pectoralis_mid_lower |
| Fente avec rotation (`lunge_twist_stretch`) | hip_flexors, hamstrings, obliques | gluteus_maximus, adductors |
| Papillon (`butterfly_stretch`) | adductors | hip_flexors |
| Pigeon (`pigeon_stretch`) | gluteus_maximus, gluteus_medius | hip_flexors |
| Rotation thoracique à quatre pattes (`thoracic_rotation`) | obliques, erector_spinae | rhomboids, trapezius_mid_lower |
| Chien tête en bas (`downward_dog`) | hamstrings, gastrocnemius, latissimus_dorsi | deltoid_anterior, erector_spinae |
| Mobilité de la nuque (`neck_mobility`) | sternocleidomastoid, trapezius_upper | — |
| Cercles de bras (`arm_circles`) | deltoid_anterior, deltoid_lateral, deltoid_posterior | rotator_cuff, trapezius_upper |
| Cercles de hanches (`hip_circles`) | hip_flexors, gluteus_medius | obliques, adductors |
| Squat profond tenu (`deep_squat_hold`) | adductors, quadriceps | gluteus_maximus, soleus, erector_spinae |
| Pompes sur les genoux (`knee_push_up`) | pectoralis_mid_lower, deltoid_anterior, triceps_brachii | pectoralis_upper, serratus_anterior |
| Pompes larges (`wide_push_up`) | pectoralis_mid_lower, pectoralis_upper | deltoid_anterior, triceps_brachii |
| Dips sur banc (`bench_dips`) | triceps_brachii | deltoid_anterior, pectoralis_mid_lower |
| Planche avec touches d'épaule (`plank_shoulder_taps`) | rectus_abdominis, transversus_abdominis, obliques | deltoid_anterior, serratus_anterior |
| Rotations russes (`russian_twist`) | obliques | rectus_abdominis, hip_flexors |
| Dead bug (`dead_bug`) | transversus_abdominis, rectus_abdominis | hip_flexors, obliques |
| Hollow hold (`hollow_hold`) | rectus_abdominis, transversus_abdominis | hip_flexors |
| Battements de jambes (`flutter_kicks`) | hip_flexors, rectus_abdominis | quadriceps |
| Chaise contre le mur (`wall_sit`) | quadriceps | gluteus_maximus, adductors |
| Fentes arrière (`reverse_lunge`) | quadriceps, gluteus_maximus | hamstrings, gluteus_medius, adductors |
| Fentes latérales (`side_lunge`) | adductors, quadriceps, gluteus_maximus | gluteus_medius, hamstrings |
| Pont fessier sur une jambe (`single_leg_glute_bridge`) | gluteus_maximus | hamstrings, gluteus_medius, erector_spinae |
| Ruades à quatre pattes (`donkey_kick`) | gluteus_maximus | hamstrings, erector_spinae |
| Abductions à quatre pattes (`fire_hydrant`) | gluteus_medius, abductors | gluteus_maximus |
| Squats sautés (`squat_jump`) | quadriceps, gluteus_maximus | gastrocnemius, soleus, hamstrings |
| Montées de genoux (`high_knees`) | hip_flexors, quadriceps | gastrocnemius, soleus, rectus_abdominis |
| Talons-fesses (`butt_kicks`) | hamstrings | quadriceps, gastrocnemius |
| Sauts du patineur (`skater_jump`) | gluteus_medius, quadriceps | adductors, gastrocnemius, gluteus_maximus |
| Shadow boxing (`shadow_boxing`) | deltoid_anterior, obliques | triceps_brachii, serratus_anterior, gastrocnemius |
| Oiseau, élévations postérieures (`reverse_fly`) | deltoid_posterior, rhomboids | trapezius_mid_lower, rotator_cuff |
| Squat gobelet (`goblet_squat`) | quadriceps, gluteus_maximus | adductors, erector_spinae, rectus_abdominis |
| Kettlebell swing (`kettlebell_swing`) | gluteus_maximus, hamstrings | erector_spinae, deltoid_anterior, forearm_flexors |
| Haussements d'épaules (`shrug`) | trapezius_upper | forearm_flexors |
| Extension des triceps au-dessus de la tête (`triceps_extension`) | triceps_brachii | — |
| Écartés à l'élastique (`band_pull_apart`) | deltoid_posterior, rhomboids, trapezius_mid_lower | rotator_cuff |
| Fentes sautées (`jump_lunge`) | quadriceps, gluteus_maximus | hamstrings, gastrocnemius, soleus, adductors |
| Fentes marchées (`walking_lunge`) | quadriceps, gluteus_maximus | hamstrings, adductors, gluteus_medius |
| Planche commando (`plank_up_down`) | triceps_brachii, rectus_abdominis, transversus_abdominis | deltoid_anterior, pectoralis_mid_lower, obliques |
| Pompes archer (`archer_push_up`) | pectoralis_mid_lower, triceps_brachii, deltoid_anterior | serratus_anterior, transversus_abdominis |
| Élévations frontales (`front_raise`) | deltoid_anterior | pectoralis_upper, trapezius_upper |
| Soulevé de terre (`deadlift`) | gluteus_maximus, hamstrings, erector_spinae | quadriceps, trapezius_upper, forearm_flexors |
| Rowing un bras (`one_arm_row`) | latissimus_dorsi, rhomboids | biceps_brachii, deltoid_posterior, trapezius_mid_lower |
| Développé au sol (`floor_press`) | pectoralis_mid_lower, triceps_brachii | deltoid_anterior |
| Good morning (`good_morning`) | hamstrings, erector_spinae | gluteus_maximus |
| Crunch inversé (`reverse_crunch`) | rectus_abdominis | obliques, hip_flexors |
| Élévations de jambe latérales (`side_lying_leg_raise`) | gluteus_medius, abductors | gluteus_maximus |
| Relevés de pointes de pieds (`tibialis_raise`) | tibialis_anterior | — |
| Marche de l'ours (`bear_crawl`) | deltoid_anterior, transversus_abdominis, quadriceps | triceps_brachii, serratus_anterior, hip_flexors |
| Sauts en étoile (`star_jump`) | quadriceps, gluteus_maximus | gastrocnemius, soleus, deltoid_lateral |
| Étirement en figure 4 (`figure_four_stretch`) | gluteus_maximus | gluteus_medius |
| Planche de Copenhague (`copenhagen_plank`) | adductors, obliques | transversus_abdominis, gluteus_medius |
| Clamshell (`clamshell`) | gluteus_medius, abductors | gluteus_maximus |
| Marche latérale à l'élastique (`lateral_band_walk`) | gluteus_medius, abductors | gluteus_maximus, quadriceps |
| Mollets assis (`seated_calf_raise`) | soleus | gastrocnemius |
| Curl inversé (`reverse_curl`) | brachioradialis, forearm_extensors | biceps_brachii, brachialis |
| Suspension à la barre (`dead_hang`) | forearm_flexors | latissimus_dorsi, teres_major |
| Marche du fermier (`farmer_walk`) | forearm_flexors, trapezius_upper | transversus_abdominis, obliques, erector_spinae |
| Y-T-W penché (`ytw_raise`) | trapezius_mid_lower, rhomboids | deltoid_posterior, rotator_cuff |
| Face pull à l'élastique (`face_pull`) | deltoid_posterior, rhomboids, trapezius_mid_lower | rotator_cuff, biceps_brachii |
| Rotation externe à l'élastique (`band_external_rotation`) | rotator_cuff | deltoid_posterior |
| Bûcheron (`wood_chop`) | obliques | rectus_abdominis, transversus_abdominis, deltoid_anterior |
| Planche latérale avec descente de hanche (`side_plank_hip_dip`) | obliques | transversus_abdominis, gluteus_medius |
| Gainage de la nuque (`neck_isometrics`) | sternocleidomastoid | trapezius_upper |

108 exercices validés : les 27 exercices de référence (hip thrust et pont fessier comptés séparément), le lot 1 (10 exercices, validé par la propriétaire du projet le 05/11/2026), les lots 2 à 6 (43 exercices, validés le 11/11/2026), le lot 7 (15 exercices, ajoutés sur demande le 02/12/2026) et le lot 8 (13 exercices pour les muscles peu sollicités : adducteurs, moyen fessier, soléaire, avant-bras, trapèzes moyens et inférieurs, coiffe des rotateurs, obliques, cou ; ajoutés sur demande le 05/12/2026). Règle de volume du lot 7 : `cardio` pour les fentes sautées, les sauts en étoile et la marche de l'ours ; `mobility` pour l'étirement en figure 4 ; `strength` pour les autres. Règle de volume du lot 8 : `strength` pour les 13 exercices.

## 2 bis. Propositions à relire

Les lots 2 à 6 (43 exercices) ont été validés par la propriétaire du projet le 11/11/2026 et intégrés au §2. Règle de volume (§3) des exercices de mobilité (lots 2 et 3) : `mobility`, indicateur de souplesse séparé, jamais le volume de renforcement ; `cardio` pour montées de genoux, talons-fesses, sauts du patineur et shadow boxing ; `strength` pour les autres.

Aucun lot en attente.

## 3. Règles de conversion du volume

| Format | Règle |
|---|---|
| Musculation | Une **série effective** (intensité ressentie ≥ 6/10) = **1 point** par muscle principal et **0,5 point** par muscle secondaire. Une série d'intensité < 6 ne compte pas dans le volume. |
| Cardio | **10 minutes = 1 point** pour chaque muscle principal, **plafond de 3 points par séance** et par muscle. |
| Tabata / HIIT | **Un round de travail = 0,25 point** (répartition principaux/secondaires selon le mapping de l'exercice du round). |
| Mobilité / étirements | Alimentent un **indicateur de souplesse séparé** ; ne gonflent **jamais** le volume de renforcement. |

## 4. Seuils de la heatmap (configurables, valeurs par défaut)

Valeur mesurée : séries effectives **moyennes par semaine** sur la période (semaine, mois, année) ; en vue jour, séries effectives du jour.

| Niveau | Couleur | Semaine / mois / année | Vue jour | Motif (accessibilité) | Libellé |
|---|---|---|---|---|---|
| 0 | Gris | 0 | 0 | aucun | Pas du tout |
| 1 | Rouge | > 0 et < 4 | 1 | hachures diagonales | Pas assez |
| 2 | Orange | 4 à < 8 | 2 à 3 | points | Un peu |
| 3 | Vert clair | 8 à < 12 | 4 à 5 | lignes horizontales | Moyen |
| 4 | Vert vif | ≥ 12 | ≥ 6 | quadrillage | Très travaillé |

Motifs proposés à titre de valeur par défaut, à valider en phase 5.

## 5. Format obligatoire pour tout nouvel exercice
Tout exercice ajouté (catalogue officiel ou futur ajout) doit fournir :
```yaml
id: snake_case_unique
name: "Nom affiché"
type: reps | duration | distance
primaryMuscles: [muscle_id, ...]     # uniquement des id de la §1
secondaryMuscles: [muscle_id, ...]   # uniquement des id de la §1
volumeRule: strength | cardio | interval | mobility
reviewStatus: pending_review | validated   # validated = relu par coach diplômé / kiné
reviewedBy: "nom + qualification"          # requis si validated
```
Un exercice `pending_review` peut exister en développement mais **ne peut pas être publié**. L'utilisateur qui crée un exercice personnalisé choisit lui-même ses muscles sur la silhouette ; ces exercices restent privés et hors référentiel.

## 6. Groupes pour les alertes de déséquilibre

> ⚠️ **Statut : provisoire, à relire** (phase 5). Ces choix sont rangés dans `game_config.dart` (section `balance`) et peuvent changer sans toucher au code.

- **Avant / arrière** : somme des points des muscles de la vue `front` comparée à celle de la vue `back` (§1).
- **Poussée / tirage** : séries effectives d'exercices classés par mouvement, non par muscle.
  - Poussée : `push_up`, `decline_push_up`, `diamond_push_up`, `dips`, `overhead_press`.
  - Tirage : `pull_up_pronated`, `row`, `biceps_curl`.
  - Non classés (ni poussée ni tirage) : élévations latérales, jambes, gainage, cardio.
- **Seuil** : alerte au-delà d'un rapport de 1,5 pour 1, à partir de 4 points (ou séries) au total sur la période.
- **Tabata / HIIT** : un round vaut 0,25 point par muscle principal et 0,125 par muscle secondaire (moitié, comme en musculation).
- **« Faiblement »** (ischio-jambiers du squat) : compté comme un secondaire ordinaire tant qu'aucun coefficient n'est validé.
