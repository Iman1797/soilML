# soilML 🌱

> **Prediction des Proprietes du Sol par Apprentissage Automatique**  
> *Cartographie Numerique des Sols avec Random Forest*

[![R](https://img.shields.io/badge/R-%3E%3D4.0-blue)](https://www.r-project.org/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)

---

## Description

**soilML** est un package R pour la **Cartographie Numerique des Sols (DSM)**
utilisant le machine learning. Il offre un workflow complet et reproductible
pour predire les proprietes du sol a partir de donnees terrain et de
covariables environnementales.

### Proprietes du sol predites

| Propriete | Type | Description |
|---|---|---|
| **pH** | Regression | pH du sol (eau, 1:2.5) |
| **MO** | Regression | Matiere organique (%) |
| **Texture** | Classification | Classe texturale |

### Sources de donnees

| Covariable | Source | Acces |
|---|---|---|
| Altitude (DEM) | SRTM 90m — NASA/USGS | https://srtm.csi.cgiar.org |
| Pente | Derivee MNT via terra | `terra::terrain()` |
| NDVI | Sentinel-2 — ESA Copernicus | https://scihub.copernicus.eu |
| Precipitations | WorldClim v2.1 | https://www.worldclim.org |

---

## Installation

```r
# Depuis GitHub (version de developpement)
# install.packages("remotes")
remotes::install_github("votre-username/soilML")
```

---

## Demarrage rapide

```r
library(soilML)

# --- 1. Explorer les donnees ---
data(sol_exemple)
analyser_sol(sol_exemple, variables = c("pH", "MO"))
comparer_par_texture(sol_exemple, variable = "pH")

# --- 2. Importer des donnees terrain ---
sol <- import_soil_data("terrain/sol_meknes.csv")

# --- 3. Pretraitement ---
data(ml_dataset)
prep <- preprocess_data(ml_dataset, cible = "pH")

# --- 4. Entrainement Random Forest ---
rf <- train_rf_model(prep, ntree = 500)

# --- 5. Evaluation ---
eval <- evaluate_model(rf, prep)
print(eval$metriques)

# --- 6. Importance des variables ---
cmp <- compare_variables(rf, prep)
print(cmp$importance)

# --- 7. Prediction spatiale (avec rasters) ---
# rasters  <- load_covariates(c(dem="srtm.tif", ndvi="ndvi.tif", ...))
# carte_pH <- predict_soil_map(rf, rasters, prep)
# unc_pH   <- calc_uncertainty(rf, rasters, prep)
# plot_soil_map(carte_pH, titre = "pH predit — Meknes")

# --- 8. Rapport automatique ---
# generate_report(eval, rf, prep, fichier_sortie = "rapport_sol.html")
```

---

## Structure du package

```
soilML/
├── R/
│   ├── soilML-package.R          # Documentation du package
│   ├── import_soil_data.R        # Import donnees CSV/Excel → sf
│   ├── load_covariates.R         # Chargement rasters covariables
│   ├── extract_covariates.R      # Extraction valeurs raster aux points
│   ├── preprocess_data.R         # Normalisation + split train/test
│   ├── train_rf_model.R          # Entrainement Random Forest
│   ├── evaluate_model.R          # RMSE, R2, MAE + graphiques
│   ├── predict_and_uncertainty.R # Prediction spatiale + incertitude
│   ├── visualise.R               # Cartes + importance variables
│   ├── generate_report.R         # Rapport HTML automatique
│   ├── analyse_sol.R             # [Extra] Stats + comparaison texture
│   └── data.R                    # Documentation des datasets
│
├── data/
│   ├── sol_exemple.rda           # 150 points sol (Meknes)
│   └── ml_dataset.rda            # Dataset ML complet
│
├── inst/extdata/
│   ├── sol_exemple.csv           # Fichier CSV exemple
│   └── ml_dataset.csv            # Dataset CSV complet
│
├── tests/testthat/
│   └── test-soilML.R             # 20 tests unitaires
│
├── vignettes/
│   └── introduction.Rmd          # Vignette complete reproductible
│
├── data-raw/
│   └── generate_data.R           # Script generation des donnees
│
├── .github/workflows/
│   ├── R-CMD-check.yaml          # CI/CD verification package
│   └── test-coverage.yaml        # Couverture des tests
│
├── DESCRIPTION
├── NAMESPACE
├── LICENSE
└── README.md
```

---

## Fonctions du package

### Fonctions principales (workflow DSM)

| Fonction | Description |
|---|---|
| `import_soil_data()` | Import CSV/Excel, validation, objet `sf` |
| `load_covariates()` | Chargement et harmonisation rasters |
| `extract_covariates()` | Extraction raster aux points terrain |
| `preprocess_data()` | Normalisation, suppression correlees, split |
| `train_rf_model()` | Entrainement Random Forest |
| `evaluate_model()` | Metriques de performance sur test |
| `predict_soil_map()` | Carte predictive spatiale → GeoTIFF |
| `calc_uncertainty()` | Carte d'incertitude (SD inter-arbres) |
| `plot_soil_map()` | Visualisation cartes pedologiques |
| `compare_variables()` | Importance + matrice de correlation |
| `generate_report()` | Rapport HTML/PDF automatise |

### Fonctionnalites supplementaires

| Fonction | Description |
|---|---|
| `analyser_sol()` | Statistiques descriptives (CV, skewness, histogrammes) |
| `comparer_par_texture()` | Boxplots + test Kruskal-Wallis par texture |

---

## Donnees incluses

| Dataset | Format | Observations | Description |
|---|---|---|---|
| `sol_exemple` | `.rda` + `.csv` | 150 | Points terrain, plaine de Meknes |
| `ml_dataset` | `.rda` + `.csv` | 150 | Sol + 4 covariables environnementales |

---

## Contexte

Package developpe dans le cadre du cours **Introduction a R** (Seance 5 — 
Creer son package et GitHub) de **Mme Zineb ELGORAI**.

Sujet : *Cartographie numerique des sols par apprentissage automatique*,
avec application a la region agricole de Meknes (Maroc).

---

## References

Breiman, L. (2001). Random Forests. *Machine Learning*, 45(1), 5-32.

McBratney, A.B., Mendonca Santos, M.L., Minasny, B. (2003). On digital
soil mapping. *Geoderma*, 117(1-2), 3-52.

Fick, S.E. & Hijmans, R.J. (2017). WorldClim 2: new 1-km spatial
resolution climate surfaces. *International Journal of Climatology*,
37(12), 4302-4315.

---

## Licence

MIT © 2026 — voir [LICENSE](LICENSE)
