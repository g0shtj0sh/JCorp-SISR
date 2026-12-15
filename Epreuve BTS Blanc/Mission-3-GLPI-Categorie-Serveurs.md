# Mission 3 - GLPI : catégorie « Serveurs » et règle métier

**État : à faire.**

Objectif : un ticket de la catégorie « Serveurs » est attribué automatiquement au groupe des techniciens, avec une priorité haute, sans que personne n'intervienne.

## Prévu
1. **GLPI** (`https://glpi.ad.jcorp`, compte `glpi`, source « Base interne GLPI ») → *Configuration* → *Intitulés* → *Catégories ITIL* : créer « Serveurs », visible dans l'interface simplifiée (celle des salariés).
2. Vérifier que le groupe des techniciens peut recevoir des tickets (option « Assigné » du groupe).
3. *Administration* → *Règles* → *Règles métier pour les tickets* : nouvelle règle, à l'ajout d'un ticket, si *Catégorie* = « Serveurs », alors *Groupe attribué* = techniciens et *Priorité* = Haute.
4. **Test** : un salarié (compte de l'AD) crée un ticket dans la catégorie « Serveurs ».

## Réalisé

*À compléter.*

## Vérifié
- [ ] Ticket créé par un salarié dans « Serveurs ».
- [ ] Ticket attribué au groupe des techniciens, priorité haute, sans intervention.

*Captures à ajouter.*
