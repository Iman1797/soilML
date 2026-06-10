# Guide de Publication GitHub — soilML

## Etape 1 — Creer le depot sur GitHub

1. Aller sur https://github.com/new
2. **Repository name** : `soilML`
3. **Description** : `Prediction des proprietes du sol par Random Forest — Package R`
4. **Visibilite** : Public
5. Ne PAS cocher "Initialize with README" (on l'a deja)
6. Cliquer **Create repository**

---

## Etape 2 — Initialiser Git et pousser le code

Ouvrir un terminal (PowerShell sous Windows) dans le dossier du projet :

```powershell
cd chemin/vers/soilML

git init
git add .
git commit -m "Initial commit - soilML package v0.1.0"
git branch -M main
git remote add origin git@github.com:VOTRE_USERNAME/soilML.git
git push -u origin main
```

---

## Etape 3 — Verifier sur GitHub

Aller sur `https://github.com/VOTRE_USERNAME/soilML` et verifier :
- [ ] Tous les fichiers sont presents
- [ ] README.md s'affiche correctement
- [ ] Dossiers R/, data/, tests/, vignettes/ sont visibles

---

## Etape 4 — Travailler avec des branches

```bash
# Creer une branche pour une nouvelle fonctionnalite
git switch -c feature-nouvelle-fonction

# ... faire les modifications dans R/ ...

# Tester dans RStudio
# devtools::test()

# Committer les changements
git add .
git commit -m "Add: description de la nouvelle fonctionnalite"

# Cas 1 : ca marche -> fusionner dans main
git switch main
git merge feature-nouvelle-fonction
git push

# Cas 2 : ca ne marche pas -> supprimer la branche
git switch main
git branch -d feature-nouvelle-fonction
```

---

## Etape 5 — Installer depuis GitHub (partage avec collegues)

```r
# N'importe qui peut installer le package avec :
remotes::install_github("VOTRE_USERNAME/soilML")
```

---

## Commandes Git essentielles

| Commande | Description |
|---|---|
| `git status` | Voir fichiers modifies |
| `git add .` | Ajouter tous les fichiers |
| `git commit -m "message"` | Sauvegarder une version |
| `git push` | Envoyer vers GitHub |
| `git pull` | Recuperer les mises a jour |
| `git log --oneline` | Voir l'historique des commits |
| `git branch` | Lister les branches |
| `git switch -c nom-branche` | Creer et aller sur une branche |
| `git merge nom-branche` | Fusionner une branche dans main |

---

## Lien a soumettre

```
https://github.com/VOTRE_USERNAME/soilML
```
