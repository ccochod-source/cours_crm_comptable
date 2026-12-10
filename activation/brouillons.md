# Générer les brouillons d'activation

> V1, 9 décembre 2026. **Règle permanente : rien n'est envoyé sans la validation d'un associé.** Pour la démo, **rien n'est envoyé** : les messages restent en brouillon (table
> `brouillons_activation`, statut `brouillon`). Toute suite simulée (envoi, réponse) est marquée `envoye_fictif`
> et signalée comme fictive dans la présentation.

## 1. D'où viennent les données

La vue `v_leads_a_activer` (migration `20261209130000_activation_brouillons.sql`) rassemble pour chaque cabinet
noté 70 ou plus : le cabinet, son meilleur contact (email direct d'abord, puis téléphone), la dernière évaluation
avec ses justifications et sources, le niveau (N1, N2, N3) et deux drapeaux, `a_verifier` (couverture sous 70 points)
et `email_disponible`.

```sql
select * from public.v_leads_a_activer order by score desc;
```

## 2. Règles d'un bon brouillon (reprises de la passation)

1. **L'affirmation principale renvoie à une source** : une justification de l'évaluation et son URL, ou l'`url_source`
   du contact. La source est recopiée dans `source_principale`.
2. **Une prochaine étape concrète** : un créneau de 20 minutes (N1), un atelier de 45 minutes autour d'un
   pré-diagnostic (N2), une démo Dust sur leurs propres documents (N3).
3. **Un gain annoncé demande une mesure** : pas de « vous gagnerez 30 % » sans mesure. On propose plutôt *ce qu'on
   mesurera* pendant le pilote (temps pour retrouver une procédure, nombre de questions répétées aux associés…).
4. Le cas d'usage Dust vient de la justification `adequation_dust` ; à défaut, de `besoin_metier`.
5. Vouvoiement, moins de 90 mots, un seul appel à l'action, signature **Orion**, mention de l'origine des données
   et lien de désinscription en pied d'email.
6. Si `email_disponible` est faux : pas d'email, une tâche d'appel (le téléphone direct publié) ou une approche LinkedIn.
7. Tout brouillon est relu par un associé avant de passer à `valide` ; si `a_verifier` est vrai, la relecture vérifie aussi les sources.
8. Seuls les messages `valide` peuvent être envoyés. Aucune étape de n8n n'envoie un message `brouillon`.

## 3. Modèle d'email 1 par niveau

Les `{ }` sont remplis par `@activateur` (voir `agents-dust.md`) à partir de la ligne de la vue.

**N1 (70 à 80)**

> Objet : {sujet tiré du besoin métier, 4 à 6 mots}
>
> Bonjour {civilité + nom du contact},
>
> {Une phrase qui cite le fait sourcé, ex. « Votre site indique que vos équipes suivent un guide interne de plus de
> cent procédures. »}
>
> Chez Orion, nous déployons Dust dans les cabinets comptables pour {cas d'usage, ex. « que chaque collaborateur
> retrouve la bonne procédure en posant sa question, sans solliciter un associé »}.
>
> Vingt minutes pour vous le montrer sur un exemple proche du vôtre ? {lien agenda}
>
> {Signature} · Orion

**N2 (81 à 90)** : même structure, deux faits sourcés au lieu d'un, et l'annonce d'un pré-diagnostic d'une page
(« 3 usages de Dust sur vos propres documents, et ce que nous mesurerions pendant un pilote »), à parcourir en 45 minutes.

**N3 (91 à 100)** : écrit et signé par un des deux associés, de pair à pair. Propose une démo Dust branchée sur un
échantillon de leurs documents publics (site, plaquette, guides en ligne) et un pilote avec un indicateur mesuré.

## 4. Enregistrement

`@activateur` rend un JSON ; n8n (ou un associé à la main pour la démo) insère une ligne par message :

```sql
insert into public.brouillons_activation
  (cabinet_id, contact_id, evaluation_id, niveau, etape, canal, objet, corps, source_principale, genere_par)
values (:cabinet_id, :contact_id, :evaluation_id, 'N1', 'J1', 'email', :objet, :corps, :source, 'dust:@activateur');
```

La contrainte d'unicité (cabinet, évaluation, étape, canal) évite de générer deux fois le même brouillon.
Le nombre de lignes de cette table alimente le compteur « brouillons générés » du futur dashboard.
