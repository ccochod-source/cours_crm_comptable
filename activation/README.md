# Activation des leads scorés : de « score n8n » à « client payant »

> V1.1, 9 décembre 2026, brouillon à valider. Équipe : 2 associés (vous et votre associé), offre et prix factices (projet de cours). Les hypothèses sont marquées **[H]** et regroupées en section 8.
> Fichiers liés :
> - [`niveaux-et-sequences.md`](niveaux-et-sequences.md) : les 3 niveaux, séquences jour par jour et messages types.
> - [`agents-dust.md`](agents-dust.md) : les 3 agents Dust (configuration et instructions à coller).
> - [`brouillons.md`](brouillons.md) : comment générer les brouillons d'emails à partir de `contacts` et `evaluations`.
> - [`../supabase/migrations/20261209130000_activation_brouillons.sql`](../supabase/migrations/20261209130000_activation_brouillons.sql) : vue des leads à activer et table des brouillons (proposition, non appliquée).
> - [`../marque/`](../marque/) : nom (Orion) et logo.

## 1. Périmètre

Le workflow n8n de l'associé **récupère et score** les leads (cabinets comptables) sur 100. Ce dossier couvre
**tout ce qui se passe après le score** : trouver la bonne personne et ses coordonnées, choisir le niveau
d'activation, dérouler la séquence, réagir aux réponses, et amener le lead jusqu'à la signature.

| Score | Niveau | Promesse | Qui envoie |
| --- | --- | --- | --- |
| < 70 | Hors activation | Nurturing (contenus), re-score à 90 jours | Brouillons validés par un associé |
| **70 à 80** | **N1 « Éveil »** | Message personnalisé sur 1 signal, contenu utile, invitation à une démo courte | Brouillons préparés automatiquement, **chaque envoi validé** par un associé |
| **81 à 90** | **N2 « Diagnostic »** | Pré-diagnostic IA écrit pour ce cabinet, vidéo perso, appel | Un des deux associés, propriétaire du lead ; brouillons préparés par l'IA |
| **91 à 100** | **N3 « Grand jeu »** | Démo sur leurs propres outils, plusieurs décideurs, rencontre physique, offre pilote | Les deux associés (un « signe », l'autre fait le terrain), tout envoyé à la main |

> **Seuil d'entrée : 70** (confirmé par Amaury le 9 décembre 2026, appliqué au score de la table `evaluations`).

## Règle n°1 : rien ne part sans validation

Décision d'Amaury (9 décembre 2026) : **tout part en brouillon, aucun message n'est envoyé sans la validation d'un
associé**, à tous les niveaux, y compris le N1 et les relances. Concrètement :

- n8n et Dust **génèrent** les messages, ils ne les envoient jamais ;
- chaque message est enregistré avec le statut `brouillon` ;
- un associé le relit, le corrige si besoin, et le passe en `valide` ;
- seul un message `valide` peut être transmis à l'outil d'envoi (lemlist) ; l'envoi réel le passe en `envoye` ;
- les relances suivent la même règle : une relance prévue à J6 devient un brouillon à valider à J6, pas un envoi.

## 2. Architecture

```
[n8n workflow 1 : collecte + enrichissement]  ──►  Supabase : cabinets, contacts
[n8n workflow 2 : notation]                    ──►  Supabase : evaluations (score /100, points_evalues)
        │
        ▼  vue v_leads_a_activer (score ≥ 70, dernière évaluation, meilleur contact)
[n8n workflow 3 : activation]  (à construire)
  1. Garde-fous  ── adéquation Dust faible, pas de contact, opposition, opt-out, opportunité déjà ouverte ──► stop
  2. Routage     ── score ──► N1 / N2 / N3
  3. Compléter le contact si besoin (cascade, section 4)
  4. Rédaction   ── Dust @activateur (+ @dossier-compte en N2/N3) ──► table brouillons_activation
  5. Validation  ── chaque message reste en brouillon (statut « brouillon ») jusqu'au clic « valider » d'un associé
  6. Envoi       ── seulement après validation : lemlist (email + LinkedIn) ; en démo, rien ne part
  7. Écoute      ── réponses, clics, RDV ──► Dust @tri-reponses ──► opportunites.etape
```

**Pourquoi n8n plus Dust :** la collecte et la notation sont déjà dans n8n et Supabase. La séquence doit attendre des
jours et écouter des événements, ce que n8n fait bien. Dust écrit (messages, pré-diagnostic, tri des réponses), et
c'est aussi ce que nous vendons : les prospects voient le produit à l'œuvre. **[H]** n8n appelle Dust par son API.

## 3. Interface avec la notation (Supabase)

L'activation lit la **dernière évaluation** de chaque cabinet dans `evaluations`, pas un webhook.

| Donnée | Où | Usage |
| --- | --- | --- |
| `score` (0 à 100) | `evaluations` | Choix du niveau |
| `points_evalues` (0 à 100) | `evaluations` | Couverture : sous 70 points évalués, un humain valide avant envoi |
| `besoin_metier`, `adequation_dust`… (0, 1, 2 ou vide) | `evaluations` | Choix de l'angle du message |
| `justifications` (texte + source par critère) | `evaluations` | **Seule matière autorisée** pour l'accroche : chaque affirmation doit renvoyer à une source |
| `nom`, `fonction`, `email_professionnel`, `telephone_professionnel`, `url_source` | `contacts` | Destinataire, et preuve que le canal est publié |
| `nom`, `site_web`, `ville`, `donnees_officielles` | `cabinets` | Contexte (effectif, établissements) |
| `etape` | `opportunites` | Ne pas relancer un cabinet déjà en cours |

**Règles de routage :**

| Règle | Effet |
| --- | --- |
| 70 ≤ score ≤ 80 | N1 |
| 80 < score ≤ 90 | N2 (le score a une décimale : 80,5 compte en N2) |
| score > 90 | N3 |
| `adequation_dust` = 0 (faible) | Pas d'activation, même à 70 ou plus : aucun cas d'usage Dust crédible à proposer **[H]** |
| Aucun contact avec email ou téléphone direct | Pas de brouillon email, tâche « trouver le contact » |
| `points_evalues` < 70 | Même niveau, brouillon marqué « à vérifier » |
| Demande entrante | +1 niveau |
| Nouvelle évaluation plus haute pendant une séquence | Bascule au niveau supérieur |

Exemple du dépôt : **AGAKAM, 80/100 avec les cinq critères évalués → N1**. À 80,5 il passerait en N2.

## 4. Trouver le contact (enrichissement en cascade)

Ordre d'appel, on s'arrête dès qu'on a une donnée vérifiée. Les outils cités sont des exemples **[H]**.

| Étape | Donnée | Source |
| --- | --- | --- |
| 1 | Dirigeants légaux (noms, qualité) à partir du SIREN | API Recherche d'entreprises (data.gouv) ou Pappers |
| 2 | Inscription à l'Ordre, adresse et standard du cabinet | Annuaire de l'Ordre des experts-comptables |
| 3 | Bon décideur selon le persona (associé gérant, associé innovation, directeur de production) | Site « équipe », LinkedIn, table `contacts` |
| 4 | URL LinkedIn du décideur | Recherche web, ou déjà fournie par n8n |
| 5 | Email professionnel vérifié | Dropcontact (français, pensé RGPD) ou équivalent ; à défaut, motif du domaine + vérification |
| 6 | Téléphone direct (N2 et N3 seulement) | Kaspr ou Lusha ; sinon standard du cabinet |
| 7 | 2e et 3e contacts (N3 seulement) | Directeur de production, responsable transformation, office manager |

**Garde-fous :**
- Email non vérifié = pas d'email, la séquence démarre par LinkedIn.
- Aucun contact trouvé = tâche humaine « trouver le contact » sous 48 h, le lead n'est pas perdu.
- **RGPD :** la prospection B2B par email est possible sur l'intérêt légitime si le message est lié à la fonction de
  la personne, indique d'où viennent ses données et propose une désinscription simple. Les désinscriptions sont
  synchronisées dans le CRM et bloquent tout envoi futur.

## 5. Déclencheurs et règles d'arrêt

| Événement | Action |
| --- | --- |
| Lead entrant validé | Démarrage séquence du niveau, création du deal CRM |
| Réponse reçue | **Pause immédiate** de la séquence, tri par @tri-reponses (intéressé, pas maintenant, pas la bonne personne, non, désinscription) |
| Réponse « intéressé » | Notification Slack au propriétaire du lead, proposition de créneaux, deal → « RDV à fixer » |
| Réponse « pas maintenant » | Sortie de séquence, rappel (tâche) à la date évoquée, nouveau brouillon à valider (défaut 90 jours) |
| Réponse « pas la bonne personne » | Enrichissement du contact indiqué, reprise de la séquence avec mention de la recommandation |
| Désinscription ou « non » | Arrêt définitif, opt-out dans le CRM |
| RDV pris (lien d'agenda) | Arrêt de séquence, préparation du RDV par @dossier-compte |
| 3 ouvertures ou un clic sur le contenu sans réponse | N1 : tâche d'appel au propriétaire ; N2 et N3 : appel dans la journée |
| Bounce email | Ré-enrichissement, bascule sur LinkedIn |
| Fin de séquence sans réponse | Nurturing mensuel, re-score à 90 jours |
| Nouveau signal fort détecté par n8n (offre d'emploi IA, post de l'associé) | Message « rebond » ad hoc, même hors séquence |

## 6. Après le premier RDV : jusqu'au paiement

L'activation ne s'arrête pas au RDV. Étapes communes aux trois niveaux, avec ce que fait l'IA :

| Étape | Objectif | Aide IA |
| --- | --- | --- |
| RDV découverte (30 à 45 min) | Valider douleur, budget, décideur, calendrier | @dossier-compte prépare la fiche et 5 questions |
| Démo ciblée | Montrer 1 ou 2 cas d'usage sur leur logiciel (Pennylane, Cegid…) | Scénario de démo généré depuis les signaux |
| Proposition de pilote | Petit périmètre payant, 30 à 60 jours, objectif chiffré | Brouillon de proposition et calcul de ROI |
| Pilote | Prouver le gain (heures de saisie, délais de bilan) | Suivi hebdo, relances |
| Signature | Contrat annuel | Relances de signature |

## 7. Indicateurs à suivre

Taux de contact trouvé, taux de réponse et de RDV par niveau, délai score → premier contact (cible : N3 < 4 h
ouvrées, N2 < 24 h, N1 < 48 h), taux RDV → pilote, pilote → client, et surtout **taux de signature par tranche
de score**, pour vérifier que les 91-100 signent vraiment plus que les 70-80 et recalibrer la grille.

## 8. Hypothèses à valider

1. **Offre (projet de cours) :** déploiement de Dust dans les cabinets comptables, sous la marque **Orion**,
   avec un **pilote** sur un cas d'usage (ex. recherche dans les guides internes) comme porte d'entrée. Objectif : 12 contrats.
2. **CRM : Supabase** (tables `cabinets`, `contacts`, `evaluations`, `opportunites`), déjà en place.
3. **Outil d'envoi : lemlist** (recommandé, voir section 9).
4. **[H] Enrichissement :** Dropcontact pour l'email, Kaspr pour le téléphone. Coût par contact à vérifier.
5. **[H] Dust** est appelé depuis n8n par son API (une conversation par lead) ; à confirmer sur votre plan Dust.
6. **Équipe :** 2 associés, pas de commercial. Capacité plafonnée (section 9).
7. **[H] Volume :** quelques dizaines de leads ≥ 70 par mois ; au-delà des plafonds, file d'attente.
8. **Seuil de départ : 70**, confirmé.
9. Les cabinets fictifs de `/cabinets-fictifs` suivent l'ancienne grille (C1 à C5) : les tests se font désormais sur les vrais cabinets de Supabase.

## 9. Version à deux associés : outil et capacité

### Outil d'envoi recommandé : lemlist (offre Multichannel)

| Critère | lemlist | La Growth Machine | n8n + Gmail seul |
| --- | --- | --- | --- |
| Email + LinkedIn dans une même séquence | Oui (offre Multichannel) | Oui, dès l'offre Basic | Email seulement, LinkedIn à la main |
| Branchement n8n | **Nœud natif + déclencheur** (réponses, clics, désinscriptions) | Pas de nœud natif, API peu documentée | Natif |
| API | Incluse dans toutes les offres | Non précisée | — |
| Prix indicatif (à revérifier) | ~87 $/utilisateur/mois en annuel, ~109 $ en mensuel | ~60 €/identité/mois (Basic), sync CRM réservée à Ultimate | Gratuit |
| Essai | 14 jours, 200 crédits | 14 jours | — |

**Pourquoi lemlist :** toute l'orchestration est dans n8n, et lemlist est le seul des deux à avoir un nœud n8n natif
avec déclencheur. Le déclencheur est ce qui permet de mettre la séquence en pause dès qu'un prospect répond.
La Growth Machine est moins chère et très bonne sur LinkedIn, mais il faudrait bricoler l'intégration avec n8n.

**Pour un projet de cours :** l'essai de 14 jours suffit pour une démo. En réel, **un seul siège** suffit au début :
les messages validés du N1 et du N2 partent du compte d'un des deux associés.
**Dans lemlist, aucune campagne n'est lancée en automatique** : n8n crée les leads avec leurs messages en mode
« revue manuelle » (chaque étape attend une validation), ou n'envoie le lead dans la campagne qu'après validation dans Supabase. Le N3 part des boîtes mail et des
profils LinkedIn personnels, à la main. Ajoutez le second siège seulement si le volume l'exige.

**Ce qui va avec :** Supabase comme CRM (déjà là), Dropcontact pour l'email, Loom gratuit pour les vidéos, Calendly gratuit pour la prise de RDV, Slack (ou un email) pour les alertes.

### Répartition et plafonds à deux

| Niveau | Qui | Temps estimé par lead | Plafond de leads actifs en même temps [H] |
| --- | --- | --- | --- |
| N1 | Brouillons générés automatiquement ; un associé valide chaque message avant envoi (revue groupée chaque jour) | ~5 min | Pas de plafond |
| N2 | Un associé propriétaire (répartition alternée, ou par région) | ~1 h 30 | 8 par associé |
| N3 | Les deux : l'un écrit et signe, l'autre prépare la démo et appelle | ~5 h | 3 au total |

**Si un plafond est atteint :** le lead attend dans une file triée par score (le plus haut passe en premier), et
reçoit en attendant les deux premières touches du niveau inférieur pour ne pas laisser refroidir un lead chaud.

**Allégements par rapport à la V1 :** au N2, la vidéo n'est faite que si le prospect a ouvert le pré-diagnostic ;
au N3, l'envoi physique et la mise en relation client deviennent optionnels tant qu'il n'y a pas de cas client.

Sources prix : [comparatif lemlist (zeliq)](https://www.zeliq.com/blog/lemlist-pricing),
[comparatif La Growth Machine (prospeo)](https://prospeo.io/s/la-growth-machine-pricing),
[nœud lemlist n8n](https://docs.n8n.io/integrations/builtin/app-nodes/n8n-nodes-base.lemlist),
[déclencheur lemlist n8n](https://docs.n8n.io/integrations/trigger-nodes/n8n-nodes-base.lemlisttrigger).
