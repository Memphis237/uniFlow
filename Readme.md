# UniFlow

UniFlow est une application destinée à la communauté étudiante. Elle permet de proposer et de rechercher des services, d’échanger des messages et de participer à la vie du campus.

## Prérequis

- PHP avec les extensions PDO et PDO MySQL activées.
- MySQL ou MariaDB.
- Apache, par exemple avec WampServer.
- Node.js et npm pour Tailwind CSS, les outils de formatage et le serveur de messagerie.
- Composer pour installer les outils de formatage PHP.

## Installation

1. Clone le projet dans le dossier servi par Apache.
2. Copie `.env.example` vers `.env` à la racine du projet, puis remplace les valeurs d’exemple :

   ```dotenv
   DB_HOST=localhost
   DB_PORT=3306
   DB_NAME=uniflow
   DB_USER=root
   DB_PASSWORD=
   JWT_SECRET=remplacer_par_une_cle_aleatoire_de_32_caracteres_minimum
   SMTP_HOST=smtp.exemple.fr
   SMTP_PORT=587
   SMTP_USERNAME=ton-identifiant-smtp
   SMTP_PASSWORD=ton-mot-de-passe-smtp
   SMTP_ENCRYPTION=tls
   SMTP_FROM_EMAIL=no-reply@exemple.fr
   SMTP_FROM_NAME=UniFlow
   ```

   Remplace les paramètres SMTP d’exemple par ceux fournis par ton service de messagerie. Utilise une clé privée aléatoire d’au moins 32 caractères pour `JWT_SECRET`. Ne partage pas ces secrets.

3. Crée la base de données, puis importe `src/database/schema.sql`. Ce schéma contient déjà les tables et colonnes utilisées par l’application, notamment `Message_attachments` et `Messages.delivered_at`. Il n’est pas nécessaire de recréer ces éléments avec du SQL séparé.
   Si ta base existe déjà, exécute une seule fois `src/database/migrations/20261113_add_email_verification_codes.sql` pour créer la table dédiée aux codes de vérification.
4. Installe les dépendances JavaScript et génère le CSS Tailwind :

   ```bash
   npm install
   npm run css:build
   ```

5. Installe les outils de développement PHP :

   ```bash
   composer install
   ```

6. Démarre Apache et ouvre `public/index.php` depuis ton navigateur. Avec WampServer, l’adresse ressemble généralement à `http://localhost/uniFlow/public/`.

## Développement

Pour reconstruire automatiquement le CSS Tailwind à chaque changement des vues, lance :

```bash
npm run css:watch
```

Le fichier généré est `public/assets/css/app.css`. Les vues PHP et les fichiers JavaScript du dossier `public/assets/js` sont analysés pour inclure les classes Tailwind nécessaires.

Le serveur WebSocket sécurisé fonctionne séparément d’Apache. En local, `.env` utilise le certificat auto-signé de `certs/localhost-cert.pem` et sa clé `certs/localhost-key.pem` ; ils couvrent `localhost`, `127.0.0.1` et `::1`. Le certificat est ajouté au magasin de confiance de l’utilisateur Windows pour que le navigateur accepte `wss://localhost`. Ces fichiers sont ignorés par Git.

En production, ne déploie pas le certificat local. Obtiens un certificat valide pour ton domaine (par exemple avec Let's Encrypt), puis configure sur le serveur les chemins `WS_TLS_KEY_PATH` (`privkey.pem`) et `WS_TLS_CERT_PATH` (`fullchain.pem`) dans son `.env`. Configure aussi `WS_PUBLIC_HOST` avec le nom DNS couvert par le certificat, ou fixe `WS_PUBLIC_URL=wss://chat.example.com:8081`. Ouvre le port WSS choisi dans le pare-feu et vérifie que le certificat est renouvelé avant expiration.

Le port public WSS est `8081` par défaut. Le relais HTTP interne entre PHP et Node écoute uniquement sur `127.0.0.1:8082` par défaut (`WS_INTERNAL_PORT`) et n’est pas destiné à être exposé. Après configuration, lance le serveur dans un autre terminal :

```bash
npm run chat:ws
```

Le serveur refuse de démarrer sans certificat TLS et les clients navigateur utilisent toujours `wss://` (aucun repli vers `ws://`). La présence est diffusée à l’ouverture et à la fermeture des connexions WebSocket ; les compteurs non lus sont envoyés par WebSocket après un nouveau message ou sa lecture. Un appel HTTP authentifié sert uniquement à obtenir le ticket initial ou à reconnecter le socket. Si le relais est arrêté, l’application conserve une actualisation périodique du contenu des conversations.

Pour autoriser les pièces jointes de 8 Mo, configure `upload_max_filesize=8M` et `post_max_size=24M` dans le fichier `php.ini` utilisé par Apache, puis redémarre Apache.

## Tests automatisés

La suite utilise PHPUnit 11 et couvre les validations des messages, la création de services, les catégories du catalogue et la signature des jetons d'authentification. Lance tous les tests depuis la racine du projet :

```bash
composer install
composer test
```

Pour lancer uniquement les tests unitaires ou afficher la couverture (extension Xdebug requise) :

```bash
composer test:unit
composer test:coverage
```

Les tests actuels ne nécessitent ni base de données ni serveur WebSocket. Sur Windows, `npm.cmd test` lance également la suite si la commande `npm` est bloquée par la stratégie d'exécution PowerShell.

## Formatage du code

Le fichier `.editorconfig` définit les règles d’indentation partagées. Le code PHP suit PSR-12 et le JavaScript est formaté avec Prettier.

```bash
composer format:php
composer format:php:check
npm run format:js
npm run format:js:check
```

## Sécurité et comptes

Les mots de passe sont enregistrés avec `password_hash()` et vérifiés avec `password_verify()`. À l’inscription, l’adresse doit être vérifiée avec un code aléatoire à 6 chiffres envoyé par SMTP. La modification de l’adresse exige la vérification de l’adresse actuelle puis de la nouvelle adresse ; le changement de mot de passe est confirmé par un code envoyé à l’adresse enregistrée. Chaque code expire après 10 minutes, autorise 5 tentatives et peut être renvoyé toutes les 60 secondes. Les requêtes SQL passent par PDO et des requêtes préparées. Le jeton JWT est signé côté serveur et stocké dans un cookie `HttpOnly` avec `SameSite=Lax` pendant une heure. En production, utilise HTTPS afin que le cookie soit également marqué `Secure`.

Les nouveaux comptes reçoivent le rôle `student`. Pour attribuer les droits d’administration, modifie le rôle du compte concerné dans la table `Users`.
