# Orion · site vitrine

Site statique d'une page (HTML, CSS, un petit script). Aucune dépendance, aucune étape de build.

## Déployer sur Vercel

- **Depuis GitHub** : pousser ce dossier dans un dépôt, puis « Add New Project » sur vercel.com.
  Framework Preset : *Other*. Build Command : vide. Output Directory : vide (ou `.`).
  Si le site est dans un sous-dossier du dépôt, régler *Root Directory* sur ce sous-dossier.
- **En ligne de commande** : `npx vercel` depuis ce dossier, puis `npx vercel --prod`.

## Tester en local

`python3 -m http.server 8000` dans ce dossier, puis http://localhost:8000.
Ouvrir directement `index.html` dans le navigateur fonctionne aussi.

## Fichiers

- `index.html` : le contenu (repris du pitch du 9 décembre 2026)
- `styles.css` : la charte Orion (nuit #110E26, violet #7B2FF7, bleu #3B5BFF)
- `script.js` : apparition au défilement et compteurs (le site reste lisible sans)
- `assets/` : logo anneau, favicon, image de partage
- `vercel.json` : URLs propres et cache des images

Projet de cours · offre et prix fictifs.
