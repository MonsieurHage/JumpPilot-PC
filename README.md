# Jump Pilot — PC (clavier / souris)

Contrôleur **PC Windows** pour les Parrot Jumping Sumo / Jumping Night / Jumping Race.
Fonctionne comme un jeu : **ZQSD (ou WASD)** pour rouler, souris pour les actions,
sans manette. Le PC doit être connecté au **Wi-Fi du robot** (pas d'Internet nécessaire).

## Prérequis
- Windows 10/11, Python 3.8+
- PC connecté au Wi-Fi du robot (adresse par défaut `192.168.2.1`)
- Sideloadly n'est **pas** nécessaire pour cette version PC.

## Installation (sur un nouveau PC)
```powershell
git clone https://github.com/MonsieurHage/JumpPilot-PC.git
cd JumpPilot-PC
pip install -r requirements.txt
python server.py
```
Puis ouvrir http://127.0.0.1:8000 dans le navigateur.

## Commandes
- **Z / ↑** : avancer
- **S / ↓** : reculer
- **Q / ←** : tourner à gauche
- **D / →** : tourner à droite
- **Espace** : STOP (roues à zéro)
- **J** : saut haut
- **K** : saut long
- **1 / 2 / 3** : posture Jumper / Kicker / Standing
- **+ / -** : vitesse ±
- Relâcher une touche de déplacement envoie STOP.

## Son
Le son du robot est **coupé par défaut** à la connexion (`AudioSettings.MasterVolume = 0`).
- Bouton **« Son coupé / Son activé »** : réactive ou recoupe les sons du robot.
- Bouton **« Bip »** : monte brièvement le volume, joue une courte animation sonore,
  puis recoupe le son (sauf si le son a été activé).

## Lancer l'interface (serveur en mémoire)
Double-cliquer sur **`JumpPilot.vbs`** :
- démarre le serveur Python en arrière-plan, **sans fenêtre** et sans rien installer (`pythonw -B`, tout en mémoire) ;
- ouvre automatiquement **http://127.0.0.1:8000** dans le navigateur par défaut.

Si le serveur tourne déjà, il réutilise l'instance existante.

## Accès depuis n'importe quel navigateur (tunnel public)
Double-cliquer sur **`JumpPilot-Partout.vbs`** :
- démarre le serveur local en mémoire (comme ci-dessus) ;
- lance un tunnel **Cloudflare** sortant (aucun port à ouvrir, aucun droit admin) ;
- ouvre la page locale, **copie l'URL publique dans le presse-papiers** et l'affiche
  dans le panneau (« Partout : … »).

L'URL a la forme `https://….trycloudflare.com` et fonctionne depuis **n'importe
quel navigateur / appareil**, y compris hors du réseau local. Elle peut mettre
20 à 40 secondes à devenir accessible après le démarrage. Elle change à chaque
lancement et n'est pas protégée par mot de passe : toute personne qui possède le
lien peut piloter le robot.

Pour arrêter le serveur **et** le tunnel : double-cliquer sur **`Arreter-JumpPilot.vbs`**.
Le mode local (`JumpPilot.vbs`) coupe automatiquement un tunnel resté actif.

## Accès depuis un téléphone sur le Wi-Fi du robot
Le serveur écoute sur toutes les interfaces (`0.0.0.0`) et affiche ses adresses
dans le panneau (« Accès : … ») et au démarrage. Avec le PC connecté au Wi-Fi du
robot, l'adresse est en général **http://192.168.2.2:8000**.

> Windows Defender pare-feu peut bloquer les connexions entrantes venant d'un
> autre appareil. Sans droits administrateur, il n'est pas possible d'ajouter la
> règle d'autorisation : dans ce cas, l'accès reste limité à ce PC.

## Hébergement sur GitHub Pages
L'interface seule (`static/index.html`) peut être hébergée sur GitHub Pages,
mais le pilotage réel nécessite le serveur Python local (pont vers le robot).
Le dépôt contient tout le nécessaire pour cloner et relancer sur n'importe quel PC.
"