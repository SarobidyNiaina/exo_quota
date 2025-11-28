#/bin/bash


ajout_cron()
{
        cmd="/usr/local/sbin/quota.sh"
        option="0 7 * *  *"
        crontab -l 2>/dev/null | grep -F "$cmd" >/dev/null
        if [ "$?" -ne 0 ]; then
                (crontab -l 2>/dev/nul; echo  "$option $cmd") |  crontab -
                echo "ajout reussie"
        fi
}


creation_quota_home() 
{
    read -p "Entrez le chemin du point de montage (/home) : " home
        #recuperer UId
    read -p "Entrez la partition (/dev/sda2) : " part
    uid=$(blkid -s UUID -o value "$part")
    
    echo "UUID=$uid $home ext4 defaults,usrquota,grpquota 0 2" >> /etc/fstab
    #monter la partition
    mkdir -p "$home"
    mount -a
    mount -o remount "$home"
    #lancer les checks quotas
    quotacheck -cum "$home"
    quotacheck -cugm "$home"
    chmod 600 "$home/aquota.user" "$home/aquota.group"
    #activer quotas
    quotaon "$home"
    #recuperer liste des users
    USERS=$(repquota "$home" | awk 'NR>4 && $1 !~ /^[+-]/ {print $1}')
    read -p "Entrez le nom de l'utilisateur à limiter (ou ALL pour tous) : " user
       
    if [ "$user" = "ALL" ]; then
        for i in $USERS
        do
            echo "Application du quota pour : $i"
            setquota -u "$i" 500 700 0 0 "$home"
        done
    else
        echo "Application du quota pour $user"
        setquota -u "$user" 500 700 0 0 "$home"
    fi
}


creation_inode_data() 
{
    read -p "Entrez le chemin du point de montage (/data) : " data
        #recuperer UId
    read -p "Entrez la partition (/dev/sdb1) : " part
    uid=$(blkid -s UUID -o value "$part")
    
    echo "UUID=$uid $data ext4 defaults,usrquota,grpquota 0 2" >> /etc/fstab
    #monter la partition
    mkdir -p "$data"
    mount -a
    mount -o remount "$data"
    #lancer les checks quotas
    quotacheck -cum "$data"
    quotacheck -cugm "$data"
    chmod 600 "$data/aquota.user" "$data/aquota.group"
    #activer quotas
    quotaon "$data"
    #recuperer liste des users
    USERS=$(repquota "$data" | awk 'NR>4 && $1 !~ /^[+-]/ {print $1}')
    read -p "Entrez le nom de l'utilisateur à limiter (ou ALL pour tous) : " user

    if [ "$user" = "ALL" ]; then
        for i in $USERS
        do
            echo "Application du quota pour : $i"
            setquota -u "$i" 0 0 1000 1200 "$data"
        done
    else
        echo "Application du quota pour $user"
        setquota -u "$user" 0 0 1000 1200 "$data"
    fi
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
