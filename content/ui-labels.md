---
author: william
type: ui-text
status: approved (designer, 2026-11-23: as written, with French prices as "%d $" (Canadian order), "À venir", "Paramètres")
description: The game's player-facing UI labels (farm view, zooms, bottling summary, toast, Shop, Journal panel, welcome, Settings) as EN/FR translation rows, so the Settings language switch changes every label (0.3.1 item 7).
run: content/_runs/ui-labels/run-1/blackboard.md
---
# UI labels
**Sources:** `GDD.md` (Story Premise & Onboarding, Aesthetic & Tone, Child Safety, Glossary, §3 Progression Trees & Economy Balance), `game/specs/0.3.1-playtest-fixes.md` (items 1, 3, 7), `content/first-time-hint.md`, `content/course-ending-text.md`.

---

## 1. Outline / Text (English)

One row per label. English is exactly as the game shows it today. `%d` and `$%d` stay where the English has them; `$` and numbers are never translated. The two language names are never translated.

| key | where | en |
|---|---|---|
| farm_bees | farm view, hive count | Bees: %d |
| farm_hive_full | farm view, line when the hive is full | Hive full, production paused |
| farm_honey | farm view, honey held | Honey: %d / %d |
| farm_sell | farm view, Sell icon with its price | Sell $%d |
| farm_auto | farm view, auto-sell tag | Auto |
| journal_icon | farm view, Journal icon | Journal |
| tools_icon | zooms, Tools icon and its sheet title | Tools |
| farm_back | Back button (zooms) | Back |
| zoom_all_uncapped | first zoom, when the last cell opens | All cells uncapped! |
| summary_jars | bottling summary, jars made | Jars: %d |
| summary_jars_sold | bottling summary, jars sold | Jars sold: %d |
| summary_value | bottling summary, value line | Value per jar: $%d |
| summary_price | bottling summary, price line | Price per jar: $%d |
| summary_batch_total | bottling summary, batch line | Batch total: $%d |
| summary_total | bottling summary, total line | Total: $%d |
| summary_ok | bottling summary button | OK |
| toast_phase2 | toast when Phase 2 starts | Phase 2: your farm starts running itself |
| shop_title | Shop button and sheet title | Shop |
| shop_close | Shop sheet Close button | Close |
| shop_owned | row state, bought | Owned |
| shop_not_owned | row state, not bought | Not owned |
| shop_level | row level | Lv %d / %d |
| shop_needs_delivery | Auto-Sell row lock line | Needs Faster Delivery %d |
| shop_tab_bees | tab | Bees |
| shop_tab_hive | tab | Hive |
| shop_tab_habitat | tab | Habitat |
| shop_tab_research | tab | Research |
| shop_tab_refinery | tab | Refinery |
| shop_tab_machines | tab (0.4 item 13, placeholder) | Machines |
| shop_tab_sales | tab (0.4 item 13, placeholder) | Sales |
| shop_row_deepframe | Hive tab row (0.4 item 5) | Deep Frame |
| shop_desc_deep_frame | row description (placeholder) | Each frame holds more honey |
| shop_note_deep_frame | row note (placeholder) | +%d jar per frame |
| quick_note_deep_frame | QuickBuy note (placeholder) | +%d Jar per frame |
| shop_row_artisanal | Sales tab row (0.4 item 7) | Artisanal Branding |
| shop_desc_artisanal | row description (placeholder) | Each jar sells for more |
| shop_note_artisanal | row note (placeholder) | +$%.2f per jar |
| quick_note_artisanal | QuickBuy note (placeholder) | +$%.2f per Jar |
| shop_row_overflow | Hive tab row (0.4 item 9) | Overflow Storage |
| shop_desc_overflow_storage | row description (placeholder) | Extra frames wait while you are away |
| shop_note_overflow_storage | row note (placeholder) | +%d%% overflow buffer |
| quick_note_overflow_storage | QuickBuy note (placeholder; short so the bar stays on screen) | +%d%% Buffer |
| shop_row_longfork | Hive tab row (0.4 item 1) | Long Fork |
| shop_desc_long_fork | row description (placeholder) | One sweep uncaps the whole frame |
| shop_note_long_fork | row note (placeholder) | Uncaps a frame in one sweep |
| quick_note_long_fork | QuickBuy note (placeholder; short so the bar stays on screen) | One sweep |
| shop_needs_heated | Long Fork lock line | Needs Heated Fork %d |
| shop_row_motor | Machines tab row (0.4 item 2) | Motor |
| shop_desc_motor | row description (placeholder) | The centrifuge spins by itself |
| shop_note_motor | row note (placeholder) | Spins by itself |
| quick_note_motor | QuickBuy note (placeholder) | Spins by itself |
| shop_needs_gearing | motor lock line | Needs Centrifuge Gearing %d |
| shop_row_autoscraper | Machines tab row (0.4 item 3) | Auto-Scraper |
| shop_desc_auto_scraper | row description (placeholder) | A gantry uncaps full frames by itself |
| shop_note_auto_scraper | row note (placeholder) | Uncaps by itself |
| quick_note_auto_scraper | QuickBuy note (placeholder) | Uncaps by itself |
| shop_needs_longfork | auto-scraper lock line | Needs Long Fork |
| summary_artisanal | bottling summary, artisanal line (0.4 item 8) | Artisanal quality: +$%.2f per jar |
| summary_artisanal_total | bottling summary, artisanal total (0.4 item 8) | Artisanal quality: +$%d |
| summary_price_cents | bottling summary, price with cents (0.4 item 7) | Price per jar: $%.2f |
| welcome_back_title | Welcome back sheet title (0.4 item 12) | Welcome back! |
| welcome_back_away | time away line (%s = "1 h 20 min") | You were away %s |
| welcome_back_jars | earned line, no automation | +%d jars of honey |
| welcome_back_money | earned line, automated | +$%d |
| welcome_back_cap | cap line | Offline earnings stop after 4 h |
| welcome_back_ok | sheet button | OK |
| shop_coming_soon | greyed line on an empty tab | Coming soon |
| shop_row_swarm | Bees tab row | Worker Swarm Count |
| shop_row_endurance | Bees tab row | Flight Endurance |
| shop_row_fork | Hive tab row | Heated Uncapping Fork |
| shop_row_gearing | Hive tab row | Centrifuge Gearing |
| shop_row_spigot | Hive tab row | Spigot Flow |
| shop_row_delivery | Hive tab row | Faster Delivery |
| shop_row_autosell | Hive tab row | Auto-Sell |
| shop_row_patch | Habitat tab row | Plant wildflower patch |
| shop_desc_swarm | row description (placeholder) | More bees fill your hives faster |
| shop_desc_flight | row description (placeholder) | Your bees fly faster |
| shop_desc_heated_fork | row description (placeholder) | The fork uncaps a wider area |
| shop_desc_gearing | row description (placeholder) | The centrifuge needs fewer turns |
| shop_desc_spigot | row description (placeholder) | Honey bottles faster |
| shop_desc_faster_delivery | row description (placeholder) | The truck makes trips quicker |
| shop_desc_auto_sell | row description (placeholder) | Sells full crates for you |
| shop_desc_plant_patch | row description (placeholder) | Flowers help your habitat grow |
| shop_note_swarm | row note (placeholder) | +%d%% hive filling speed |
| shop_note_flight | row note (placeholder) | +%d%% bee speed |
| shop_note_heated_fork | row note (placeholder) | +%d%% fork reach |
| shop_note_gearing | row note (placeholder) | −%d%% crank turns |
| shop_note_spigot | row note (placeholder) | −%d%% bottling time |
| shop_note_faster_delivery | row note (placeholder) | −%d%% truck trip time |
| shop_note_auto_sell | row note (placeholder) | Sells full crates by itself |
| shop_note_plant_patch | row note (placeholder) | +%d Habitat Health |
| quick_note_swarm | quick-buy bar effect, one line | +%d%% Filling |
| quick_note_flight | quick-buy bar effect, one line | +%d%% Speed |
| quick_note_heated_fork | quick-buy bar effect, one line | +%d%% Reach |
| quick_note_gearing | quick-buy bar effect, one line | −%d%% Turns |
| quick_note_spigot | quick-buy bar effect, one line | −%d%% Bottling |
| quick_note_faster_delivery | quick-buy bar effect, one line | −%d%% Trip |
| quick_note_auto_sell | quick-buy bar effect, one line | Sells by itself |
| quick_note_plant_patch | quick-buy bar effect, one line | +%d Health |
| journal_bumble_bees | Journal panel entry title | Bumble Bees |
| welcome_play | welcome overlay button | Play |
| settings_title | Settings sheet title | Settings |
| settings_language | Settings row name | Language |
| settings_close | Settings sheet close button | Close |
| settings_sound | Settings row name (placeholder) | Sound |
| settings_music | Settings row name (placeholder) | Music |
| settings_reduce_motion | Settings row name (placeholder) | Reduce motion |
| settings_lang_en | language toggle, never translated | English |
| settings_lang_fr | language toggle, never translated | Français |

Notes on the English:
- Row names are the Glossary / GDD §3 names, unchanged. "Bumble Bees" is the Journal entry title as the game has it.
- No new claims, no numbers beyond the placeholders, no spending pressure. "Needs Faster Delivery %d" states a requirement; it does not urge a purchase.

## 2. Texte (français canadien)

Vouvoiement. La boutique, Vendre, Carnet des abeilles et la fourche suivent les textes approuvés (`first-time-hint`, `course-ending-text`). Pas d'espace avant « ! » (comme dans `first-time-hint`); espace avant « : » (usage québécois). Chaque libellé reste à peu près aussi court que l'anglais; les plus longs sont notés en décision 2.

| clé | où | fr |
|---|---|---|
| farm_bees | ferme, compteur de la ruche | Abeilles : %d |
| farm_hive_full | ferme, ligne de ruche pleine | Ruche pleine, production en pause |
| farm_honey | ferme, miel en réserve | Miel : %d / %d |
| farm_sell | ferme, icône Vendre avec son prix | Vendre %d $ |
| farm_auto | ferme, étiquette de vente auto | Auto |
| journal_icon | ferme, icône du Carnet | Carnet |
| tools_icon | zooms, icône Outils et titre de sa feuille | Outils |
| farm_back | bouton Retour (zooms) | Retour |
| zoom_all_uncapped | premier zoom, dernière alvéole ouverte | Alvéoles désoperculées! |
| summary_jars | bilan de mise en pots, pots faits | Pots : %d |
| summary_jars_sold | bilan, pots vendus | Pots vendus : %d |
| summary_value | bilan, ligne de valeur | Valeur du pot : %d $ |
| summary_price | bilan, ligne de prix | Prix du pot : %d $ |
| summary_batch_total | bilan, total du lot | Total du lot : %d $ |
| summary_total | bilan, total | Total : %d $ |
| summary_ok | bilan, bouton | OK |
| toast_phase2 | message au début de la phase 2 | Phase 2 : votre ferme tourne toute seule |
| shop_title | bouton et titre de la feuille | Boutique |
| shop_close | bouton Fermer de la boutique | Fermer |
| shop_owned | état de la ligne, acheté | Acquis |
| shop_not_owned | état de la ligne, pas acheté | Non acquis |
| shop_level | niveau de la ligne | Niv. %d / %d |
| shop_needs_delivery | ligne de verrou de la vente auto | Requiert Livraison rapide %d |
| shop_tab_bees | onglet | Abeilles |
| shop_tab_hive | onglet | Ruche |
| shop_tab_habitat | onglet | Habitat |
| shop_tab_research | onglet | Recherche |
| shop_tab_refinery | onglet | Raffinerie |
| shop_tab_machines | onglet (0.4 item 13, placeholder) | Machines |
| shop_tab_sales | onglet (0.4 item 13, placeholder) | Ventes |
| shop_row_deepframe | ligne, onglet Ruche (0.4 item 5) | Cadre profond |
| shop_desc_deep_frame | description de ligne (placeholder) | Chaque cadre contient plus de miel |
| shop_note_deep_frame | note de ligne (placeholder) | +%d pot par cadre |
| quick_note_deep_frame | note QuickBuy (placeholder) | +%d Pot par cadre |
| shop_row_artisanal | ligne, onglet Ventes (0.4 item 7) | Marque artisanale |
| shop_desc_artisanal | description de ligne (placeholder) | Chaque pot se vend plus cher |
| shop_note_artisanal | note de ligne (placeholder) | +%.2f $ par pot |
| quick_note_artisanal | note QuickBuy (placeholder) | +%.2f $ par Pot |
| shop_row_overflow | ligne, onglet Ruche (0.4 item 9) | Stockage de réserve |
| shop_desc_overflow_storage | description de ligne (placeholder) | Des cadres supplémentaires attendent pendant votre absence |
| shop_note_overflow_storage | note de ligne (placeholder) | +%d %% de réserve |
| quick_note_overflow_storage | note QuickBuy (placeholder) | +%d %% Réserve |
| shop_row_longfork | ligne, onglet Ruche (0.4 item 1) | Longue fourchette |
| shop_desc_long_fork | description de ligne (placeholder) | Un seul geste désopercule tout le cadre |
| shop_note_long_fork | note de ligne (placeholder) | Désopercule un cadre d'un geste |
| quick_note_long_fork | note QuickBuy (placeholder) | D'un geste |
| shop_needs_heated | verrou de la Longue fourchette | Requiert Fourchette chauffante %d |
| shop_row_motor | ligne, onglet Machines (0.4 item 2) | Moteur |
| shop_desc_motor | description de ligne (placeholder) | La centrifugeuse tourne seule |
| shop_note_motor | note de ligne (placeholder) | Tourne seule |
| quick_note_motor | note QuickBuy (placeholder) | Tourne seule |
| shop_needs_gearing | verrou du moteur | Requiert Engrenage %d |
| shop_row_autoscraper | ligne, onglet Machines (0.4 item 3) | Désoperculateur auto |
| shop_desc_auto_scraper | description de ligne (placeholder) | Un portique désopercule les cadres seul |
| shop_note_auto_scraper | note de ligne (placeholder) | Désopercule seul |
| quick_note_auto_scraper | note QuickBuy (placeholder) | Désopercule seul |
| shop_needs_longfork | verrou du désoperculateur | Requiert Longue fourchette |
| summary_artisanal | résumé, ligne artisanale (0.4 item 8) | Qualité artisanale : +%.2f $ par pot |
| summary_artisanal_total | résumé, total artisanal (0.4 item 8) | Qualité artisanale : +%d $ |
| summary_price_cents | résumé, prix avec cents (0.4 item 7) | Prix du pot : %.2f $ |
| welcome_back_title | titre de la feuille Bon retour (0.4 item 12) | Bon retour! |
| welcome_back_away | ligne d'absence | Vous étiez absent %s |
| welcome_back_jars | ligne de gains, sans automatisation | +%d pots de miel |
| welcome_back_money | ligne de gains, automatisé | +%d $ |
| welcome_back_cap | ligne du plafond | Les gains hors ligne s'arrêtent après 4 h |
| welcome_back_ok | bouton | OK |
| shop_coming_soon | ligne grisée d'un onglet vide | À venir |
| shop_row_swarm | ligne, onglet Abeilles | Essaim d'ouvrières |
| shop_row_endurance | ligne, onglet Abeilles | Endurance de vol |
| shop_row_fork | ligne, onglet Ruche | Fourche chauffante |
| shop_row_gearing | ligne, onglet Ruche | Engrenage centrifuge |
| shop_row_spigot | ligne, onglet Ruche | Débit du robinet |
| shop_row_delivery | ligne, onglet Ruche | Livraison rapide |
| shop_row_autosell | ligne, onglet Ruche | Vente auto |
| shop_row_patch | ligne, onglet Habitat | Planter des fleurs sauvages |
| shop_desc_swarm | description de ligne (placeholder) | Plus d'abeilles remplissent vos ruches plus vite |
| shop_desc_flight | description de ligne (placeholder) | Vos abeilles volent plus vite |
| shop_desc_heated_fork | description de ligne (placeholder) | La fourche désoperculise une zone plus large |
| shop_desc_gearing | description de ligne (placeholder) | La centrifugeuse demande moins de tours |
| shop_desc_spigot | description de ligne (placeholder) | Le miel se met en pot plus vite |
| shop_desc_faster_delivery | description de ligne (placeholder) | Le camion fait ses trajets plus vite |
| shop_desc_auto_sell | description de ligne (placeholder) | Vend les caisses pleines pour vous |
| shop_desc_plant_patch | description de ligne (placeholder) | Les fleurs aident votre habitat à prospérer |
| shop_note_swarm | note de ligne (placeholder) | +%d %% de vitesse de remplissage |
| shop_note_flight | note de ligne (placeholder) | +%d %% de vitesse des abeilles |
| shop_note_heated_fork | note de ligne (placeholder) | +%d %% de portée de la fourche |
| shop_note_gearing | note de ligne (placeholder) | −%d %% de tours de manivelle |
| shop_note_spigot | note de ligne (placeholder) | −%d %% de temps de mise en pot |
| shop_note_faster_delivery | note de ligne (placeholder) | −%d %% de durée du trajet du camion |
| shop_note_auto_sell | note de ligne (placeholder) | Vend les caisses pleines tout seul |
| shop_note_plant_patch | note de ligne (placeholder) | +%d de santé de l'habitat |
| quick_note_swarm | effet court, barre d'achat rapide | +%d %% Remplissage |
| quick_note_flight | effet court, barre d'achat rapide | +%d %% Vitesse |
| quick_note_heated_fork | effet court, barre d'achat rapide | +%d %% Portée |
| quick_note_gearing | effet court, barre d'achat rapide | −%d %% Tours |
| quick_note_spigot | effet court, barre d'achat rapide | −%d %% Mise en pot |
| quick_note_faster_delivery | effet court, barre d'achat rapide | −%d %% Trajet |
| quick_note_auto_sell | effet court, barre d'achat rapide | Vend seul |
| quick_note_plant_patch | effet court, barre d'achat rapide | +%d Santé |
| journal_bumble_bees | titre de la fiche du Carnet | Bourdons |
| welcome_play | bouton de l'écran d'accueil | Jouer |
| settings_title | titre de la feuille des paramètres | Paramètres |
| settings_language | nom de la ligne | Langue |
| settings_close | bouton de fermeture des paramètres | Fermer |
| settings_sound | nom de la ligne (placeholder) | Sons |
| settings_music | nom de la ligne (placeholder) | Musique |
| settings_reduce_motion | nom de la ligne (placeholder) | Réduire les animations |
| settings_lang_en | bascule de langue, jamais traduit | English |
| settings_lang_fr | bascule de langue, jamais traduit | Français |

Translation CSV rows (key, en, fr; every cell quoted):

```
farm_bees,"Bees: %d","Abeilles : %d"
farm_hive_full,"Hive full, production paused","Ruche pleine, production en pause"
farm_honey,"Honey: %d / %d","Miel : %d / %d"
farm_sell,"Sell $%d","Vendre %d $"
farm_auto,"Auto","Auto"
journal_icon,"Journal","Carnet"
tools_icon,"Tools","Outils"
farm_back,"Back","Retour"
zoom_all_uncapped,"All cells uncapped!","Alvéoles désoperculées!"
summary_jars,"Jars: %d","Pots : %d"
summary_jars_sold,"Jars sold: %d","Pots vendus : %d"
summary_value,"Value per jar: $%d","Valeur du pot : %d $"
summary_price,"Price per jar: $%d","Prix du pot : %d $"
summary_batch_total,"Batch total: $%d","Total du lot : %d $"
summary_total,"Total: $%d","Total : %d $"
summary_ok,"OK","OK"
toast_phase2,"Phase 2: your farm starts running itself","Phase 2 : votre ferme tourne toute seule"
shop_title,"Shop","Boutique"
shop_close,"Close","Fermer"
shop_owned,"Owned","Acquis"
shop_not_owned,"Not owned","Non acquis"
shop_level,"Lv %d / %d","Niv. %d / %d"
shop_needs_delivery,"Needs Faster Delivery %d","Requiert Livraison rapide %d"
shop_tab_bees,"Bees","Abeilles"
shop_tab_hive,"Hive","Ruche"
shop_tab_habitat,"Habitat","Habitat"
shop_tab_research,"Research","Recherche"
shop_tab_refinery,"Refinery","Raffinerie"
shop_coming_soon,"Coming soon","À venir"
shop_row_swarm,"Worker Swarm Count","Essaim d'ouvrières"
shop_row_endurance,"Flight Endurance","Endurance de vol"
shop_row_fork,"Heated Uncapping Fork","Fourche chauffante"
shop_row_gearing,"Centrifuge Gearing","Engrenage centrifuge"
shop_row_spigot,"Spigot Flow","Débit du robinet"
shop_row_delivery,"Faster Delivery","Livraison rapide"
shop_row_autosell,"Auto-Sell","Vente auto"
shop_row_patch,"Plant wildflower patch","Planter des fleurs sauvages"
shop_desc_swarm,"More bees fill your hives faster","Plus d'abeilles remplissent vos ruches plus vite"
shop_desc_flight,"Your bees fly faster","Vos abeilles volent plus vite"
shop_desc_heated_fork,"The fork uncaps a wider area","La fourche désoperculise une zone plus large"
shop_desc_gearing,"The centrifuge needs fewer turns","La centrifugeuse demande moins de tours"
shop_desc_spigot,"Honey bottles faster","Le miel se met en pot plus vite"
shop_desc_faster_delivery,"The truck makes trips quicker","Le camion fait ses trajets plus vite"
shop_desc_auto_sell,"Sells full crates for you","Vend les caisses pleines pour vous"
shop_desc_plant_patch,"Flowers help your habitat grow","Les fleurs aident votre habitat à prospérer"
shop_note_swarm,"+%d%% hive filling speed","+%d %% de vitesse de remplissage"
shop_note_flight,"+%d%% bee speed","+%d %% de vitesse des abeilles"
shop_note_heated_fork,"+%d%% fork reach","+%d %% de portée de la fourche"
shop_note_gearing,"−%d%% crank turns","−%d %% de tours de manivelle"
shop_note_spigot,"−%d%% bottling time","−%d %% de temps de mise en pot"
shop_note_faster_delivery,"−%d%% truck trip time","−%d %% de durée du trajet du camion"
shop_note_auto_sell,"Sells full crates by itself","Vend les caisses pleines tout seul"
shop_note_plant_patch,"+%d Habitat Health","+%d de santé de l'habitat"
quick_note_swarm,"+%d%% Filling","+%d %% Remplissage"
quick_note_flight,"+%d%% Speed","+%d %% Vitesse"
quick_note_heated_fork,"+%d%% Reach","+%d %% Portée"
quick_note_gearing,"−%d%% Turns","−%d %% Tours"
quick_note_spigot,"−%d%% Bottling","−%d %% Mise en pot"
quick_note_faster_delivery,"−%d%% Trip","−%d %% Trajet"
quick_note_auto_sell,"Sells by itself","Vend seul"
quick_note_plant_patch,"+%d Health","+%d Santé"
shop_tab_machines,"Machines","Machines"
shop_tab_sales,"Sales","Ventes"
shop_row_deepframe,"Deep Frame","Cadre profond"
shop_desc_deep_frame,"Each frame holds more honey","Chaque cadre contient plus de miel"
shop_note_deep_frame,"+%d jar per frame","+%d pot par cadre"
quick_note_deep_frame,"+%d Jar per frame","+%d Pot par cadre"
shop_row_artisanal,"Artisanal Branding","Marque artisanale"
shop_desc_artisanal,"Each jar sells for more","Chaque pot se vend plus cher"
shop_note_artisanal,"+$%.2f per jar","+%.2f $ par pot"
quick_note_artisanal,"+$%.2f per Jar","+%.2f $ par Pot"
shop_row_overflow,"Overflow Storage","Stockage de réserve"
shop_desc_overflow_storage,"Extra frames wait while you are away","Des cadres supplémentaires attendent pendant votre absence"
shop_note_overflow_storage,"+%d%% overflow buffer","+%d %% de réserve"
quick_note_overflow_storage,"+%d%% Buffer","+%d %% Réserve"
shop_row_longfork,"Long Fork","Longue fourchette"
shop_desc_long_fork,"One sweep uncaps the whole frame","Un seul geste désopercule tout le cadre"
shop_note_long_fork,"Uncaps a frame in one sweep","Désopercule un cadre d'un geste"
quick_note_long_fork,"One sweep","D'un geste"
shop_needs_heated,"Needs Heated Fork %d","Requiert Fourchette chauffante %d"
shop_row_motor,"Motor","Moteur"
shop_desc_motor,"The centrifuge spins by itself","La centrifugeuse tourne seule"
shop_note_motor,"Spins by itself","Tourne seule"
quick_note_motor,"Spins by itself","Tourne seule"
shop_needs_gearing,"Needs Centrifuge Gearing %d","Requiert Engrenage %d"
shop_row_autoscraper,"Auto-Scraper","Désoperculateur auto"
shop_desc_auto_scraper,"A gantry uncaps full frames by itself","Un portique désopercule les cadres seul"
shop_note_auto_scraper,"Uncaps by itself","Désopercule seul"
quick_note_auto_scraper,"Uncaps by itself","Désopercule seul"
shop_needs_longfork,"Needs Long Fork","Requiert Longue fourchette"
summary_artisanal,"Artisanal quality: +$%.2f per jar","Qualité artisanale : +%.2f $ par pot"
summary_artisanal_total,"Artisanal quality: +$%d","Qualité artisanale : +%d $"
summary_price_cents,"Price per jar: $%.2f","Prix du pot : %.2f $"
welcome_back_title,"Welcome back!","Bon retour!"
welcome_back_away,"You were away %s","Vous étiez absent %s"
welcome_back_jars,"+%d jars of honey","+%d pots de miel"
welcome_back_money,"+$%d","+%d $"
welcome_back_cap,"Offline earnings stop after 4 h","Les gains hors ligne s'arrêtent après 4 h"
welcome_back_ok,"OK","OK"
journal_bumble_bees,"Bumble Bees","Bourdons"
welcome_play,"Play","Jouer"
settings_title,"Settings","Paramètres"
settings_language,"Language","Langue"
settings_close,"Close","Fermer"
settings_sound,"Sound","Sons"
settings_music,"Music","Musique"
settings_reduce_motion,"Reduce motion","Réduire les animations"
settings_lang_en,"English","English"
settings_lang_fr,"Français","Français"
settings_sound_volume,"Sound effects volume","Volume des effets sonores"
settings_music_volume,"Music volume","Volume de la musique"
settings_music_credit,"Music by Jemmy Lafontaine","Musique de Jemmy Lafontaine"
```

## 3. Real-world facts
None.

## Decisions needed from the designer
1. **`$` placement in French.** I kept `$%d` exactly as the English has it ("Vendre $%d", "Total : $%d"), as the request asks. Canadian French usually writes "%d $". If you want that, Patricia would need the placeholder order changed in those five rows (`farm_sell`, `summary_value`, `summary_price`, `summary_batch_total`, `summary_total`).
2. **Longer French labels.** Longer than the English: `farm_hive_full` (33 vs 28), `shop_needs_delivery` (28 vs 24), `shop_row_gearing` (20 vs 19), `shop_row_fork` (18 vs 21, shorter). The longest, `farm_hive_full` (`zoom_uncap_hint` was removed by spec 0.3.2 item 8), is the one to check in Quinn's shots at 28–32 px. No label is meant to wrap on the 720 px sheet; the 120 px buttons carry only "Carnet", "Retour", "Jouer", "Fermer", "Auto" and "OK".
3. **French row names are my choices.** The Glossary has no French names for the Shop rows. I shortened "Heated Uncapping Fork" to "Fourche chauffante" (the fork, as in `first-time-hint`) and "Plant wildflower patch" to "Planter des fleurs sauvages" (the hint's longer form, "parcelle de fleurs sauvages", would not fit one line). Alternatives: "Nombre d'abeilles ouvrières" for the swarm row, "Engrenage de la centrifugeuse" for gearing; both longer.
4. **"Coming soon".** `0.3.1-playtest-fixes.md` item 3 gives "Bientôt disponible" for `shop_coming_soon`. I wrote "À venir" to keep it near the English's length. Pick one; the spec text would need the same word.
5. **Owned / Not owned.** "Acquis" / "Non acquis" were chosen over "Possédé" (longer and stiffer). "Lv" is "Niv.".
6. **Settings title.** "Paramètres" (common in Québec apps) or "Réglages". Say if you prefer the latter.
7. **Keys beyond your list.** Added `settings_close` (item 7 says the close label is part of this run; it could reuse `shop_close` instead) and `welcome_play` (the welcome overlay's prefix was not in your list). `farm_back` is also used in the zooms. The two jar-summary pairs are given as separate keys; tell me if each pair is really one label shown in two states.
8. **"Auto" tag and "Vente auto".** The farm tag "Auto" is the same in both languages; the Auto-Sell row name is "Vente auto". Confirm you are happy with the repeat.
