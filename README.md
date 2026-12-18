# Kraya — Base de données de location de voitures

Projet individuel réalisé par Abdoullah Bahny à YouCode Nador.

Kraya modélise la gestion d’une agence fictive de location de voitures à Nador. La base permet de suivre les clients, les véhicules, les réservations, les paiements et les entretiens. Les données du jeu d’essai sont fictives.

## Installation et exécution

Le projet utilise MySQL et des requêtes SQL statiques. Ouvrir un terminal dans le dossier du projet, puis lancer le client MySQL.

```bash
mysql -u root -p
```

Dans le client MySQL, exécuter les scripts dans cet ordre sur une base neuve.

```sql
SOURCE schema.sql;
SOURCE seed.sql;
SOURCE queries.sql;
```

| Fichier | Rôle |
|---|---|
| `schema.sql` | Création de la base `kraya`, des tables et des contraintes. |
| `seed.sql` | Insertion des données nettoyées dans l’ordre des dépendances. |
| `queries.sql` | Requêtes métier numérotées et commentées. |
| `docs/erd.png` | Export du diagramme entité-association. |

Les identifiants utilisés dans les insertions de paiements ont été vérifiés dans la base de développement. Ils correspondent à l’ordre d’insertion des réservations sur une base neuve. Si les réservations existent déjà avec d’autres identifiants, retrouver chaque `reservation_id` à partir du téléphone du client et de la date de début du séjour avant d’insérer les paiements.

## Modèle de données

Toutes les tables possèdent une clé primaire `id` de type `INT` avec `AUTO_INCREMENT`.

| Table | Attributs et types, hors `id` |
|---|---|
| `clients` | `nom` et `prenom` en `VARCHAR(50)`, `telephone` en `VARCHAR(10)`, `email` en `VARCHAR(150)`, `ville` et `source` en `VARCHAR(50)`, `date_permis` en `DATE`, `remarque` en `TEXT`. |
| `vehicules` | `immatriculation` et `carburant` en `VARCHAR(20)`, `marque` et `modele` en `VARCHAR(50)`, `couleur` en `VARCHAR(30)`, `annee`, `prix_jour_centimes` et `kilometrage` en `INT`. |
| `reservations` | `client_id` et `vehicule_id` en `INT`, `date_debut`, `date_fin` et `date_creation` en `DATE`, `prix_jour_centimes` et `caution_centimes` en `INT`, `statut` en `VARCHAR(10)` et `note` en `VARCHAR(150)`. |
| `paiements` | `reservation_id` et `montant` en `INT`, `date_paiement` en `DATE`, `mode` en `VARCHAR(20)`. |
| `entretiens` | `vehicule_id` et `cout_centimes` en `INT`, `type` en `VARCHAR(50)`, `date_prevue` et `date_realisee` en `DATE`, `detail` en `TEXT`. |

### Relations et cardinalités

| Relation | Cardinalité | Clé étrangère |
|---|---|---|
| Client → Réservations | Un client peut avoir de zéro à plusieurs réservations. Chaque réservation a un seul client. | `reservations.client_id` |
| Véhicule → Réservations | Un véhicule peut avoir de zéro à plusieurs réservations. Chaque réservation concerne un seul véhicule. | `reservations.vehicule_id` |
| Réservation → Paiements | Une réservation peut recevoir zéro à plusieurs paiements. Chaque paiement concerne une seule réservation. | `paiements.reservation_id` |
| Véhicule → Entretiens | Un véhicule peut avoir de zéro à plusieurs entretiens. Chaque entretien concerne un seul véhicule. | `entretiens.vehicule_id` |

![ERD de Kraya](docs/erd.png)

### Choix de modélisation

1. **Table d’association `reservations`.** Au fil du temps, un client peut réserver plusieurs véhicules et un véhicule peut être réservé par plusieurs clients. Cette relation N:N passe par `reservations`, qui stocke aussi les dates, le statut et le tarif de chaque location.
2. **Clés étrangères.** Les réservations utilisent `client_id` et `vehicule_id` pour retrouver les données du client et du véhicule. Chaque paiement référence une réservation existante. Ces liens évitent les références orphelines.
3. **Contraintes `CHECK`.** MySQL contrôle la cohérence des dates et les bornes des montants lors des insertions et des modifications.
4. **Tarif propre à la réservation.** Le prix journalier convenu est conservé dans `reservations`. Une modification du tarif dans `vehicules` ne change ainsi pas les anciennes réservations.

## Formats et contraintes d’intégrité

| Élément | Règle |
|---|---|
| Dates | Format `AAAA-MM-JJ`. La date de fin d’une réservation doit être strictement postérieure à sa date de début. |
| Montants | Entiers en centimes. Prix journalier de `20000` à `80000`, caution de `0` à `500000`, paiement strictement positif et coût d’entretien positif ou nul. |
| Téléphone | Format `06XXXXXXXX`, obligatoire et unique. |
| Immatriculation | Format `12345-A-6`, obligatoire et unique. |
| Champs essentiels | `NOT NULL` sur les champs obligatoires, dont les clés étrangères. |
| Début d’une réservation | `UNIQUE (client_id, date_debut)` empêche un client d’avoir deux réservations qui commencent le même jour. |
| Statut | `en_attente` par défaut. Valeurs autorisées : `en_attente`, `confirmee`, `en_cours`, `terminee`, `annulee`. |
| Mode de paiement | `especes`, `carte` ou `virement`. |
| Suppression d’une réservation | `ON DELETE CASCADE` supprime les paiements associés. |
| Suppression d’un véhicule référencé | La clé étrangère bloque la suppression pour préserver l’historique. |

### Détection des doubles réservations

La requête suivante détecte les chevauchements entre réservations non annulées d’un même véhicule. La date de fin correspond au jour de retour et est exclue de la période occupée. Le résultat attendu pour le jeu nettoyé est une liste vide.

```sql
SELECT a.vehicule_id, a.id AS reservation_1, b.id AS reservation_2
FROM reservations AS a
JOIN reservations AS b
    ON b.vehicule_id = a.vehicule_id
   AND a.id < b.id
WHERE a.statut <> 'annulee'
  AND b.statut <> 'annulee'
  AND a.date_debut < b.date_fin
  AND b.date_debut < a.date_fin;
```

## Nettoyage des CSV

| Ligne ou champ | Traitement |
|---|---|
| Client `C03b` | Écarté. Une fois les espaces du téléphone retirés, le numéro correspond au client `C03`. |
| Réservation `R023` | Écartée. Elle duplique `R014`. |
| Réservation `R024` | Écartée. Pour le véhicule `60342-A-6`, ses dates chevauchent celles de `R016`. |
| Réservation `R025` | Écartée. En lisant `12/11/2026` au format `JJ/MM/AAAA`, la date de début est postérieure à la date de fin. |
| Paiement `P018` | Corrigé. `400 DH` ont été convertis en `40000` centimes. |
| Entretien `E10` | Écarté. L’assurance a été considérée comme une démarche administrative. |
| `ref_carnet`, `ref`, `ref_reservation` | Références utilisées pour identifier ou rapprocher les lignes des CSV. Les tables disposent de leurs propres identifiants. |
| `telephone_client` et `immatriculation` dans les CSV liés | Utilisés pour retrouver les clés étrangères `client_id` et `vehicule_id`. |
| `source`, `remarque`, `note`, `detail` | Conservés comme informations facultatives. Les valeurs vides sont converties en `NULL`. |
| Dates manquantes | `date_realisee` vaut `NULL` pour un entretien prévu sans date de réalisation. La date de création des réservations est absente du CSV. |

## Jeu d’essai et tests

| Table | Lignes dans `seed.sql` | Minimum demandé |
|---|---:|---:|
| `clients` | 10 | 8 |
| `vehicules` | 6 | 6 |
| `reservations` | 22 | 20 |
| `paiements` | 18 | 12 |
| `entretiens` | 9 | 8 |

**Test observé.** MySQL a renvoyé l’erreur `1062` à la réinsertion de l’immatriculation `48213-A-6`. La contrainte `UNIQUE` a refusé le doublon.

Pour reproduire le test pendant la démo, exécuter cette requête séparément après le chargement du jeu d’essai.

```sql
INSERT INTO vehicules (
    immatriculation, marque, modele, annee, carburant, couleur,
    prix_jour_centimes, kilometrage
)
VALUES ('48213-A-6', 'Dacia', 'Logan', 2021, 'diesel', 'blanc', 25000, 45200);
```

Le test de suppression d’un véhicule référencé doit provoquer un refus de la clé étrangère. Conserver les captures des résultats observés pour la démo.

## Requêtes métier

| Nº | Question | Notion SQL |
|---:|---|---|
| 1 | Quels véhicules sont disponibles aujourd’hui ? | `NOT EXISTS`, `CURDATE()` |
| 2 | Quelles sont les réservations d’un client avec le modèle et l’immatriculation ? | `INNER JOIN`, `WHERE` |
| 3 | Quel est le chiffre d’affaires encaissé par mois ? | `SUM`, `DATE_FORMAT`, `GROUP BY` |
| 4 | Quels clients n’ont jamais effectué de réservation ? | `LEFT JOIN`, `IS NULL` |
| 5 | Quels véhicules ont un tarif journalier supérieur à la moyenne ? | Sous-requête, `AVG` |
| 6 | Combien y a-t-il de réservations par statut ? | `COUNT`, `GROUP BY` |
| 7 | Quels clients ont plus de deux réservations ? | `COUNT`, `GROUP BY`, `HAVING` |
| 8 | Quel montant a été encaissé par véhicule ? | Jointures, `SUM` |
| 9 | Quels entretiens sont prévus dans les 30 prochains jours ? | `CURDATE()`, `DATE_ADD` |
| 10 | Quels sont les trois véhicules les plus loués ? | `COUNT`, `ORDER BY`, `LIMIT` |

La requête de disponibilité considère qu’une réservation `en_attente`, `confirmee` ou `en_cours` occupe le véhicule du début de la réservation jusqu’à la veille du retour. Elle exclut aussi les véhicules dont un entretien est prévu aujourd’hui et reste à réaliser. Le chiffre d’affaires est calculé à partir de la date réelle des paiements.