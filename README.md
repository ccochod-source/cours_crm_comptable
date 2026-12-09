# CRM RevOps pour les cabinets comptables

Projet de cours. Nous jouons l’équipe RevOps d’une entreprise qui déploie Dust dans les cabinets comptables. Notre objectif de simulation est de signer **12 contrats**. Pour le pilote, nous ciblons les entreprises actives dont l’activité principale est la comptabilité et dont le siège est à **Paris (75)**.

Notre hypothèse est qu’un ciblage documenté aide les sales à choisir qui contacter et à préparer une approche pertinente. Par exemple, un cabinet multi-sites qui cherche à harmoniser ses procédures pourrait tester la recherche dans ses guides internes avec Dust.

## État du projet

Le 9 décembre 2026, les dernières exécutions manuelles des deux workflows ont réussi. Supabase comptait **18 cabinets importés, 2 cabinets enrichis, 2 contacts directs et 2 évaluations**, sans erreur de notation en base. Les workflows étaient encore en mode manuel. Leur publication activera les déclencheurs planifiés.

- [Projet Supabase](https://supabase.com/dashboard/project/fsafbnvfodkfuuzcudfy)
- [Exports n8n](n8n/)
- [Migrations SQL](supabase/migrations/)

## Base Supabase

| Table | Rôle |
|---|---|
| `cabinets` | Identité, SIREN, ville, source officielle, site web, extraits de preuves et état de notation. Les données officielles incluent le SIRET et le code postal du siège, le code NAF, la tranche d’effectif et son année, le nombre d’établissements ouverts et la date de création quand ils sont disponibles. |
| `contacts` | Interlocuteurs liés à leur cabinet. On conserve le nom, la fonction, l’email professionnel nominatif ou le téléphone direct publié, ainsi que l’URL source. |
| `evaluations` | Historique des évaluations par cabinet, avec niveaux, justifications, sources, score et nombre de points évalués. |
| `opportunites` | Suivi commercial avec offre, étape, montant, prochaine action, qualification MEDDIC et date de signature. Une opportunité signée compte vers l’objectif de 12. |
| `crm_members` | Membres autorisés à accéder au CRM via les règles d’accès par ligne. |
| `collecte_cabinets` | Curseur d’import qui mémorise la prochaine page à traiter pour Paris. |

Le **SIREN** identifie le cabinet et évite les doublons à l’import. Un cabinet peut avoir plusieurs contacts et plusieurs opportunités. MEDDIC se renseigne après un échange sur une opportunité, avec le gain mesurable, le décideur budgétaire, les critères et le processus de décision, le problème métier et le relais interne.

## Workflow 1 — Collecter et enrichir

1. **Déclencher la collecte.** Lancer un test manuel, ou publier le workflow pour une exécution toutes les cinq minutes.
2. **Récupérer la page suivante.** Lire le curseur Paris et appeler l’API officielle Recherche d’entreprises pour obtenir jusqu’à 25 résultats actifs du code NAF `69.20Z`. [Source officielle](https://www.data.gouv.fr/dataservices/api-recherche-dentreprises)
3. **Filtrer et importer.** Garder les entreprises diffusibles dont le siège est dans le 75, ignorer les SIREN déjà présents et avancer le curseur après l’import. Si l’API renvoie un 429, garder la page pour le prochain passage et poursuivre l’enrichissement des fiches existantes si possible.
4. **Enrichir un cabinet par passage.** Chercher son site officiel, un interlocuteur pertinent et des preuves métier publiques. Les cabinets dont le registre signale une opposition à la diffusion commerciale sont exclus de ce parcours.
5. **Enregistrer dans Supabase.** Conserver le site, les preuves et leurs sources. Créer le contact si un canal direct professionnel publié a été trouvé. Les champs inconnus restent vides.

[Export du workflow 1](n8n/CrmCabinetEntr01.json)

## Workflow 2 — Noter les cabinets prêts

1. **Charger les cabinets en attente.** Après publication, vérifier chaque minute quelles fiches enrichies attendent une note. Un lancement peut traiter plusieurs cabinets.
2. **Évaluer les preuves déjà collectées.** Le modèle applique la grille à partir des extraits enregistrés par le workflow 1. Chaque note est vérifiée et rattachée à sa fiche.
3. **Enregistrer l’évaluation.** Supabase calcule le score et la couverture. Les fiches déjà notées sont ignorées. Une exécution réussie peut se terminer sans nouvelle note quand la file est vide.

[Export du workflow 2](n8n/CrmCabinetNote02.json)

| Critère avant contact | Points max. | Signal recherché |
|---|---:|---|
| Besoin métier observable | 30 | Difficulté concrète ou tâche récurrente documentée. |
| Adéquation avec Dust | 25 | Usage défini avec des sources de connaissances identifiables. |
| Décideur identifiable | 20 | Interlocuteur pertinent et canal professionnel publié. |
| Préparation numérique observable | 15 | Outils utilisés, projet de digitalisation ou responsable identifié. |
| Capacité apparente à lancer un pilote | 10 | Équipe et périmètre de test plausibles. |

**Faible** vaut zéro, **plausible** vaut la moitié et **fort** vaut tous les points du critère. **Inconnu** réduit la couverture. Par exemple, AGAKAM a obtenu **80/100 avec les cinq critères évalués**. Ce score décrit sa priorité de prospection. Son engagement dans un pilote se vérifie après contact.

## Lancer et vérifier

- Importer les deux fichiers JSON dans n8n et appliquer les migrations SQL dans l’ordre si vous repartez d’un nouveau projet Supabase.
- Configurer les connexions **Supabase API** et **OpenAI** dans n8n. Les workflows accèdent à la base via **HTTPS**, après un délai d’expiration observé sur la connexion Postgres du réseau de démo. Saisir les clés dans les connexions n8n et ne pas les ajouter au dépôt.
- Les exports pointent vers le projet Supabase de cours. Avec un autre projet, remplacer son URL dans les nœuds HTTP concernés.
- Tester le workflow 1, vérifier le cabinet, son contact éventuel et ses preuves dans Supabase, puis tester le workflow 2 et vérifier la ligne dans `evaluations`. Publier les workflows pour lancer la planification.

## Passation à mon binôme

Tu prends en charge **l’activation commerciale, le nom et le logo**. Pour construire l’activation, pars du contact vérifié, du signal métier sourcé et d’un cas d’usage Dust que le cabinet pourrait tester.

- **Brouillons personnalisés.** Rattacher l’affirmation principale à une source et proposer une prochaine étape concrète. Un gain annoncé demande une mesure.
- **Démo.** Garder les emails en brouillon. Indiquer clairement les envois ou réponses fictifs si vous simulez la suite du parcours.
- **Suivi.** Le journal d’activités et le dashboard restent à construire. Les compteurs à prévoir couvrent les cabinets collectés, enrichis et notés, les brouillons générés, les prospects contactés ou intéressés et les contrats signés sur 12.
