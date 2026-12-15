CREATE DATABASE IF NOT EXISTS kraya;
USE kraya;

CREATE TABLE IF NOT EXISTS clients (
    id INT PRIMARY KEY AUTO_INCREMENT,
    nom VARCHAR(50) NOT NULL,
    prenom VARCHAR(50) NOT NULL,
    telephone VARCHAR(10) NOT NULL UNIQUE,
    email VARCHAR(150),
    ville VARCHAR(50),
    date_permis DATE,
    source VARCHAR(50),
    remarque TEXT,
    CHECK (telephone REGEXP '^06[0-9]{8}$'),
    CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+[.][A-Za-z]{2,}$')
);
CREATE TABLE IF NOT EXISTS vehicules(
    id INT PRIMARY KEY AUTO_INCREMENT,
    immatriculation VARCHAR(20) UNIQUE NOT NULL,
    marque VARCHAR(50) NOT NULL,
    modele VARCHAR(50) NOT NULL,
    annee INT NOT NULL,
    carburant VARCHAR(20),
    couleur VARCHAR(30),
    prix_jour_centimes INT NOT NULL,
    kilometrage INT NOT NULL,
    CHECK (immatriculation REGEXP '^[0-9]{5}-[A-Z]-[0-9]$'),
    CHECK (prix_jour_centimes BETWEEN 20000 AND 80000),
    CHECK (kilometrage >= 0)
);
CREATE TABLE IF NOT EXISTS reservations (
    id INT PRIMARY KEY AUTO_INCREMENT,
    client_id INT NOT NULL,
    vehicule_id INT NOT NULL,
    date_debut DATE NOT NULL,
    date_fin DATE NOT NULL, 
    prix_jour_centimes INT NOT NULL,
    caution_centimes INT NOT NULL,
    statut VARCHAR(10) NOT NULL DEFAULT 'en_attente',
    note VARCHAR(150),
    date_creation DATE NOT NULL DEFAULT (CURRENT_DATE),
    FOREIGN KEY (client_id) REFERENCES clients(id),
    FOREIGN KEY (vehicule_id) REFERENCES vehicules(id),
    CHECK (date_fin > date_debut),
    CHECK (prix_jour_centimes BETWEEN 20000 AND 80000),
    CHECK (caution_centimes BETWEEN 0 AND 500000),
    CHECK (statut IN ('en_attente', 'confirmee', 'en_cours', 'terminee', 'annulee')),
    UNIQUE (client_id, date_debut)
);
CREATE TABLE IF NOT EXISTS paiements (
    id INT PRIMARY KEY AUTO_INCREMENT,
    reservation_id INT NOT NULL,
    date_paiement DATE NOT NULL,
    montant INT NOT NULL,
    mode VARCHAR(20) NOT NULL,
    FOREIGN KEY (reservation_id) REFERENCES reservations(id) ON DELETE CASCADE,
    CHECK (montant > 0),
    CHECK (mode IN ('especes', 'carte', 'virement'))
);
CREATE TABLE IF NOT EXISTS entretiens (
    id INT PRIMARY KEY AUTO_INCREMENT,
    vehicule_id INT NOT NULL,
    type VARCHAR(50) NOT NULL,
    date_prevue DATE NOT NULL,
    date_realisee DATE,
    cout_centimes INT NOT NULL,
    detail TEXT,
    FOREIGN KEY (vehicule_id) REFERENCES vehicules(id),
    CHECK (cout_centimes >= 0)
);