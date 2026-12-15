# Mission 3 - GLPI : catégorie « Serveurs » et règle métier

**État : réalisé le 15/12/2026 (15 h 05 - 15 h 13) ; vérifié (priorité à corriger).**

Objectif : un ticket de la catégorie « Serveurs » est attribué automatiquement au groupe des techniciens, avec une priorité haute, sans que personne n'intervienne.

## Prévu
1. **GLPI** (`https://glpi.ad.jcorp`, compte `glpi`, source « Base interne GLPI ») → *Configuration* → *Intitulés* → *Catégories ITIL* : créer « Serveurs », visible dans l'interface simplifiée (celle des salariés).
2. Vérifier que le groupe des techniciens peut recevoir des tickets (option « Assigné » du groupe).
3. *Administration* → *Règles* → *Règles métier pour les tickets* : nouvelle règle, à l'ajout d'un ticket, si *Catégorie* = « Serveurs », alors *Groupe attribué* = techniciens et *Priorité* = Haute.
4. **Test** : un salarié (compte de l'AD) crée un ticket dans la catégorie « Serveurs ».

## Réalisé

1. Catégorie ITIL **« Serveurs »** (ID 1), visible dans l'interface simplifiée et pour une demande. Une catégorie ITIL est la catégorie d'un ticket : GLPI reprend le vocabulaire d'ITIL, le référentiel des bonnes pratiques du support.

   ![Catégorie Serveurs](images/15-glpi-categorie-serveurs.png)

2. **Groupe des techniciens** : GLPI n'a pas de groupe nommé « techniciens » ; ses groupes viennent de l'AD (un par service). Les techniciens de JCorp sont à la **DSI** : j'utilise **GG_DSI**, déjà « attribuable » (*Attribué à : Oui*), plutôt que de créer un groupe en double.

3. Règle métier **« Tickets Serveurs vers DSI »** (à l'ajout) : si *Catégorie est Serveurs*, alors *Groupe de techniciens = GG_DSI* et priorité imposée.

   ![Règle métier](images/16-glpi-regle-metier.png)

## Vérifié
- [x] Ticket « Test serveur BTS blanc » créé à 15 h 12 par un salarié de l'AD (Fernandes Joshua) dans la catégorie « Serveurs ».
- [x] Statut **En cours (Attribué)** dès la création, sans intervention : la règle a attribué le ticket.

  ![Ticket du salarié](images/17-glpi-ticket-salarie.png)

- [x] Acteurs : demandeur **Fernandes Joshua**, **Attribué à : GG_DSI**, ajouté par la règle.

  ![Ticket attribué à GG_DSI](images/18-glpi-ticket-attribue-gg-dsi.png)

- Priorité observée : **Très haute** (au lieu de « Haute » demandée) : j'avais choisi la mauvaise valeur dans l'action de la règle. Correction : action *Priorité → Haute*.
