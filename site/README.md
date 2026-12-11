# Orion · présentation pitch

Présentation diapo par diapo (23 diapos), en HTML, CSS et un petit script. Aucune dépendance, aucune étape de build.

## Naviguer

- Clic sur la diapo, flèche droite, espace ou Entrée : diapo suivante. Clic sur le quart gauche ou flèche gauche : diapo précédente.
- Sur téléphone : glisser vers la gauche ou la droite.
- `F` ou le bouton ⤢ : plein écran. Début et Fin : première et dernière diapo.
- Le numéro de diapo est dans l'adresse (`#5`), pour partager un lien direct.

## Déployer sur Vercel

- **Depuis GitHub** : pousser ce dossier dans un dépôt, puis « Add New Project » sur vercel.com.
  Framework Preset : *Other*. Build Command : vide. Output Directory : vide (ou `.`).
  Si le site est dans un sous-dossier du dépôt, régler *Root Directory* sur ce sous-dossier.
- **En ligne de commande** : `npx vercel login` une première fois, puis `npx vercel --prod` depuis ce dossier.

## Tester en local

`python3 -m http.server 8000` dans ce dossier, puis http://localhost:8000.
Ouvrir directement `index.html` dans le navigateur fonctionne aussi.

## Fichiers

- `index.html` : les 23 diapos (contenu du pitch du 9 décembre 2026)
- `styles.css` : la charte Orion (nuit #110E26, violet #7B2FF7, bleu #3B5BFF)
- `script.js` : navigation, plein écran, mise à l'échelle de la scène 1600 × 900
- `assets/` : logo anneau, favicon, image de partage
- `vercel.json` : URLs propres et cache des images

Projet de cours · offre et prix fictifs.
