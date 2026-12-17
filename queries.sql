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

-- réservations d'un client avec modèle et immatriculation
SELECT 

