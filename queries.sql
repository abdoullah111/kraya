USE kraya;
-- véhicules disponibles aujourd'hui ?
SELECT v.immatriculation, v.marque, v.modele
FROM vehicules AS v 
WHERE NOT EXISTS (
    SELECT 1 FROM reservations AS r
    WHERE r.vehicule_id = v.id AND r.date_debut <= CURDATE() AND CURDATE() < r.date_fin AND r.statut IN ('en_attente', 'confirmee', 'en_cours')
)
AND NOT EXISTS (
    SELECT 1
    FROM entretiens AS e
    WHERE e.vehicule_id = v.id
      AND e.date_prevue = CURDATE()
      AND e.date_realisee IS NULL
);

-- 2. Quelles sont les réservations d'un client avec le modèle et l'immatriculation du véhicule ?
SELECT r.id AS reservation_id,
       r.date_debut,
       r.date_fin,
       r.statut,
       v.modele,
       v.immatriculation
FROM reservations AS r
JOIN clients AS c ON c.id = r.client_id
JOIN vehicules AS v ON v.id = r.vehicule_id
WHERE c.telephone = '0612345601'
ORDER BY r.date_debut;

-- 3. Quel est le chiffre d'affaires encaissé chaque mois ?
SELECT DATE_FORMAT(date_paiement, '%Y-%m') AS mois,
       SUM(montant) AS chiffre_affaires_centimes
FROM paiements
GROUP BY DATE_FORMAT(date_paiement, '%Y-%m')
ORDER BY mois;

-- 4. Quels clients n'ont jamais effectué de réservation ?
SELECT c.id, c.nom, c.prenom, c.telephone
FROM clients AS c
LEFT JOIN reservations AS r ON r.client_id = c.id
WHERE r.id IS NULL;

-- 5. Quels véhicules ont un prix journalier supérieur à la moyenne ?
SELECT immatriculation, marque, modele, prix_jour_centimes
FROM vehicules
WHERE prix_jour_centimes > (
    SELECT AVG(prix_jour_centimes)
    FROM vehicules
)
ORDER BY prix_jour_centimes DESC;
