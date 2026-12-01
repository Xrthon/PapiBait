# PapiBait

**Créateur :** Salomon Beaulieu

## Introduction

PapiBait est un jeu de plateforme 2D de type « rage bait » qui se déroule dans une pyramide égyptienne. Le joueur doit atteindre la porte de sortie de chaque niveau en évitant des pièges imprévisibles : roches lancées, scies, nuées d'insectes. Le jeu chronomètre chaque partie, compte les morts et conserve les meilleurs résultats dans un tableau des records.

## Concepts utilisés

- [Essaimage (boids) : la nuée d'insectes](#essaimage-boids--la-nuée-dinsectes)
- [Lancer de la roche synchronisé au balancement](#lancer-de-la-roche-synchronisé-au-balancement)
- [Shader de Game Over](#shader-de-game-over)

### Essaimage (boids) : la nuée d'insectes

**Description :**
Dans le niveau 2, quand le joueur passe devant une jarre, elle se brise et libère une nuée de 28 sauterelles qui le pourchassent. Chaque insecte est un agent autonome dont la vitesse est corrigée à chaque image par la somme pondérée de cinq forces, calculées à la main sans librairie ni nœud de physique :

- **Séparation** : s'éloigner des voisins situés à moins de 26 px, avec une force plus grande quand ils sont proches.
- **Alignement** : suivre la vitesse moyenne des voisins situés à moins de 70 px.
- **Cohésion** : se diriger vers le centre de ces voisins.
- **Poursuite** : se diriger vers le joueur tant qu'il est vivant.
- **Évitement des murs** : un point de sonde est placé 36 px devant l'insecte. Si ce point tombe dans une tuile solide (`get_cell_source_id` différent de -1), une force repousse l'insecte.

Chaque force suit la formule de pilotage de Reynolds : `force = vitesse_désirée - vitesse_actuelle`. La somme est limitée à une force maximale de 520, puis la vitesse est limitée à 185 px/s. Ces limites donnent l'effet d'inertie : la nuée tourne en arc au lieu de changer de direction d'un coup. Le joueur meurt si un insecte arrive à moins de 14 px de lui. Les poids (1,6 / 0,8 / 0,7 / 1,3 / 2,5) sont exposés dans l'inspecteur pour ajuster la difficulté.

Emplacement : `src/Scripts/Trap/insect_swarm.gd` (`_flock_force`, `_seek`, `_wall_force`), déclenché par `src/Scripts/Trap/insect_jar_trap.gd`.

**Source :**
[Boids, Craig Reynolds](https://www.red3d.com/cwr/boids/) · [The Nature of Code, chapitre 5 : Autonomous Agents](https://natureofcode.com/autonomous-agents/) · Notes de cours sur l'algorithme d'essaimage.

**Illustration (Claude) :**

![Forces appliquées à un insecte de la nuée](images/essaimage.png)

---

### Shader de Game Over

**Description :**
Quand le joueur meurt, l'écran ne coupe pas brutalement vers le menu de Game Over : un shader transforme d'abord l'image du jeu en rouge, puis en noir. Le shader est appliqué à un `ColorRect` qui couvre tout l'écran, sur un `CanvasLayer` au-dessus du niveau. Il lit l'image déjà rendue avec `hint_screen_texture`, puis recalcule la couleur de chaque pixel en trois étapes :

1. **Teinte rouge** : on calcule la luminance du pixel (`0,299 R + 0,587 G + 0,114 B`), puis on la multiplie par la couleur rouge. Le pixel garde ainsi sa clarté d'origine : les torches restent plus lumineuses que les murs.
2. **Vignette** : la distance entre le pixel et le centre de l'écran assombrit progressivement les bords en rouge foncé (`smoothstep(0,3 ; 0,85 ; distance)`), ce qui attire le regard au centre.
3. **Fondu au noir** : la couleur finale est mélangée avec du noir.

Les étapes sont contrôlées par deux uniforms, `intensity` (teinte et vignette) et `darkness` (noir), que le composant `DeathEffectComponent` anime avec un `Tween` : 0,6 s de fondu rouge, 0,8 s de maintien, puis 0,7 s de fondu au noir. À la fin, le signal `death_transition_finished` du `GameManager` charge la scène Game Over, d'où le joueur peut recommencer le niveau en cours. Le composant écoute le signal `died` du `HealthComponent` : n'importe quel piège qui tue le joueur déclenche le même effet sans connaître le shader.

Emplacement : `src/Ressources/Shaders/death_red.gdshader`, `src/Scripts/Components/death_effect_component.gd` et `src/Scripts/Menu/game_over.gd`.

**Source :**
[Documentation Godot : Screen-reading shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/screen-reading_shaders.html) · [The Book of Shaders : Shaping functions](https://thebookofshaders.com/05/).

**Illustration (Claude):**

![Étapes du shader de Game Over](images/shader_game_over.png)
