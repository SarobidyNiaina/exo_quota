#!/bin/bash


ajout_cron()
{
        cmd=$(realpath "$0")   # Chemin absolu du script courant
        option="0 7 * *  *"
        crontab -l 2>/dev/null | grep -F "$cmd" >/dev/null
        if [ "$?" -ne 0 ]; then
                (crontab -l 2>/dev/nul; echo  "$option $cmd") |  crontab -
                echo "ajout reussie"
        fi
}


creation_quota_home() 
{
    home="/home"
    uid=$(grep " $home " /etc/fstab | awk '{print $1}')

    if [ -z "$uid" ]; then
        echo "Erreur: /home n'a pas de ligne dans /etc/fstab."
    exit 1
    fi
    #Vérifier si usrquota et grpquota sont déjà présents
    FSTAB_LINE=$(grep " $home " /etc/fstab)
    if [[ $FSTAB_LINE == *usrquota* && $FSTAB_LINE == *grpquota* ]]; then
       echo "Quotas déjà configurés pour $home"
    else
    #Ajouter usrquota et grpquota dans /etc/fstab
            echo "Ajout de usrquota,grpquota à /etc/fstab..."
            sed -i "\| $home | s/defaults/defaults,usrquota,grpquota/" /etc/fstab
    fi
    #monter la partition
    mount -a
    mount -o remount "$home"
    #lancer les checks quotas
    quotacheck -cugm "$home"
    chmod 600 "$home/aquota.user" "$home/aquota.group"
    #activer quotas
    quotaon "$home"
    #recuperer liste des users
    USERS=$(repquota "$home" | awk 'NR>4 && $1 !~ /^[+-]/ {print $1}')
        for i in $USERS
        do
            echo "Application du quota pour : $i"
            setquota -u "$i" 500M 700M 0 0 "$home"
        done
}


creation_inode_data() 
{
    data="/data"
    uid=$(grep " $data " /etc/fstab | awk '{print $1}')

    if [ -z "$uid" ]; then
        echo "Erreur: /data n'a pas de ligne dans /etc/fstab."
    exit 1
    fi
    #Vérifier si usrquota et grpquota sont déjà présents
    FSTAB_LINE=$(grep " $data " /etc/fstab)
    if [[ $FSTAB_LINE == *usrquota* && $FSTAB_LINE == *grpquota* ]]; then
       echo "Inodes déjà configurés pour $data"
    else
    #Ajouter usrquota et grpquota dans /etc/fstab
            echo "Ajout de usrquota,grpquota à /etc/fstab..."
            sed -i "\| $data | s/defaults/defaults,usrquota,grpquota/" /etc/fstab
    fi
    #monter la partition
    mount -o remount "$data"
    quotacheck -cugm "$data"
    chmod 600 "$data/aquota.user" "$data/aquota.group"
    quotaon "$data"
    #recuperer liste des users
    USERS=$(repquota "$data" | awk 'NR>4 && $1 !~ /^[+-]/ {print $1}')
        for i in $USERS
        do
            echo "Application de l'inode pour : $i"
            setquota -u "$i" 0 0 500 700 "$data"
        done
}


verif_quota_home2() 
{
    soft_limite=700000

    # Parcourt la liste des utilisateurs et leur utilisation
    repquota / | awk 'NR>4 {if($3>500000) print $1, $3}' | while read user used; do
    if [ "$used" -gt "$soft_limite" ]; then
        ajout_cron
        echo "$user depasse son quota ($used>$soft_limite)" | mail -s "Quota depassé /home" "$user"
    fi
    done
}

creation_quota_home
creation_inode_data
verif_quota_home2
