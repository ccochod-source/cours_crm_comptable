# Brouillons d'activation : première série

> **BROUILLONS DE DÉMO, RIEN N'A ÉTÉ ENVOYÉ.** Générés le 9 décembre 2026 à partir de l'export Supabase en lecture seule
> (`/mnt/project-files/activation/donnees/supabase-leads.md`) : 3 cabinets notés. Statut de chaque message : `brouillon`.
> Les destinataires sont de vraies personnes : leurs noms et coordonnées restent dans Supabase et ne sont pas
> publiés dans ce dépôt public. Les `{ }` se remplissent depuis la table `contacts` au moment de la validation.

## Tri des cabinets

| Cabinet | Score | Couverture | Niveau | Décision |
| --- | ---: | ---: | --- | --- |
| AGAKAM | 80 | 100 | **N1** | Séquence N1 ci-dessous (80 pile reste en N1) |
| BDO Expertise Sociale & RH (C & S) | 67,5 | 90 | Sous le seuil | Pas d'activation. Un email de nurturing optionnel est proposé plus bas |
| AAGCL | 32,5 | — | Sous le seuil | Aucun contact, aucun brouillon |

---

## AGAKAM · N1 · {contact} (référente facturation électronique)

**Ce sur quoi s'appuient les messages**

| Affirmation | Source |
| --- | --- |
| Le manuel qualité prévoit une revue mensuelle des dossiers | `manuel_qualite.pdf`, p. 4 (évaluation, critère besoin métier) |
| AGAKAM configure une plateforme de facturation électronique pour ses adhérents | https://www.agakam.com/nos-prestations/facturation-electronique |
| Email professionnel publié | même page |

**Cas d'usage Dust proposé :** un assistant qui s'appuie sur le manuel qualité pour préparer les revues mensuelles
et rappeler les jalons fiscaux (critère adéquation Dust : fort).
**Points de vigilance :** le pouvoir d'achat de {contact} n'est pas établi, et aucune équipe pilote n'est attestée.
Le premier message vise donc une démo courte et une question sur qui piloterait, pas un pilote.

### J1 · Email 1 (accroche)

**Objet :** Votre revue mensuelle des dossiers

> Bonjour {Civilité Nom},
>
> Votre manuel qualité prévoit une revue mensuelle des dossiers. C'est un rendez-vous précieux, mais chronophage à
> préparer, surtout en pleine mise en place de la facturation électronique pour vos adhérents.
>
> Chez Orion, nous déployons Dust dans les cabinets : un assistant qui s'appuie sur vos propres procédures pour
> préparer ces revues et rappeler les jalons fiscaux à vos collaborateurs.
>
> Accepteriez-vous 20 minutes pour le voir sur un exemple proche du vôtre ? {lien agenda}
>
> {Prénom Nom} · Orion

*Pied d'email :* « Vos coordonnées professionnelles proviennent de la page publique agakam.com consacrée à la
facturation électronique. Pour ne plus recevoir nos messages, répondez simplement "stop". »

### J3 · LinkedIn (invitation, si le profil est trouvé)

> Bonjour {Civilité Nom}, j'ai lu votre page sur l'accompagnement de vos adhérents à la facturation électronique.
> Je travaille sur l'IA appliquée aux procédures des cabinets, et j'aimerais échanger avec vous.

*(219 caractères)*

### J6 · Email 2 (contenu utile)

**Objet :** Facturation électronique : ce qui change pour vos procédures

> Bonjour {Civilité Nom},
>
> Je partage une fiche de deux pages : comment un cabinet garde ses procédures à jour pendant la réforme de la
> facturation électronique, et ce qu'un assistant Dust peut prendre en charge, par exemple répondre aux questions
> récurrentes de l'équipe à partir du manuel qualité. {lien}
>
> Si un point vous parle, je vous le montre en 20 minutes.
>
> {Prénom Nom} · Orion

### J10 · LinkedIn (message, si l'invitation est acceptée)

> Merci pour la connexion. Une question : chez AGAKAM, qui prépare aujourd'hui les revues mensuelles prévues par le
> manuel qualité, vous ou les responsables de contrôle ?

### J14 · Email 3 (rupture)

**Objet :** Je referme le sujet

> Bonjour {Civilité Nom},
>
> Je ne veux pas encombrer votre boîte. Si la préparation des revues mensuelles devient un sujet en 2027, ou si
> quelqu'un d'autre chez AGAKAM suit ces questions, il vous suffit de répondre à ce message.
>
> Belles fêtes de fin d'année,
> {Prénom Nom} · Orion

**Ce qu'on mesurerait en pilote (à proposer seulement après un échange) :** le temps de préparation d'une revue
mensuelle, avant et après, sur 2 ou 3 collaborateurs. Aucun gain n'est annoncé avant cette mesure.

---

## BDO Expertise Sociale & RH (C & S) · hors activation (67,5)

Ce cabinet est sous le seuil de 70 : il n'entre pas en séquence. Un seul email de nurturing est proposé, à envoyer
seulement si vous décidez de faire une exception. Point d'attention : c'est une entité d'un grand réseau, et ses
outils peuvent être imposés par le groupe.

**Objet :** Votre plan de contrôle de paie

> Bonjour {Civilité Nom},
>
> Un plan de contrôle de paie est le type de document sur lequel un assistant Dust devient vite utile : l'équipe
> pose sa question et obtient le point de contrôle et la règle applicable, avec la source.
>
> Chez Orion, nous déployons Dust dans les cabinets. Si le sujet vous intéresse en 2027, je vous enverrai un exemple
> concret.
>
> {Prénom Nom} · Orion

*Source :* évaluation Supabase, critère adéquation Dust (plan de contrôle de paie). Contact publié sur
la page équipe publique du cabinet (URL dans `contacts.url_source`)

---

## Pour enregistrer ces brouillons dans Supabase (quand la table existera)

Une fois la migration `20261209130000_activation_brouillons.sql` appliquée, avec votre accord, on insère une ligne
par message dans `brouillons_activation`, statut `brouillon`, `genere_par = 'claude'`. Rien n'est écrit en base pour
l'instant.
