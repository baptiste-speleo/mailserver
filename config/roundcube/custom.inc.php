<?php
// Configuration complémentaire de Roundcube (chargée après la config générée par l'image).

$config['product_name'] = 'Webmail';
$config['language'] = 'fr_FR';
$config['timezone'] = 'Europe/Paris';

// Identifiant = adresse mail complète
$config['login_lc'] = 2;

// L'identité d'envoi est l'adresse de connexion (cohérent avec SPOOF_PROTECTION)
$config['identities_level'] = 3;

// Filtres et répondeur automatique (Sieve). %h = hôte IMAP de l'utilisateur.
$config['managesieve_host'] = 'tls://%h';
$config['managesieve_port'] = 4190;
$config['managesieve_vacation'] = 1;

// "Marquer comme spam" déplace dans le dossier Junk (Rspamd apprend de ce dossier)
$config['markasjunk_learning_driver'] = null;
$config['junk_mbox'] = 'Junk';

// Sécurité
$config['session_lifetime'] = 60;
$config['ip_check'] = true;
$config['use_https'] = true;
