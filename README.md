# Orion · CRM RevOps pour les cabinets comptables

Orion est un CRM RevOps piloté par un **agent Dust**. Depuis l’onglet **Assistant**, l’équipe commerciale consulte les cabinets et leurs contacts, analyse le pipeline, lance les workflows et retrouve les brouillons Gmail à relire.

Notre pari commercial est de nous spécialiser dans la niche comptable, en commençant par Paris, pour viser **12 cabinets clients signés au 31 décembre 2026**.

| Accès | Usage |
|---|---|
| [CRM Orion](https://orion-crm-lemon.vercel.app) | Ouvrir l’Assistant Dust pour piloter le CRM, puis retrouver les fiches et les exécutions |
| [Présentation interactive](https://orion-pitch-six.vercel.app) | Parcourir le pari commercial, la démo et le scénario de revenus |
| [Interface n8n locale](http://127.0.0.1:5678) | Inspecter les nœuds et les exécutions depuis le Mac qui héberge n8n |

## Assistant Dust · Piloter Orion

L’Assistant est l’interface conversationnelle de l’agent Dust qui pilote Orion. Son périmètre couvre l’ensemble de l’outil, de la consultation des fiches jusqu’au suivi des signatures. Un membre peut lui demander où en est un cabinet, quelle action prioriser ou quel workflow lancer, puis retrouver les fiches et les exécutions correspondantes dans le CRM.

| Périmètre | Exemples de demandes |
| --- | --- |
| Cabinets et contacts | « Quels cabinets parisiens sont prêts à être contactés ? » ou « Qui est notre interlocuteur chez ce cabinet ? » |
| Scoring et pipeline | « Pourquoi ce cabinet est-il prioritaire ? », « Quelles opportunités demandent une relance ? » ou « Combien de cabinets distincts ont signé sur les 12 visés ? » |
| Workflows et suivi | « Lance la collecte et l’enrichissement », « Relance la notation » ou « Montre-moi le résultat de la dernière exécution. » |
| Activation | « Prépare un brouillon pour ce cabinet s’il est admissible » ou « Affiche les brouillons Gmail à relire. » |

L’agent consulte les données du CRM selon les droits du membre et utilise la file de commandes Orion pour demander à n8n d’exécuter W1, W2 ou W3. Les sources et le statut des commandes restent consultables dans Orion. Le commercial relit le brouillon et décide de l’envoi.

### Démarrer depuis l’Assistant

1. Connectez-vous au CRM et ouvrez **Assistant**.
2. Demandez quels cabinets sont prioritaires et consultez les preuves associées aux scores.
3. Demandez la collecte, la notation ou la préparation d’un brouillon selon les dossiers à traiter.
4. Suivez l’exécution dans **Automatisations**, puis ouvrez **Activation** pour contrôler les brouillons et **Opportunités** pour suivre les prochaines actions et les signatures.

## Marché, cible et pari commercial

Le pilote cible les entreprises actives du code NAF **69.20Z** dont le siège est à **Paris (75)**. Ce périmètre permet de vérifier les fiches et de comparer les résultats sur une cohorte définie. La source d’entrée est l’[API Recherche d’entreprises](https://www.data.gouv.fr/dataservices/api-recherche-dentreprises).

Le cas d’usage Dust part d’un besoin observable. Par exemple, un nouveau collaborateur doit retrouver la procédure interne à suivre avant de transmettre un dossier en revue. Un pilote peut mesurer si Dust retrouve la bonne procédure, cite le bon passage et réduit le temps nécessaire pour obtenir une réponse fiable.

Les clôtures et les revues de dossiers reviennent d’un cabinet à l’autre. Si la recherche de décisions et de procédures est un besoin partagé, la même démonstration Dust peut être reprise avec les documents de chaque cabinet. Le suivi commercial compte les cabinets distincts signés sur les 12 visés. Les volumes de collecte, de notation et de brouillons mesurent l’activité du CRM. Les réponses, rendez-vous qualifiés et signatures servent à mesurer l’impact commercial du pilote.

## Architecture générale

```mermaid
flowchart LR
  User["Membre Orion"] --> CRM["CRM Next.js sur Vercel"]
  CRM --> Assistant["Onglet Assistant"]
  Assistant <--> Dust["Agent Dust"]
  Dust <-->|"Consulte les données et le statut des commandes"| DB[("Supabase<br/>Auth, données CRM et file de commandes")]
  Dust -->|"Demande une exécution"| DB
  CRM <-->|"Fiches, pipeline et historique"| DB
  Pitch["Présentation interactive"] --> CRM
  DB <-->|"Commandes et résultats"| Queue["Lecteur de commandes · n8n local"]
  subgraph Mac["n8n sur le Mac"]
    Queue
    W1["W1 · Collecte et enrichissement"]
    W2["W2 · Scoring"]
    W3["W3 · Brouillon Gmail"]
    Queue --> W1
    Queue --> W2
    Queue --> W3
    W1 -->|"Appelle d’abord"| W2
    W1 -->|"Appelle ensuite"| W3
  end
  Registry["API Recherche d’entreprises"] --> W1
  W1 <--> Luna["OpenAI GPT-6 Luna"]
  W2 <--> Luna
  W3 <--> Mistral["Mistral"]
  W3 --> Gmail["Gmail · Brouillons"]
  Gmail --> Review["Relecture et envoi par le commercial"]

```

Le navigateur se connecte à Supabase avec une clé publiable. Supabase Auth identifie la personne et la table `crm_members` détermine son accès au CRM. Les identifiants privilégiés des fournisseurs sont configurés côté n8n. Si le Mac est éteint ou que n8n est arrêté, le CRM reste accessible et les commandes attendent dans Supabase.

## W1 · Collecter et enrichir les cabinets

Identifiant n8n `CrmCabinetEntr01`. Demandez à l’agent Dust de lancer toute la chaîne. Le bouton **Lancer toute la chaîne** dans **Automatisations** permet aussi de démarrer la même exécution. W1 appelle W2, puis W3. Un déclencheur manuel existe dans n8n.

```mermaid
flowchart TD
  A["Commande Dust, Automatisations ou test n8n"] --> B["Lire le curseur de collecte Paris"]
  B --> C["Interroger l’API Recherche d’entreprises"]
  C --> D["Filtrer les sièges parisiens et les fiches diffusibles"]
  D --> E{"Page exploitable ?"}
  E -- Oui --> F["Importer les nouveaux SIREN<br/>Avancer le curseur"]
  E -- Non --> G["Garder la page pour un prochain passage"]
  F --> H["Charger jusqu’à 10 cabinets à enrichir"]
  G --> H
  H --> I{"Cabinets disponibles ?"}
  I -- Oui --> J["Rechercher site, contact et preuves<br/>GPT-6 Luna et recherche web"]
  J --> K{"Réponse exploitable ?"}
  K -- Oui --> L["Vérifier et enregistrer dans Supabase"]
  K -- Non --> M["Le cabinet reste à enrichir"]
  L --> N["Appeler W2 une fois"]
  I -- Non --> N
  N --> O["W1 appelle ensuite W3"]
  O --> P["Consulter le résultat dans l’Assistant ou Automatisations"]
```

1. **Lire la page à collecter.** Supabase conserve le curseur. L’appel public récupère une page d’entreprises actives et le workflow retient celles qui répondent au périmètre.
2. **Importer les fiches.** Le SIREN identifie le cabinet et permet de dédupliquer les imports. Le nombre de cabinets importés et celui de cabinets enrichis peuvent différer, car la collecte et l’enrichissement utilisent deux sélections distinctes.
3. **Sélectionner le lot d’enrichissement.** La fonction `crm_cabinet_a_enrichir()` retourne au maximum **10 fiches** en attente. L’opposition à la diffusion commerciale est prise en compte.
4. **Rechercher les preuves.** GPT-6 Luna utilise la recherche web pour identifier le site et des informations métier publiques. Le workflow vérifie les URL et les preuves de contact. Un canal générique peut servir à la recherche, mais le contact direct enregistré doit être publié et vérifiable.
5. **Enregistrer les résultats.** Supabase conserve le site, les extraits et leurs sources. Une réponse OpenAI incomplète ou refusée laisse la fiche à enrichir. Les résultats exploitables des autres fiches peuvent être enregistrés.
6. **Enchaîner.** W2 charge son propre lot de fiches prêtes, puis W3 cherche un cabinet admissible. Si aucun résultat d’enrichissement n’atteint l’enregistrement, la branche d’enchaînement peut ne pas s’exécuter.

La minuterie de collecte toutes les cinq minutes a été retirée. Le lecteur de commandes reste actif et attend un lancement demandé par un membre.

## W2 · Noter les cabinets prêts

Identifiant n8n `CrmCabinetNote02`. W2 répond à une demande de notation depuis l’Assistant Dust ou **Automatisations**. W1 peut aussi l’appeler.

```mermaid
flowchart TD
  A["Commande Dust, Automatisations ou appel W1"] --> B["Charger le lot une seule fois<br/>10 cabinets au maximum"]
  B --> C["Préparer la grille et les preuves stockées"]
  C --> D{"Source exploitable ?"}
  D -- Oui --> E["Évaluer avec GPT-6 Luna"]
  D -- Non --> F["Contrôler le cas sans preuve"]
  E --> G["Vérifier les critères et les sources"]
  F --> G
  G --> H["Écrire via crm_enregistrer_evaluation"]
  H --> I["Score, couverture et statut dans Supabase"]
  I --> J["Consulter la qualification et ses preuves dans Orion"]
```

W2 utilise les informations déjà enregistrées. La fonction `crm_prochain_cabinet()` sélectionne les fiches `a_noter` qui ont été enrichies, disposent déjà d’un extrait exploitable ou suivent le parcours sans SIREN. Une fiche qui attend la recherche de W1 reste dans la file d’enrichissement. Les fiches en erreur demandent un traitement spécifique.

Le chargement s’exécute **une seule fois**, même si W1 transmet plusieurs résultats. Sans ce réglage, chaque élément reçu pouvait provoquer une nouvelle lecture du même lot. À l’écriture, Supabase contrôle la révision et le statut de la fiche pour limiter les écritures concurrentes.

| Critère | Maximum | Ce que l’on cherche |
|---|---:|---|
| Besoin métier observable | 30 | Une tâche ou une difficulté documentée |
| Adéquation avec Dust | 25 | Un usage précis sur des connaissances identifiables |
| Décideur identifiable | 20 | Un interlocuteur pertinent et un canal professionnel |
| Préparation numérique | 15 | Un outil, projet ou responsable identifié |
| Capacité apparente à lancer un pilote | 10 | Une équipe et un périmètre de test plausibles |

Un critère faible vaut zéro, un critère plausible la moitié et un critère fort tous ses points. Un critère inconnu réduit la couverture. Dans le CRM, on lit le **score avec sa couverture et ses justifications** avant d’en tirer une conclusion commerciale.

## W3 · Préparer un brouillon Gmail personnalisé

Identifiant n8n `OrionActivation3`. Demandez à Dust de préparer le premier contact. W3 peut aussi être appelé par W1 ou via **Préparer un brouillon Gmail** dans le CRM.

```mermaid
flowchart TD
  A["Commande Dust, Automatisations ou appel W1"] --> B["Sélection Supabase d’un cabinet N1"]
  B --> C{"Cabinet admissible ?"}
  C -- Oui --> D["Préparer le contexte sourcé sans coordonnées"]
  D --> E["Rédiger avec Mistral"]
  E --> F{"Contrôle du texte valide ?"}
  F -- Non --> R["Réécrire une fois puis recontrôler"]
  F -- Oui --> G["Enregistrer le brouillon dans Supabase"]
  R -- Conforme --> G
  R -- Rejet --> X["Erreur de validation"]
  C -- Non --> H["Chercher un brouillon Gmail en attente"]
  G --> H
  H --> I{"Brouillon réservé ?"}
  I -- Oui --> J["Appliquer le modèle HTML Orion"]
  J --> K["Créer un brouillon dans Gmail"]
  K --> L["Enregistrer et vérifier le résultat Gmail"]
  L --> V["Voir le résultat dans Orion"]
  K --> Y["Relecture et décision d’envoi par le commercial"]
  I -- Non --> M["Fin sans nouveau brouillon Gmail"]
```

- **Admissibilité.** Le parcours automatisé cible **N1, de 70 à 80 inclus**. Les niveaux N2 et N3 correspondent respectivement à un score supérieur à 80 et supérieur à 90. Pour W3, Supabase exige aussi une adéquation avec Dust, une preuve métier sourcée et un e-mail professionnel vérifié. Les règles tiennent compte de l’opposition, du pipeline existant et du premier brouillon déjà enregistré.
- **Personnalisation.** Mistral reçoit le contexte métier sans les coordonnées. Le texte comporte un objet, une observation liée au cabinet, un exemple concret et une question finale. Le workflow rattache la source et vérifie le contenu avant enregistrement.
- **Gmail.** Le workflow réserve un brouillon à synchroniser, applique un modèle HTML Orion, le crée dans la boîte Gmail reliée à n8n et enregistre le résultat dans Supabase. L’envoi relève de la relecture humaine dans Gmail.

Un W3 terminé peut avoir trouvé zéro candidat. Le statut de l’exécution indique que le traitement est arrivé à sa fin et le compteur Gmail indique combien de brouillons ont effectivement été créés.

## Comment une demande Dust déclenche un workflow

Identifiant n8n `OrionWorkflowQueue`. Les demandes d’exécution passent par Supabase et n8n vient les chercher. Ce fonctionnement évite d’exposer l’interface n8n du Mac à Internet.

```mermaid
sequenceDiagram
  participant U as Membre Orion
  participant A as Assistant Dust
  participant S as Supabase
  participant N as Lecteur n8n local
  participant W as W1, W2 ou W3
  U->>A: Demande une information ou une action
  alt Consultation CRM
    A->>S: Consulter les données autorisées
    S-->>A: Fiches, scores, pipeline ou brouillons
    A-->>U: Répondre avec les éléments du CRM
  else Exécution d’un workflow
    A->>S: Déposer une commande Orion
    S-->>A: Commande en attente
    loop Toutes les 15 secondes environ
      N->>S: crm_prendre_commande
    end
    S-->>N: Commande réservée et statut en cours
    N->>W: Exécuter le workflow demandé
    W-->>N: Résultat ou erreur
    N->>S: Enregistrer le statut final
    A->>S: Consulter le résultat
    A-->>U: Donner le statut et les résultats disponibles
  end
```

Les boutons du CRM utilisent aussi la file, via `crm_demander_workflow`. Dans **Automatisations**, cliquez sur le **nom d’une demande** dans l’historique pour lire les étapes conservées, les sous-workflows, les durées, les volumes et les erreurs. Un script local synchronise les résumés d’exécution dans Supabase. Les sorties n8n sont des éléments transmis entre nœuds. Pour compter les résultats métier, regardez les étapes d’écriture et les compteurs du CRM.

## Données et écrans du CRM

| Données | Contenu | Écran |
|---|---|---|
| `cabinets` | Identité, SIREN, données officielles, site, preuves, état de notation | Cabinets, Données CRM |
| `contacts` | Contact professionnel, fonction, canal direct et source | Fiche cabinet, Données CRM |
| `evaluations` | Scores, couverture, critères et justifications | Fiche cabinet, Données CRM |
| `opportunites` | Étape, montant, prochaine action et qualification MEDDIC | Opportunités |
| `brouillons_activation` | Objet, texte, source, validation et synchronisation Gmail | Activation |
| `commandes_workflows` | Demande, statut, horodatage et résumé n8n | Automatisations |
| `crm_members` | Appartenance au CRM pour les comptes Supabase Auth | Contrôle d’accès |

**Assistant** pilote les données et les opérations décrites ci-dessus. **Pilotage** présente les indicateurs opérationnels et commerciaux. **Données CRM** donne une vue par collection pour retrouver les enregistrements et les sources. **Activation** sert à relire les brouillons et à vérifier leur statut.

## Reproduire et diagnostiquer

Le projet complet comporte le front Next.js dans `frontend/`, la présentation dans `pitch/`, les exports JSON dans `n8n/`, les migrations dans `supabase/migrations/`, les ressources de marque dans `marque/` et les règles d’activation dans `activation/`. La disponibilité de ces dossiers dépend de la branche consultée.

1. Appliquer les migrations dans l’ordre sur le projet Supabase de destination. Configurer les membres du CRM et l’accès Auth.
2. Importer les quatre workflows dans la même instance n8n. Renseigner les connexions Supabase, OpenAI, Mistral et Gmail OAuth. Vérifier les URL Supabase et les références entre workflows avant de publier.
3. Renseigner `NEXT_PUBLIC_SUPABASE_URL` et `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` dans le front. Pour la présentation, `NEXT_PUBLIC_ORION_CRM_URL` permet de pointer le bouton de démo vers le CRM hébergé.
4. Depuis chaque application Next.js, lancer `npm ci` puis `npm run dev` pour ouvrir une instance locale. Pour la production, déployer les deux applications séparément.
5. Démarrer n8n sur le Mac. Dans **Assistant**, vérifier d’abord la consultation d’une fiche avec un compte membre, puis demander une exécution et suivre le statut dans **Automatisations**. Pour une activation admissible, contrôler le brouillon dans **Activation** et dans Gmail.

| Symptôme | Où regarder |
|---|---|
| L’Assistant affiche un résultat inattendu | Ouvrir la fiche concernée ou vérifier la commande et son statut dans Automatisations |
| Demande en attente, sans heure de démarrage | Vérifier que le Mac est connecté, que n8n tourne et que le lecteur est actif |
| W2 termine sans nouvelle note | Regarder combien de fiches sont prêtes et vérifier qu’une autre exécution n’a pas déjà traité le lot |
| W3 termine sans brouillon | Vérifier le niveau, la preuve, l’e-mail sourcé et l’existence d’un premier brouillon |
| Erreur OpenAI 429 | Inspecter le nœud de recherche et les limites de débit du projet OpenAI |
| Trace détaillée indisponible | Vérifier la conservation des données d’exécution n8n et le service local de synchronisation |

### Dernier passage de référence

Le lot terminé le **10 décembre 2026 à 18 h 40** a porté le CRM à **848 cabinets collectés, 147 notés et 12 brouillons Gmail au total**. Par rapport à la capture précédente, cela représente **18 cabinets collectés et 10 notés de plus**, avec zéro nouveau brouillon. Son coût OpenAI estimé d’après les journaux est de **0,44 $**, dont **0,40 $ pour 40 appels de recherche web**. C’est une mesure de ce passage et le coût dépend du volume de recherche et des réponses.

## Alignement avec le cours

[Brief RevOps, choix de conception et matrice de recette](ALIGNEMENT-COURS.md).
