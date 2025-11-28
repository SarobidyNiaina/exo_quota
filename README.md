# exo_quota
Script Bash automatisant la configuration et la gestion des quotas utilisateurs sous Linux.

## Description
Ce script configure automatiquement :
- Les **quotas blocs** sur `/home`  
- Les **quotas inodes** sur `/data`  
- La vérification et l’envoi d’alertes email en cas de dépassement  
- L’ajout automatique du script dans la **crontab** pour une exécution quotidienne

L’objectif est de simplifier l’administration des quotas sur des systèmes multi-utilisateurs.

### Exécuter en tant que root:
sudo ./mon_script_quota.sh
### Prérequis:
sudo apt install quota
sudo apt install mailutils

---

## Fonctionnalités

### 1.`creation_quota_home()`
Configure les quotas disques sur `/home` :

- Vérifie la présence d’une entrée `/home` dans `/etc/fstab`
- Ajoute les options `usrquota,grpquota` si absentes
- Remonte la partition et génère les fichiers `aquota.*`
- Active les quotas
- Applique à tous les utilisateurs :
  - **Soft limit : 500M**
  - **Hard limit : 700M**

### 2. `creation_inode_data()`
Configure les quotas inodes sur `/data` :

- Vérifie la présence d’une entrée dans `/etc/fstab`
- Ajoute `usrquota,grpquota` si nécessaire
- Active les quotas
- Applique :
  - **Soft inode limit : 500**
  - **Hard inode limit : 700**

### 3. `verif_quota_home2()`
Analyse l’utilisation des quotas sur `/home` :

- Vérifie si un utilisateur dépasse `700000` blocs (~700 MB)
- Envoie un email d’alerte :  
  **Sujet :** "Quota dépassé /home"  
- Ajoute automatiquement le script à la crontab s'il n’y figure pas déjà  
  (exécution tous les jours à 07h00)

### 4. `ajout_cron()`
Ajoute dans la crontab :

