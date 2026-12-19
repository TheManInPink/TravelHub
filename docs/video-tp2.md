# Vidéo de démonstration et remise du TP2

Ce document prépare la vidéo OBS du TP2 (8 à 10 minutes, sur la version déployée) et la remise finale (étiquette `v2.0` et archive). Il complète les sections « Production » et « Avant la démo et avant la correction » du README.

## 1. La veille de l'enregistrement

1. Lancer le parcours de production (`frontend/e2e/production.spec.ts`, voir le README), puis `.\scripts\reset-demo.ps1`. Les dates de `seed_demo` dépendent du jour du lancement : « Automne à Paris » doit être en cours pour que la météo s'affiche.
2. Dans le navigateur de la démo, se déconnecter, puis supprimer les cookies de `travelhub-uqar.vercel.app`.
3. Se connecter avec `alice` et renvoyer l'image de couverture de « Automne à Paris ».
4. Faire une sauvegarde : `.\scripts\backup.ps1 -Neon`.
5. Préparer une image JPEG de moins de 4 Mo pour la démonstration de l'envoi (par exemple une photo de Québec).

Le mot de passe des comptes de démonstration en production n'est pas celui du README. Il n'apparaît ni dans le dépôt, ni dans la vidéo : on le tape dans le champ masqué.

## 2. Juste avant d'enregistrer

1. `.\scripts\check-production.ps1` : il réveille Render (environ une minute) et doit afficher 8 lignes `OK`.
2. Ouvrir le projet `travelhub` dans le tableau de bord de Supabase. S'il est en pause, cliquer sur *Restore project*.
3. Dans un terminal de VS Code, depuis `frontend/`, lancer `npm test`. Sur notre poste, la suite prend environ 4 minutes : nous montrons le résultat dans la vidéo, sans attendre en direct.
4. Ouvrir ces onglets, dans cet ordre, dans un profil de navigateur sans extensions :
   - https://travelhub-uqar.vercel.app (déconnecté) ;
   - le rapport PDF, à la page du schéma d'architecture ;
   - https://github.com/TheManInPink/TravelHub/actions/workflows/ci.yml ;
   - le projet `travelhub-uqar` sur Vercel, onglet *Deployments* ;
   - le service `travelhub-uqar-api` sur Render, onglet *Events*.
5. Navigateur à 1920 × 1080, zoom à 125 %, barre des favoris masquée. **La barre d'adresse doit rester visible** : la vidéo doit montrer l'URL publique.
6. Couper les notifications de Windows (*Paramètres > Système > Notifications*, ou le mode « Ne pas déranger »).

## 3. Réglages d'OBS

| Réglage | Valeur |
| --- | --- |
| Scène « Démo » | Source *Capture de fenêtre* sur le navigateur, plus le micro |
| Scène « Code » | Source *Capture de fenêtre* sur VS Code, plus le micro |
| Vidéo | Résolution de base et de sortie 1920 × 1080, 30 images par seconde |
| Sortie | Format d'enregistrement `mkv` (un plantage ne perd pas le fichier), encodeur matériel s'il existe, qualité « Haute qualité, taille moyenne » |
| Audio | Micro à environ −10 dB sur le VU-mètre, filtre « Suppression du bruit » |
| Raccourcis | Démarrer, mettre en pause et arrêter l'enregistrement, changer de scène |

Faire un essai de 20 secondes et le relire avant le vrai enregistrement. À la fin, *Fichier > Remuxer des enregistrements* donne un `mp4` à remettre.

## 4. Script minute par minute (environ 9 min 30)

Les identifiants des voyages changent après `reset-demo.ps1`. Le script passe donc par les liens, sauf pour la page 404.

| Temps | À l'écran | Ce que nous disons |
| --- | --- | --- |
| 0:00 – 0:30 | Accueil https://travelhub-uqar.vercel.app, puis le schéma d'architecture du rapport | TravelHub, TP2 : le front-end Next.js 16 sur Vercel, branché sur l'API Django du TP1 sur Render, la base sur Neon et les images sur Supabase. Le navigateur ne parle qu'à Vercel. |
| 0:30 – 1:15 | Taper `/dashboard` sans être connecté : redirection vers `/login?next=%2Fdashboard`. Connexion avec `alice` | Route protégée : `proxy.ts` (le middleware de l'énoncé, renommé proxy depuis Next.js 16) renvoie vers la connexion. Après la connexion, on revient sur la page demandée. |
| 1:15 – 1:35 | Outils de développement, *Application > Cookies* : `th_access` et `th_refresh` | Les jetons sont dans des cookies `HttpOnly`, `Secure` et `SameSite=Lax`, posés par une Server Action. JavaScript ne peut pas les lire. |
| 1:35 – 2:15 | Tableau de bord | Voyage en cours, chiffres du prochain voyage (budget, coût, budget restant), prochains voyages. Les chiffres arrivent en streaming sous `Suspense`. |
| 2:15 – 3:15 | *Nouveau voyage* : envoyer avec un titre vide et une date de fin avant la date de début | Erreur de validation : Zod affiche les messages sous les champs, avant tout envoi. La Server Action revalide avec le même schéma, et Django vérifie encore. |
| 3:15 – 3:45 | Corriger (« Escapade à Québec », budget 1200), créer : toast « Voyage créé. ». *Modifier* le budget : toast « Voyage modifié. » | Création (`POST /api/trips/`) et modification (`PATCH`) par l'API REST. `revalidatePath` rafraîchit les pages. |
| 3:45 – 4:15 | *Mes voyages* : filtre de statut, recherche | Les filtres sont dans l'adresse. La liste est rendue au serveur, et Django filtre et pagine. |
| 4:15 – 5:15 | Ouvrir le nouveau voyage. *Ajouter une destination* (Québec, CA). Sur la page de la destination, *Ajouter une activité* (Château Frontenac) : elle apparaît sans rechargement | Destinations et activités passent par GraphQL : mutations `createDestination` et `createActivity`, query `DestinationPage`. |
| 5:15 – 5:35 | Onglet *Réseau* filtré sur `Fetch/XHR` | Aucune requête vers `onrender.com` ni vers Supabase : tout passe par Vercel. |
| 5:35 – 6:30 | « Automne à Paris » > Paris : activités par jour, fiche pays, météo. Dans *Réseau*, l'appel `/api/destinations/…/weather` | Rendu hybride : activités au serveur, fiche pays en streaming, météo chargée par le navigateur (CSR) auprès d'un Route Handler. Open-Meteo et Countries ne sont appelés que par Django. |
| 6:30 – 6:45 | « Printemps au Japon » > Tokyo : « Prévisions disponibles 16 jours avant l'arrivée » | État vide de la météo. |
| 6:45 – 7:30 | Retour à « Escapade à Québec », *Ajouter une image*, choisir la photo, aperçu, envoyer. Recharger la page : l'image reste | La Server Action vérifie le rôle, le type, la taille et les premiers octets, envoie l'image à Supabase avec la clé secrète, puis enregistre l'adresse dans Django. |
| 7:30 – 8:00 | « Printemps au Japon » (alice y est lectrice) : pas de bouton Modifier. Ajouter `/edit` à l'adresse : écran d'accès refusé. Taper `/trips/999999` : page 404 | Les boutons dépendent du rôle renvoyé par Django, mais c'est Django qui tranche. |
| 8:00 – 8:15 | Supprimer « Escapade à Québec » : dialogue de confirmation, toast « Voyage supprimé. » | Suppression avec `DELETE /api/trips/{id}/`. |
| 8:15 – 8:30 | Menu du compte > *Déconnexion*. Bouton Précédent : retour à la connexion | Le refresh est mis sur liste noire, les cookies sont supprimés. |
| 8:30 – 9:15 | Scène « Code » : `src/proxy.ts`, `app/(app)/dashboard/page.tsx` (Server Component, `verifySession()`), `components/enrichment/WeatherPanel.tsx` (`"use client"`). Terminal : résultat de `npm test` | 534 tests Vitest verts, dont les cinq exigés. |
| 9:15 – 9:30 | GitHub Actions (quatre tâches vertes), Vercel *Deployments*, Render *Events* | Chaque pull request passe la CI. La fusion déploie Vercel, et Render redéploie l'API seulement si la CI est verte. |
| 9:30 – 9:45 | Retour à l'accueil | Limites : réveil de Render en une minute, rotation du refresh. Merci. |

Si une étape échoue pendant l'enregistrement (Render endormi, par exemple), mettre OBS en pause, attendre, puis reprendre.

## 5. Après l'enregistrement

1. Remuxer le `mkv` en `mp4` et le relire en entier : durée entre 8 et 10 minutes, son clair, URL lisible.
2. Ne pas mettre la vidéo dans Git (fichier lourd). La remettre comme l'énoncé le demande.
3. Vérifier dans Supabase qu'il ne reste pas d'image orpheline de la démo, sinon la supprimer dans *Storage*.

## 6. Remise : étiquette v2.0 et archive

Une fois la pull request du rapport fusionnée :

```powershell
git switch master
git pull --ff-only
.\scripts\check-production.ps1                    # 8 lignes OK
git tag -a v2.0 -m "TravelHub v2.0 : rendu du TP2"
git push origin v2.0
git archive --format=zip -o ..\TravelHub-TP2.zip v2.0
```

L'archive est écrite à côté du dépôt (`..\`), pour ne pas laisser un fichier zip non suivi dans le dossier. `git archive` ne prend que les fichiers suivis par Git à l'étiquette `v2.0`. Il exclut donc `node_modules`, `.next`, `.env` et `frontend/.env.local`. On peut le vérifier :

```powershell
tar -tf ..\TravelHub-TP2.zip | Select-String "\.env"            # seulement les deux .env.example
tar -tf ..\TravelHub-TP2.zip | Select-String "report_tp2.pdf"  # le rapport compilé est bien dedans
```

Checklist finale (section 8.4 du plan) :

- [ ] `npm run build`, `npm test` (depuis `frontend/` et depuis la racine) et `pytest` sont verts.
- [ ] Aucun `.env` ni `.env.local` dans le dépôt ni dans l'archive.
- [ ] `git grep -nE "sb_secret_[A-Za-z0-9]"` ne trouve rien.
- [ ] L'URL Vercel marche de bout en bout, et `/health/` répond 200 sur Render.
- [ ] Le rapport compile (`.\scripts\build-report.ps1`), sans capture manquante ni encadré « À compléter ».
- [ ] La vidéo montre l'URL publique et les fonctions principales.
- [ ] L'étiquette `v2.0` est poussée, et l'archive est créée.
